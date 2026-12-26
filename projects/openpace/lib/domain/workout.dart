/// Intervals by the clock: a warm-up, then [rounds] of fast and easy.
class Workout {
  final int warmUp, rounds, fast, easy; // seconds, except rounds
  const Workout({this.warmUp = 300, this.rounds = 6, this.fast = 60, this.easy = 60});

  int get total => warmUp + rounds * (fast + easy);

  String get save => '$warmUp,$rounds,$fast,$easy';
  static Workout? read(String? v) {
    final n = [for (final x in (v ?? '').split(',')) int.tryParse(x)];
    if (n.length != 4 || n.any((x) => x == null || x < 0) || n[1]! < 1 || n[2]! < 1) return null;
    return Workout(warmUp: n[0]!, rounds: n[1]!, fast: n[2]!, easy: n[3]!);
  }
}

enum StepKind { warmUp, fast, easy, done }

class WorkoutStep {
  final StepKind kind;
  final int round, left; // seconds left in this step
  const WorkoutStep(this.kind, this.round, this.left);
}

/// What to do [seconds] after the start.
WorkoutStep stepAt(Workout w, int seconds) {
  if (seconds < w.warmUp) return WorkoutStep(StepKind.warmUp, 0, w.warmUp - seconds);
  if (seconds >= w.total) return WorkoutStep(StepKind.done, w.rounds, 0);
  final t = seconds - w.warmUp, one = w.fast + w.easy, r = t ~/ one, into = t % one;
  return into < w.fast
      ? WorkoutStep(StepKind.fast, r + 1, w.fast - into)
      : WorkoutStep(StepKind.easy, r + 1, one - into);
}

/// Said when a step begins, or null in the middle of one.
String? cue(Workout w, int seconds) {
  final now = stepAt(w, seconds);
  if (seconds > 0) {
    final before = stepAt(w, seconds - 1);
    if (before.kind == now.kind && before.round == now.round) return null;
  }
  return switch (now.kind) {
    StepKind.warmUp => 'Warm up. ${spokenLength(w.warmUp)}.',
    StepKind.fast => 'Fast. Round ${now.round} of ${w.rounds}. ${spokenLength(w.fast)}.',
    StepKind.easy => 'Easy. ${spokenLength(w.easy)}.',
    StepKind.done => 'Intervals done. Well run.',
  };
}

String spokenLength(int s) {
  final m = s ~/ 60, r = s % 60;
  return [
    if (m > 0) '$m ${m == 1 ? 'minute' : 'minutes'}',
    if (r > 0) '$r seconds',
  ].join(' ');
}
