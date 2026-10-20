import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/domain/track_stats.dart';

const _m = 1 / 111195.08;

TrackPoint p(int tSec, double metersNorth, {double? alt}) => TrackPoint(
  timeMs: tSec * 1000,
  lat: metersNorth * _m,
  lng: 0,
  altitude: alt,
  accuracy: 5,
);

void main() {
  test('11 points 100 m apart, 30 s apart', () {
    final pts = [for (var i = 0; i <= 10; i++) p(i * 30, i * 100.0)];
    final s = computeStats(pts);
    expect(s.distanceMeters, closeTo(1000, 1));
    expect(s.movingSeconds, 300);
    expect(s.elapsedSeconds, 300);
    expect(s.avgSpeedMps, closeTo(1000 / 300, 0.01));
    expect(s.maxSpeedMps, closeTo(100 / 30, 0.01));
  });
  test('gap adds no distance or moving time', () {
    final s = computeStats([p(0, 0), p(10, 20), p(400, 2020)]);
    expect(s.distanceMeters, closeTo(20, 0.5));
    expect(s.movingSeconds, 10);
    expect(s.elapsedSeconds, 400);
  });
  test('empty and single', () {
    expect(computeStats([]).distanceMeters, 0);
    final s = computeStats([p(0, 0)]);
    expect(s.elapsedSeconds, 0);
    expect(s.avgSpeedMps, 0);
  });
  test('noisy altitude gives no gain', () {
    final pts = [
      for (var i = 0; i < 40; i++)
        p(i, i * 3.0, alt: 100.0 + (i.isEven ? 0 : 1)),
    ];
    expect(computeStats(pts).elevationGainMeters, 0);
  });
  test('steady climb 100 to 130', () {
    // Flat lead-in/out so edge smoothing does not eat into the climb.
    double alt(int i) => 100.0 + (i - 5).clamp(0, 30);
    final pts = [for (var i = 0; i < 41; i++) p(i, i * 3.0, alt: alt(i))];
    expect(computeStats(pts).elevationGainMeters, closeTo(30, 1));
  });
}
