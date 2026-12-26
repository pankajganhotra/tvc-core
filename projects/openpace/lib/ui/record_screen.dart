import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/format.dart';
import '../domain/track_point.dart';
import '../recording/location_source.dart';
import '../recording/permissions.dart';
import '../domain/series.dart';
import '../recording/announce.dart';
import '../recording/recorder.dart';
import 'hold_button.dart';
import 'providers.dart';
import 'route_view.dart';
import 'workout.dart';

String _sportName(Sport s) => switch (s) {
  Sport.run => 'Run',
  Sport.ride => 'Ride',
  Sport.walk => 'Walk',
  Sport.hike => 'Hike',
};

String _hhmm(DateTime utc) {
  final l = utc.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:'
      '${l.minute.toString().padLeft(2, '0')}';
}

class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen> {
  Sport _sport = Sport.run;
  String? _message;
  bool _settingsAction = false;
  int? _countdown; // 3, 2, 1 while counting down
  bool _cancelled = false;
  bool _locked = false;
  int _lastKm = 0;
  late final ScreenAwake _awake;

  @override
  void dispose() {
    _cancelled = true;
    _awake.set(false);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _awake = ref.read(screenAwakeProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUnfinished());
  }

  Future<void> _checkUnfinished() async {
    final recorder = ref.read(recorderProvider);
    if (recorder.state != RecorderState.idle) return;
    final repo = ref.read(repositoryProvider);
    final un = await repo.unfinished();
    if (un == null || !mounted) return;
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Resume your ${_sportName(un.sport)} from ${_hhmm(un.startedAt)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('Save'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'resume'),
            child: const Text('Resume'),
          ),
        ],
      ),
    );
    if (choice == null) return;
    switch (choice) {
      case 'resume':
        await recorder.resumeUnfinished();
      case 'save':
        await recorder.resumeUnfinished();
        await _stop();
      case 'discard':
        await repo.delete(un.id);
    }
  }

  Future<void> _start() async {
    final outcome = await ref.read(permissionGateProvider).ensure();
    if (!mounted) return;
    switch (outcome) {
      case PermissionOutcome.granted:
        setState(() => _message = null);
        if (!await _countdownRun()) return;
        _lastKm = 0;
        await ref.read(recorderProvider).start(_sport);
        final w = ref.read(workoutProvider);
        if (w != null) ref.read(workoutClockProvider.notifier).start(w);
      case PermissionOutcome.denied:
        setState(() {
          _settingsAction = false;
          _message = 'Location permission is needed to record an activity.';
        });
      case PermissionOutcome.permanentlyDenied:
        setState(() {
          _settingsAction = true;
          _message =
              'Location permission is blocked. Enable it in settings '
              'to record an activity.';
        });
      case PermissionOutcome.serviceOff:
        setState(() {
          _settingsAction = false;
          _message = 'Location is turned off. Turn it on to record.';
        });
    }
  }

  /// 3, 2, 1 before the first point. False if the person tapped to cancel.
  Future<bool> _countdownRun() async {
    final n = ref.read(countdownProvider);
    _cancelled = false;
    for (var i = n; i > 0; i--) {
      if (!mounted || _cancelled) break;
      setState(() => _countdown = i);
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    final ok = mounted && !_cancelled;
    if (mounted) setState(() => _countdown = null);
    return ok;
  }

  void _onTick(Recorder r) {
    final active = r.state != RecorderState.idle;
    _awake.set(active && ref.read(keepAwakeProvider));
    if (!active) {
      _lastKm = 0;
      return;
    }
    if (!ref.read(voiceProvider)) return;
    final say = kmAnnouncement(
      meters: r.live.distanceMeters,
      lastKm: _lastKm,
      seconds: r.live.movingSeconds,
      ride: (r.sport ?? _sport) == Sport.ride,
      miles: units == Units.mi,
    );
    _lastKm = (r.live.distanceMeters / unitMeters).floor();
    if (say != null) ref.read(announcerProvider).speak(say);
  }

  Future<void> _stop() async {
    try {
      final saved = await ref.read(recorderProvider).stop();
      // Straight to what was just done, not back to an empty start page.
      if (mounted) {
        await Navigator.pushReplacementNamed(context, '/activity/${saved.id}');
      }
    } on StateError {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't save all points yet — try again"),
        ),
      );
    }
  }

  Future<void> _finish() async {
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save activity?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save == null) return;
    if (save) {
      await _stop();
      return;
    }
    await ref.read(recorderProvider).discard();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(unitsProvider);
    final recorder = ref.watch(recorderProvider);
    ref.listen(recorderProvider, (_, r) => _onTick(r));
    final idle = recorder.state == RecorderState.idle;
    return Scaffold(
      appBar: _locked ? null : AppBar(title: const Text('Record')),
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: idle ? _idle(context) : _active(context, recorder),
            ),
            if (_countdown != null)
              _CountdownOverlay(
                n: _countdown!,
                onCancel: () => setState(() => _cancelled = true),
              ),
          ],
        ),
      ),
    );
  }

  Widget _idle(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final voice = ref.watch(voiceProvider);
    final awake = ref.watch(keepAwakeProvider);
    final workout = ref.watch(workoutProvider);
    return ListView(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final sp in Sport.values)
              ChoiceChip(
                label: Text(_sportName(sp)),
                selected: _sport == sp,
                onSelected: (_) => setState(() => _sport = sp),
              ),
          ],
        ),
        SizedBox(height: k.xl),
        Text(
          'OpenPace uses your location to draw your route and measure distance, only while you record. It stays on this phone.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: s.onSurfaceVariant),
        ),
        SizedBox(height: k.lg),
        if (_message != null)
          TvcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_message!),
                if (_settingsAction)
                  TextButton(
                    onPressed: openAppSettings,
                    child: const Text('Open settings'),
                  ),
              ],
            ),
          ),
        SizedBox(height: k.lg),
        SwitchListTile(
          title: Text('Spoken $unitName updates'),
          subtitle: Text(
            'Time and pace at every ${units == Units.km ? 'kilometre' : 'mile'}',
          ),
          value: voice,
          onChanged: (v) => ref.read(voiceProvider.notifier).set(v),
        ),
        ListTile(
          title: const Text('Intervals'),
          subtitle: Text(workout == null ? 'Off' : workoutLine(workout)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showWorkoutSheet(context),
        ),
        SwitchListTile(
          title: const Text('Keep screen on'),
          subtitle: const Text('Uses more battery'),
          value: awake,
          onChanged: (v) => ref.read(keepAwakeProvider.notifier).set(v),
        ),
        SizedBox(height: k.xl),
        TvcButton(
          label: 'Start',
          expand: true,
          icon: Icons.play_arrow_rounded,
          onPressed: _start,
        ),
      ],
    );
  }

  Widget _active(BuildContext context, Recorder r) {
    ref.watch(unitsProvider);
    final live = r.live;
    final isRide = (r.sport ?? _sport) == Sport.ride;
    final paused = r.state == RecorderState.paused;
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final series = buildSeries(r.livePoints, maxPoints: 120);
    final splitMeters = live.distanceMeters % unitMeters;
    final splitSeconds = live.distanceMeters <= 0
        ? 0
        : (live.movingSeconds * splitMeters / live.distanceMeters).round();
    final avg = live.avgSpeedMps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (r.state == RecorderState.problem &&
            r.problem == LocationProblem.permissionRevoked)
          _banner(
            context,
            'Location permission was turned off — recording paused',
            action: TextButton(
              onPressed: openAppSettings,
              child: const Text('Open settings'),
            ),
          )
        else if (r.state == RecorderState.problem)
          _banner(context, 'Location is off — recording paused'),
        if (r.state == RecorderState.autoPaused)
          _banner(context, 'Auto-paused'),
        if (r.failedWrites > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${r.failedWrites} points waiting to save',
              style: TextStyle(color: s.error),
            ),
          ),
        if (series.length >= 2)
          Expanded(
            flex: 4,
            child: Padding(
              padding: EdgeInsets.only(bottom: k.md),
              child: RouteView(
                series: series,
                selected: series.length - 1,
                aspect: 1.6,
                markEvery: unitMeters,
                markLabel: unitName,
              ),
            ),
          )
        else
          const Spacer(),
        const WorkoutBanner(),
        _big(context, formatDuration(live.elapsedSeconds), 'Time', 76),
        SizedBox(height: k.md),
        Row(
          children: [
            Expanded(
              child: _big(
                context,
                formatDistance(live.distanceMeters),
                'Distance',
                44,
              ),
            ),
            SizedBox(width: k.md),
            Expanded(
              child: _big(
                context,
                isRide ? formatSpeed(avg) : formatPace(avg),
                isRide ? 'Speed' : 'Pace',
                44,
              ),
            ),
          ],
        ),
        SizedBox(height: k.sm),
        Text(
          'Current $unitName: ${formatDistance(splitMeters)} · ${formatDuration(splitSeconds)}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: s.onSurfaceVariant),
        ),
        SizedBox(height: k.lg),
        if (_locked)
          HoldButton(
            label: 'Hold to unlock',
            icon: Icons.lock_open,
            onDone: () => setState(() => _locked = false),
          )
        else
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Lock screen',
                iconSize: 28,
                constraints: const BoxConstraints.tightFor(
                  width: 64,
                  height: 64,
                ),
                onPressed: () => setState(() => _locked = true),
                icon: const Icon(Icons.lock_outline),
              ),
              if (r.state != RecorderState.problem) ...[
                SizedBox(width: k.md),
                Expanded(
                  child: TvcButton(
                    label: paused ? 'Resume' : 'Pause',
                    kind: TvcButtonKind.outline,
                    expand: true,
                    onPressed: paused ? r.resume : r.pause,
                  ),
                ),
              ],
              SizedBox(width: k.md),
              Expanded(
                child: HoldButton(label: 'Finish', onDone: _finish),
              ),
            ],
          ),
      ],
    );
  }

  /// A number you can read at arm's length: big, heavy, tabular so digits do not jump.
  Widget _big(BuildContext context, String value, String label, double size) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: s.onSurfaceVariant),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: size,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: s.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(BuildContext context, String text, {Widget? action}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TvcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(text), if (action != null) action],
          ),
        ),
      );
}

class _CountdownOverlay extends StatelessWidget {
  const _CountdownOverlay({required this.n, required this.onCancel});
  final int n;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Positioned.fill(
      child: GestureDetector(
        onTap: onCancel,
        child: ColoredBox(
          color: s.surface,
          child: Center(
            child: Semantics(
              liveRegion: true,
              label: 'Starting in $n. Tap to cancel.',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$n',
                    style: TextStyle(
                      fontSize: 160,
                      fontWeight: FontWeight.w800,
                      color: s.primary,
                    ),
                  ),
                  Text(
                    'Tap to cancel',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
