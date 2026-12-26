import '../data/activity_repository.dart';

/// Monday 00:00 local of the week containing [d].
DateTime weekStart(DateTime d) {
  final l = d.toLocal();
  return DateTime(l.year, l.month, l.day - (l.weekday - 1));
}

/// Distance in metres for each of the last [weeks] ISO weeks, oldest first; the last entry is
/// the week containing [now].
List<double> weeklyDistances(
  List<ActivitySummary> items,
  DateTime now, {
  int weeks = 12,
}) {
  final first = weekStart(now);
  final out = List<double>.filled(weeks, 0);
  for (final a in items) {
    final s = weekStart(a.startedAt);
    final idx = weeks - 1 - _weeksBetween(s, first);
    if (idx >= 0 && idx < weeks) out[idx] += a.distanceMeters;
  }
  return out;
}

int _weeksBetween(DateTime a, DateTime b) =>
    DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays ~/
    7;

/// Days in a row with at least one activity, counted back from today. A streak is still alive
/// if today has no activity yet but yesterday did.
int streakDays(List<ActivitySummary> items, DateTime now) {
  final days = <DateTime>{for (final a in items) _day(a.startedAt.toLocal())};
  var d = _day(now.toLocal());
  if (!days.contains(d)) d = DateTime(d.year, d.month, d.day - 1);
  var n = 0;
  while (days.contains(d)) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

/// Activities of one calendar month (local time) by day of the month.
Map<int, List<ActivitySummary>> monthDays(
  List<ActivitySummary> items,
  int year,
  int month,
) {
  final out = <int, List<ActivitySummary>>{};
  for (final a in items) {
    final t = a.startedAt.toLocal();
    if (t.year == year && t.month == month) (out[t.day] ??= []).add(a);
  }
  return out;
}

DateTime _day(DateTime l) => DateTime(l.year, l.month, l.day);
