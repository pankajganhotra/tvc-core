import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

import '../domain/format.dart';
import '../domain/workout.dart';
import '../recording/recorder.dart';
import 'providers.dart';

/// The intervals chosen for the next recording, or null. Kept on the phone.
class WorkoutChoice extends Notifier<Workout?> {
  static const _key = 'intervals';

  @override
  Workout? build() {
    SharedPreferences.getInstance().then((p) {
      final w = Workout.read(p.getString(_key));
      if (w != null) state = w;
    });
    return null;
  }

  void set(Workout? w) {
    state = w;
    SharedPreferences.getInstance().then((p) => w == null ? p.remove(_key) : p.setString(_key, w.save));
  }
}

final workoutProvider = NotifierProvider<WorkoutChoice, Workout?>(WorkoutChoice.new);

/// Seconds into the running intervals, or null. Lives outside the record page, so the voice goes on
/// when that page is left, and stands still while the recording is paused by hand.
class WorkoutClock extends Notifier<int?> {
  Timer? _timer;
  DateTime? _last;
  Workout? _w;

  @override
  int? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  Workout? get running => state == null ? null : _w;

  void start(Workout w, {DateTime Function() clock = DateTime.now}) {
    _w = w;
    _last = clock();
    state = 0;
    ref.read(announcerProvider).speak(cue(w, 0)!);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick(clock()));
  }

  void _tick(DateTime now) {
    final rec = ref.read(recorderProvider).state;
    if (rec == RecorderState.idle) return stop();
    if (rec == RecorderState.paused) {
      _last = now;
      return;
    }
    final passed = now.difference(_last!).inSeconds;
    if (passed < 1) return;
    _last = _last!.add(Duration(seconds: passed));
    // A sleeping phone can miss ticks: only the newest step is said.
    String? say;
    for (var i = 1; i <= passed; i++) {
      say = cue(_w!, state! + i) ?? say;
    }
    state = state! + passed;
    if (say != null) ref.read(announcerProvider).speak(say);
    if (state! >= _w!.total) _timer?.cancel();
  }

  void stop() {
    _timer?.cancel();
    state = null;
  }
}

final workoutClockProvider = NotifierProvider<WorkoutClock, int?>(WorkoutClock.new);

/// The step to do now, in big letters above the time.
class WorkoutBanner extends ConsumerWidget {
  const WorkoutBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = ref.watch(workoutClockProvider);
    final w = ref.read(workoutClockProvider.notifier).running;
    if (at == null || w == null) return const SizedBox.shrink();
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final step = stepAt(w, at), fast = step.kind == StepKind.fast;
    final fg = fast ? s.onPrimary : s.onPrimaryContainer;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: TvcMotion.standard,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(color: fast ? s.primary : s.primaryContainer, borderRadius: BorderRadius.circular(24)),
        child: Row(
          children: [
            Expanded(
              child: Text(
                switch (step.kind) {
                  StepKind.warmUp => 'Warm up',
                  StepKind.fast => 'Fast ${step.round} of ${w.rounds}',
                  StepKind.easy => 'Easy',
                  StepKind.done => 'Intervals done',
                },
                style: text.titleLarge?.copyWith(color: fg),
              ),
            ),
            if (step.kind != StepKind.done)
              Text(
                formatDuration(step.left),
                style: text.headlineMedium?.copyWith(color: fg, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
          ],
        ),
      ),
    );
  }
}

String workoutLine(Workout w) => '${w.rounds} × ${formatDuration(w.fast)} fast, ${formatDuration(w.easy)} easy';

Future<void> showWorkoutSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const _WorkoutSheet(),
);

class _WorkoutSheet extends ConsumerStatefulWidget {
  const _WorkoutSheet();
  @override
  ConsumerState<_WorkoutSheet> createState() => _WorkoutSheetState();
}

class _WorkoutSheetState extends ConsumerState<_WorkoutSheet> {
  late Workout _w = ref.read(workoutProvider) ?? const Workout();

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final text = Theme.of(context).textTheme;
    Widget row(String label, String value, Workout? less, Workout? more) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.titleMedium)),
          IconButton.outlined(tooltip: 'Less $label', onPressed: less == null ? null : () => setState(() => _w = less), icon: const Icon(Icons.remove)),
          SizedBox(width: 76, child: Text(value, textAlign: TextAlign.center, style: text.titleLarge)),
          IconButton.outlined(tooltip: 'More $label', onPressed: more == null ? null : () => setState(() => _w = more), icon: const Icon(Icons.add)),
        ],
      ),
    );
    Workout to({int? warmUp, int? rounds, int? fast, int? easy}) =>
        Workout(warmUp: warmUp ?? _w.warmUp, rounds: rounds ?? _w.rounds, fast: fast ?? _w.fast, easy: easy ?? _w.easy);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(k.gutter, 0, k.gutter, k.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Intervals', style: text.titleLarge),
          SizedBox(height: k.xs),
          Text('A voice says when to go fast and when to ease off.', style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          SizedBox(height: k.lg),
          row('Warm-up', formatDuration(_w.warmUp), _w.warmUp <= 0 ? null : to(warmUp: _w.warmUp - 60), _w.warmUp >= 1800 ? null : to(warmUp: _w.warmUp + 60)),
          row('Rounds', '${_w.rounds}', _w.rounds <= 1 ? null : to(rounds: _w.rounds - 1), _w.rounds >= 30 ? null : to(rounds: _w.rounds + 1)),
          row('Fast', formatDuration(_w.fast), _w.fast <= 15 ? null : to(fast: _w.fast - 15), _w.fast >= 1200 ? null : to(fast: _w.fast + 15)),
          row('Easy', formatDuration(_w.easy), _w.easy <= 15 ? null : to(easy: _w.easy - 15), _w.easy >= 1200 ? null : to(easy: _w.easy + 15)),
          SizedBox(height: k.sm),
          Text('${formatDuration(_w.total)} in all', textAlign: TextAlign.center, style: text.bodyLarge),
          SizedBox(height: k.lg),
          TvcButton(
            label: 'Use these intervals',
            expand: true,
            onPressed: () {
              ref.read(workoutProvider.notifier).set(_w);
              Navigator.pop(context);
            },
          ),
          if (ref.read(workoutProvider) != null)
            TvcButton(
              label: 'No intervals',
              kind: TvcButtonKind.ghost,
              expand: true,
              onPressed: () {
                ref.read(workoutProvider.notifier).set(null);
                Navigator.pop(context);
              },
            ),
        ],
      ),
    );
  }
}
