import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/series.dart';
import 'package:openpace/domain/track_point.dart';

// 0.0001 deg of latitude is about 11.12 m. One point per second = about 11 m/s.
List<TrackPoint> line(int n, {int stepMs = 1000, double dLat = 0.0001}) => [
  for (var i = 0; i < n; i++)
    TrackPoint(
      timeMs: i * stepMs,
      lat: i * dLat,
      lng: 0,
      altitude: 10.0 + i,
      accuracy: 5,
    ),
];

void main() {
  test('too short gives empty', () => expect(buildSeries(line(1)), isEmpty));

  test('distance and speed on a steady line', () {
    final s = buildSeries(line(101));
    expect(s.last.distance, closeTo(1112, 3));
    expect(s.last.seconds, 100);
    expect(s[50].speedMps, closeTo(11.12, 0.3));
  });

  test('gap adds no distance or time', () {
    final pts = [
      ...line(10),
      ...line(10).map(
        (p) => TrackPoint(
          timeMs: p.timeMs + 600000,
          lat: p.lat + 0.01,
          lng: 0,
          accuracy: 5,
        ),
      ),
    ];
    final s = buildSeries(pts);
    expect(s.last.seconds, 18);
    expect(s.last.distance, lessThan(300));
  });

  test('is capped at maxPoints and keeps both ends', () {
    final s = buildSeries(line(1000), maxPoints: 100);
    expect(s.length, 100);
    expect(s.first.distance, 0);
    expect(s.last.seconds, 999);
  });

  test('nearestByDistance', () {
    final s = buildSeries(line(11));
    expect(nearestByDistance(s, -5), 0);
    expect(nearestByDistance(s, 55), 5);
    expect(nearestByDistance(s, 9999), 10);
  });
}
