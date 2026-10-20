import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/domain/weekly.dart';

ActivitySummary a(
  String id,
  DateTime local,
  double dist,
  int secs, {
  Sport sport = Sport.run,
}) => ActivitySummary(
  id: id,
  sport: sport,
  startedAt: local.toUtc(),
  distanceMeters: dist,
  movingSeconds: secs,
);

void main() {
  // Tue 20 Oct 2026; week = Mon 19 Oct .. Mon 26 Oct (local).
  final now = DateTime(2026, 10, 20, 12);

  test('ignores last week and next week', () {
    final t = weeklyTotals([
      a('old', DateTime(2026, 10, 18, 23, 59), 5000, 1500),
      a('next', DateTime(2026, 10, 26, 0, 0), 5000, 1500),
    ], now);
    expect(t.count, 0);
    expect(t.distanceMeters, 0);
  });

  test('Monday 00:00 local is included', () {
    final t = weeklyTotals([a('m', DateTime(2026, 10, 19), 1000, 300)], now);
    expect(t.count, 1);
  });

  test('sums this week per sport', () {
    final t = weeklyTotals([
      a('1', DateTime(2026, 10, 19, 7), 5000, 1500),
      a('2', DateTime(2026, 10, 20, 7), 3000, 900),
      a('3', DateTime(2026, 10, 21, 7), 20000, 3600, sport: Sport.ride),
      a('old', DateTime(2026, 10, 12, 7), 9000, 2000),
    ], now);
    expect(t.bySport[Sport.run]!.distanceMeters, 8000);
    expect(t.bySport[Sport.run]!.movingSeconds, 2400);
    expect(t.bySport[Sport.run]!.count, 2);
    expect(t.bySport[Sport.ride]!.count, 1);
    expect(t.bySport.containsKey(Sport.walk), isFalse);
    expect(t.distanceMeters, 28000);
    expect(t.movingSeconds, 6000);
    expect(t.count, 3);
  });
}
