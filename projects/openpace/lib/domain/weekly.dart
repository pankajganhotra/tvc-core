import '../data/activity_repository.dart';
import 'track_point.dart';

class SportTotals {
  final double distanceMeters;
  final int movingSeconds;
  final int count;
  const SportTotals({
    this.distanceMeters = 0,
    this.movingSeconds = 0,
    this.count = 0,
  });
}

class WeeklyTotals {
  final Map<Sport, SportTotals> bySport;
  const WeeklyTotals(this.bySport);

  double get distanceMeters =>
      bySport.values.fold(0.0, (s, t) => s + t.distanceMeters);
  int get movingSeconds =>
      bySport.values.fold(0, (s, t) => s + t.movingSeconds);
  int get count => bySport.values.fold(0, (s, t) => s + t.count);
}

/// Totals for the ISO week (Mon 00:00 local, inclusive, to next Mon 00:00,
/// exclusive) containing [now]. Only sports with activities appear.
WeeklyTotals weeklyTotals(List<ActivitySummary> items, DateTime now) {
  final local = now.toLocal();
  // Calendar-day arithmetic via the DateTime constructor is DST-safe.
  final start = DateTime(
    local.year,
    local.month,
    local.day - (local.weekday - 1),
  );
  final end = DateTime(start.year, start.month, start.day + 7);
  final map = <Sport, SportTotals>{};
  for (final a in items) {
    final t = a.startedAt.toLocal();
    if (t.isBefore(start) || !t.isBefore(end)) continue;
    final prev = map[a.sport] ?? const SportTotals();
    map[a.sport] = SportTotals(
      distanceMeters: prev.distanceMeters + a.distanceMeters,
      movingSeconds: prev.movingSeconds + a.movingSeconds,
      count: prev.count + 1,
    );
  }
  return WeeklyTotals(map);
}
