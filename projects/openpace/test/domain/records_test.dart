import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/records.dart';
import 'package:openpace/domain/track_point.dart';

// 0.0001 deg latitude is about 11.1195 m on this sphere; use a straight
// north line with a step in metres converted from degrees.
const mPerDeg = 111194.93;

List<TrackPoint> line(List<double> speedsMps, {int dtS = 1, int startMs = 0}) {
  var lat = 0.0, t = startMs;
  final out = [TrackPoint(timeMs: t, lat: lat, lng: 0, accuracy: 3)];
  for (final v in speedsMps) {
    lat += v * dtS / mPerDeg;
    t += dtS * 1000;
    out.add(TrackPoint(timeMs: t, lat: lat, lng: 0, accuracy: 3));
  }
  return out;
}

void main() {
  test('steady 4 m/s: 400 m takes 100 s', () {
    final t = bestEffort(line(List.filled(600, 4.0)), 400)!;
    expect(t, closeTo(100, 0.5));
  });

  test('finds the fast stretch inside a slow run', () {
    // 500 s at 3 m/s, 100 s at 5 m/s (500 m), 500 s at 3 m/s.
    final pts = line([
      ...List.filled(500, 3.0),
      ...List.filled(100, 5.0),
      ...List.filled(500, 3.0),
    ]);
    expect(bestEffort(pts, 500)!, closeTo(100, 0.5));
    // 1 km: the 500 m at 5 m/s plus 500 m at 3 m/s = 100 + 166.7
    expect(bestEffort(pts, 1000)!, closeTo(266.7, 1.0));
  });

  test('null when the track is shorter than the distance', () {
    expect(bestEffort(line(List.filled(100, 3.0)), 1000), isNull);
    expect(bestEffort(const [], 400), isNull);
  });

  test('pauses add neither time nor distance', () {
    final a = line(List.filled(100, 4.0));
    final gap = a.last.timeMs + 600000; // ten minute pause
    final b = line(List.filled(100, 4.0), startMs: gap);
    // second half starts where the first ended in space
    final shifted = [
      ...a,
      for (final p in b)
        TrackPoint(
          timeMs: p.timeMs,
          lat: a.last.lat + p.lat,
          lng: 0,
          accuracy: 3,
        ),
    ];
    expect(bestEffort(shifted, 800)!, closeTo(200, 1.5));
  });

  test('records fold keeps the better of two activities', () {
    ActivitySummary act(double d, double climb) => ActivitySummary(
      id: 'x',
      sport: Sport.run,
      startedAt: DateTime(2026, 1, 1).toUtc(),
      distanceMeters: d,
      elevationGainMeters: climb,
    );
    final slow = line(List.filled(600, 3.0));
    final fast = line(List.filled(600, 4.0));
    var r = foldRecords(null, act(1800, 20), effortsOf(slow));
    r = foldRecords(r, act(2400, 10), effortsOf(fast));
    expect(r.best[400], closeTo(100, 0.5));
    expect(r.longestMeters, 2400);
    expect(r.highestClimbMeters, 20);
    expect(r.best.containsKey(5000), isFalse);
  });

  test('month and year totals', () {
    ActivitySummary act(DateTime d, double m) => ActivitySummary(
      id: '$d',
      sport: Sport.run,
      startedAt: d.toUtc(),
      distanceMeters: m,
      movingSeconds: 60,
    );
    final items = [
      act(DateTime(2026, 3, 5, 12), 1000),
      act(DateTime(2026, 3, 9, 12), 2000),
      act(DateTime(2026, 12, 9, 12), 500),
      act(DateTime(2025, 6, 9, 12), 7000),
    ];
    final m = monthTotals(items, 2026);
    expect(m[2].distanceMeters, 3000);
    expect(m[2].count, 2);
    expect(m[11].distanceMeters, 500);
    expect(m[0].count, 0);
    final y = yearTotals(items);
    expect(y.keys.toList(), [2026, 2025]);
    expect(y[2025]!.distanceMeters, 7000);
  });
}
