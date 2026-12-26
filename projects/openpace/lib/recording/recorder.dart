import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/activity_repository.dart';
import '../domain/autopause.dart';
import '../domain/track_point.dart';
import '../domain/track_stats.dart';
import 'location_source.dart';

enum RecorderState { idle, recording, autoPaused, paused, problem }

class Recorder extends ChangeNotifier {
  final ActivityRepository _repo;
  final LocationSource _source;

  RecorderState _state = RecorderState.idle;
  LocationProblem? _problem;
  TrackStats _live = computeStats(const []);

  String? _activityId;
  Sport? _sport;
  AutoPauseDetector? _detector;
  final List<TrackPoint> _points = [];
  int? _lastStatsMs;
  // Remembered so a problem episode returns to the right state.
  bool _manualPaused = false;

  StreamSubscription<TrackPoint>? _posSub;
  StreamSubscription<LocationProblem>? _probSub;
  Future<void> _writes = Future<void>.value();
  // Points not yet durably written, in order (retried before new writes).
  final List<_Pending> _pending = [];
  int _failedWrites = 0;
  bool _busy = false;

  Recorder(this._repo, this._source);

  RecorderState get state => _state;
  LocationProblem? get problem => _problem;
  TrackStats get live => _live;

  /// The points recorded so far (for drawing the live route).
  List<TrackPoint> get livePoints => List.unmodifiable(_points);

  /// Number of points whose write failed and are awaiting retry.
  int get failedWrites => _failedWrites;
  String? get activityId => _activityId;

  /// Sport of the active recording; null when idle.
  Sport? get sport => _sport;

  /// Completes when all queued point writes have finished.
  @visibleForTesting
  Future<void> get settled => _writes;

  Future<void> start(Sport sport) async {
    if (_state != RecorderState.idle || _busy) return;
    _busy = true;
    try {
      final id = await _repo.start(sport, DateTime.now().toUtc());
      _begin(id, sport, const []);
    } finally {
      _busy = false;
    }
  }

  Future<void> resumeUnfinished() async {
    if (_state != RecorderState.idle || _busy) return;
    _busy = true;
    try {
      final un = await _repo.unfinished();
      if (un == null) return;
      final pts = await _repo.points(un.id);
      _begin(un.id, un.sport, pts);
    } finally {
      _busy = false;
    }
  }

  void _begin(String id, Sport sport, List<TrackPoint> existing) {
    _activityId = id;
    _sport = sport;
    _detector = AutoPauseDetector(sport);
    _points
      ..clear()
      ..addAll(existing);
    for (final p in existing) {
      _detector!.update(p);
    }
    _live = computeStats(_points);
    _lastStatsMs = _points.isEmpty ? null : _points.last.timeMs;
    _manualPaused = false;
    _problem = null;
    _state = RecorderState.recording;
    _pending.clear();
    _failedWrites = 0;
    _listen();
    notifyListeners();
  }

  void _listen() {
    _posSub?.cancel();
    _probSub?.cancel();
    _posSub = _source.positions().listen(_onPoint, onError: (_) {});
    _probSub = _source.problems().listen(_onProblem, onError: (_) {});
  }

  RecorderState get _activeState => _manualPaused
      ? RecorderState.paused
      : (_detector!.paused
            ? RecorderState.autoPaused
            : RecorderState.recording);

  /// Writes queued points in order; stops at the first failure.
  Future<void> _drain() async {
    while (_pending.isNotEmpty) {
      final w = _pending.first;
      try {
        await _repo.appendPoint(w.id, w.p);
      } catch (e, st) {
        debugPrint('appendPoint failed: $e\n$st');
        _setFailed(_pending.length);
        return;
      }
      _pending.removeAt(0);
    }
    _setFailed(0);
  }

  void _setFailed(int n) {
    if (n == _failedWrites) return;
    _failedWrites = n;
    notifyListeners();
  }

  void pause() {
    if (_state == RecorderState.recording ||
        _state == RecorderState.autoPaused) {
      _manualPaused = true;
      _state = RecorderState.paused;
      notifyListeners();
    }
  }

  void resume() {
    if (_state == RecorderState.paused) {
      _manualPaused = false;
      _state = (_detector?.paused ?? false)
          ? RecorderState.autoPaused
          : RecorderState.recording;
      notifyListeners();
    }
  }

  void _onProblem(LocationProblem p) {
    if (_activityId == null) return;
    if (p == LocationProblem.serviceRestored) {
      if (_state == RecorderState.problem) {
        // The platform client drops updates while the provider is off, so
        // positions will not resume by themselves: re-subscribe.
        _problem = null;
        _state = _activeState;
        _listen();
        notifyListeners();
      }
      return;
    }
    _problem = p;
    _state = RecorderState.problem;
    notifyListeners();
  }

  void _onPoint(TrackPoint p) {
    final id = _activityId;
    if (id == null) return;

    if (_state == RecorderState.problem) {
      // Positions are flowing again.
      _problem = null;
      _state = _activeState;
    }
    if (_state == RecorderState.paused) {
      notifyListeners();
      return;
    }

    _points.add(p);
    // Queued, serialized, retried in order; failures never drop a point.
    _pending.add(_Pending(id, p));
    _writes = _writes.then((_) => _drain());

    final paused = _detector!.update(p);
    _state = paused ? RecorderState.autoPaused : RecorderState.recording;

    final last = _lastStatsMs;
    if (last == null || p.timeMs - last >= 1000) {
      _lastStatsMs = p.timeMs;
      _live = computeStats(_points);
    }
    notifyListeners();
  }

  Future<ActivitySummary> stop({String? title}) async {
    final id = _activityId;
    if (id == null) {
      throw StateError('Recorder.stop called while idle');
    }
    await _posSub?.cancel();
    await _probSub?.cancel();
    _posSub = null;
    _probSub = null;
    await _writes;
    await _drain();
    if (_pending.isNotEmpty) {
      // Do not finish with missing points; stay as-is so the user can retry.
      _listen();
      throw StateError('${_pending.length} point(s) could not be saved');
    }
    final summary = await _repo.finish(id, title: title);
    _activityId = null;
    _sport = null;
    _detector = null;
    _points.clear();
    _problem = null;
    _manualPaused = false;
    _state = RecorderState.idle;
    notifyListeners();
    return summary;
  }

  /// Abandons the active recording and deletes it, even if writes are failing.
  Future<void> discard() async {
    final id = _activityId;
    if (id == null) return;
    // Synchronous guard: no further points are accepted from here on.
    _activityId = null;
    final a = _posSub?.cancel();
    final b = _probSub?.cancel();
    _posSub = null;
    _probSub = null;
    await a;
    await b;
    try {
      await _writes;
    } catch (_) {}
    _pending.clear();
    _failedWrites = 0;
    await _repo.delete(id);
    _sport = null;
    _detector = null;
    _points.clear();
    _problem = null;
    _manualPaused = false;
    _live = computeStats(const []);
    _state = RecorderState.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _probSub?.cancel();
    super.dispose();
  }
}

class _Pending {
  final String id;
  final TrackPoint p;
  _Pending(this.id, this.p);
}
