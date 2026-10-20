import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/track_filter.dart';
import 'package:openpace/domain/track_point.dart';

// ~1 m of latitude in degrees.
const _m = 1 / 111195.08;

TrackPoint p(int t, double metersNorth, {double acc = 5}) =>
    TrackPoint(timeMs: t, lat: metersNorth * _m, lng: 0, accuracy: acc);

void main() {
  test('drops poor accuracy', () {
    final out = filterTrack([
      p(0, 0),
      p(1000, 10, acc: 40),
      p(2000, 10),
    ], Sport.run);
    expect(out.length, 2);
    expect(out.last.timeMs, 2000);
  });
  test('drops 200 m jump in 1 s for run', () {
    final out = filterTrack([p(0, 0), p(1000, 200), p(2000, 5)], Sport.run);
    expect(out.length, 2);
    expect(out.last.timeMs, 2000);
  });
  test('keeps 5 m move', () {
    expect(filterTrack([p(0, 0), p(2000, 5)], Sport.run).length, 2);
  });
  test('drops moves under 2 m', () {
    expect(filterTrack([p(0, 0), p(2000, 1)], Sport.run).length, 1);
  });
  test('first point with bad accuracy dropped', () {
    expect(filterTrack([p(0, 0, acc: 30), p(1000, 5)], Sport.run).length, 1);
  });
  test('maxSpeedMps values', () {
    expect(maxSpeedMps[Sport.ride], 30);
    expect(maxSpeedMps[Sport.walk], 4);
  });
}
