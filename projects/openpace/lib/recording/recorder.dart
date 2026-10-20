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
  AutoPauseDetector? _detector;
  final List<TrackPoint> _points = [];
  int? _lastStatsMs;
  // Remembered so a problem episode returns to the right state.
  bool _manualPaused = false;

  StreamSubscription<TrackPoint>? _posSub;
  StreamSubscription<LocationProblem>? _probSub;
  Future<void> _writes = Future<void>.value();

  Recorder(this._repo, this._source);

  RecorderState get state => _state;
  LocationProblem? get problem => _problem;
  TrackStats get live => _live;
  String? get activityId => _activityId;

  /// Completes when all queued point writes have finished.
  @visibleForTesting
  Future<void> get settled => _writes;

  Future<void> start(Sport sport) async {
    if (_state != RecorderState.idle) return;
    final id = await _repo.start(sport, DateTime.now().toUtc());
    _begin(id, sport, const []);
  }

  Future<void> resumeUnfinished() async {
    if (_state != RecorderState.idle) return;
    final un = await _repo.unfinished();
    if (un == null) return;
    final pts = await _repo.points(un.id);
    _begin(un.id, un.sport, pts);
  }

  void _begin(String id, Sport sport, List<TrackPoint> existing) {
    _activityId = id;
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
    _posSub = _source.positions().listen(_onPoint, onError: (_) {});
    _probSub = _source.problems().listen(_onProblem, onError: (_) {});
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
      _state = _manualPaused
          ? RecorderState.paused
          : (_detector!.paused
              ? RecorderState.autoPaused
              : RecorderState.recording);
    }
    if (_state == RecorderState.paused) {
      notifyListeners();
      return;
    }

    _points.add(p);
    // Serialized, awaited write; a failed write must not drop later points.
    _writes = _writes.then((_) async {
      try {
        await _repo.appendPoint(id, p);
      } catch (e, st) {
        debugPrint('appendPoint failed: $e\n$st');
      }
    });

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
    final summary = await _repo.finish(id, title: title);
    _activityId = null;
    _detector = null;
    _points.clear();
    _problem = null;
    _manualPaused = false;
    _state = RecorderState.idle;
    notifyListeners();
    return summary;
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _probSub?.cancel();
    super.dispose();
  }
}
