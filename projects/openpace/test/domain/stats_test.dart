import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/stats.dart';
import 'package:openpace/domain/track_point.dart';

ActivitySummary a(DateTime local, double m) => ActivitySummary(
  id: '$local',
  sport: Sport.run,
  startedAt: local.toUtc(),
  distanceMeters: m,
);

void main() {
  final now = DateTime(2026, 10, 21, 12); // Wed; week starts Mon 19 Oct

  test('weeklyDistances buckets 12 weeks, newest last, ignores older', () {
    final w = weeklyDistances([
      a(DateTime(2026, 10, 19, 7), 5000),
      a(DateTime(2026, 10, 20, 7), 3000),
      a(DateTime(2026, 10, 18, 22), 10000), // last week (Sun)
      a(DateTime(2026, 8, 3, 7), 7000), // exactly 11 weeks back: first bucket
      a(DateTime(2026, 7, 27, 7), 9999), // 12 weeks back: out
    ], now);
    expect(w.length, 12);
    expect(w.last, 8000);
    expect(w[10], 10000);
    expect(w.first, 7000);
    expect(w.fold<double>(0, (s, v) => s + v), 25000);
  });

  test('streak counts back from today, stays alive until the day ends', () {
    expect(streakDays([], now), 0);
    final run = [
      a(DateTime(2026, 10, 21, 7), 1),
      a(DateTime(2026, 10, 20, 7), 1),
      a(DateTime(2026, 10, 19, 7), 1),
    ];
    expect(streakDays(run, now), 3);
    expect(
      streakDays(run.sublist(1), now),
      2,
    ); // nothing yet today: yesterday's run keeps it
    expect(
      streakDays([a(DateTime(2026, 10, 18, 7), 1)], now),
      0,
    ); // two days ago: broken
  });

  test('streak crosses a month end and counts two runs in a day once', () {
    final items = [
      a(DateTime(2026, 10, 1, 7), 1),
      a(DateTime(2026, 10, 1, 18), 1),
      a(DateTime(2026, 9, 30, 7), 1),
    ];
    expect(streakDays(items, DateTime(2026, 10, 1, 20)), 2);
  });
}
