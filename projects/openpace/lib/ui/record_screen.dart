import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/format.dart';
import '../domain/track_point.dart';
import '../recording/location_source.dart';
import '../recording/permissions.dart';
import '../recording/recorder.dart';
import 'providers.dart';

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

  @override
  void initState() {
    super.initState();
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
        await ref.read(recorderProvider).start(_sport);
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

  Future<void> _stop() async {
    try {
      await ref.read(recorderProvider).stop();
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
    final recorder = ref.watch(recorderProvider);
    final idle = recorder.state == RecorderState.idle;
    return Scaffold(
      appBar: AppBar(title: const Text('Record')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: idle ? _idle(context) : _active(context, recorder),
        ),
      ),
    );
  }

  Widget _idle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final s in Sport.values)
              ChoiceChip(
                label: Text(_sportName(s)),
                selected: _sport == s,
                onSelected: (_) => setState(() => _sport = s),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_message != null)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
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
          ),
        const Spacer(),
        FilledButton(
          onPressed: _start,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 72)),
          child: const Text('Start', style: TextStyle(fontSize: 24)),
        ),
      ],
    );
  }

  Widget _active(BuildContext context, Recorder r) {
    final live = r.live;
    final isRide = (r.sport ?? _sport) == Sport.ride;
    final paused = r.state == RecorderState.paused;
    final big = Theme.of(context).textTheme.displayMedium;
    // Current split derived from live stats: distance past the last full km
    // and the proportional share of moving time.
    final splitMeters = live.distanceMeters % 1000;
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
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const Spacer(),
        Text(
          formatDuration(live.elapsedSeconds),
          textAlign: TextAlign.center,
          style: big?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _metric(context, 'Distance', formatDistance(live.distanceMeters)),
            _metric(
              context,
              isRide ? 'Speed' : 'Pace',
              isRide ? formatSpeed(avg) : formatPace(avg),
            ),
            _metric(
              context,
              'Split',
              '${formatDistance(splitMeters)} · ${formatDuration(splitSeconds)}',
            ),
          ],
        ),
        const Spacer(),
        Row(
          children: [
            if (r.state != RecorderState.problem) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: paused ? r.resume : r.pause,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 64),
                  ),
                  child: Text(paused ? 'Resume' : 'Pause'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton(
                onPressed: _finish,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 64)),
                child: const Text('Finish'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _banner(BuildContext context, String text, {Widget? action}) => Card(
    color: Theme.of(context).colorScheme.tertiaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(text), if (action != null) action],
      ),
    ),
  );

  Widget _metric(BuildContext context, String label, String value) => Column(
    children: [
      Text(label, style: Theme.of(context).textTheme.labelMedium),
      Text(value, style: Theme.of(context).textTheme.titleLarge),
    ],
  );
}
