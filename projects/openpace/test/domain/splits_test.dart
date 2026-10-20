import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/splits.dart';
import 'package:openpace/domain/track_point.dart';

const _degPer100m = 100 / 111194.93;

List<TrackPoint> _track(int n, {bool alt = false}) => [
      for (var i = 0; i < n; i++)
        TrackPoint(
          timeMs: i * 10000,
          lat: i * _degPer100m,
          lng: 0,
          altitude: alt ? i * 1.0 : null,
          accuracy: 5,
        ),
    ];

void main() {
  test('2.5 km track gives 3 splits [1000,1000,500]', () {
    final s = computeSplits(_track(26));
    expect(s.map((e) => e.index), [1, 2, 3]);
    expect(s[0].meters, closeTo(1000, 1));
    expect(s[1].meters, closeTo(1000, 1));
    expect(s[2].meters, closeTo(500, 1));
    expect(s.map((e) => e.seconds), [100, 100, 50]);
    expect(s[0].elevationDelta, 0);
  });

  test('elevation delta interpolated', () {
    final s = computeSplits(_track(26, alt: true));
    expect(s[0].elevationDelta, closeTo(10, 0.1));
    expect(s[2].elevationDelta, closeTo(5, 0.1));
  });

  test('exact multiple has no empty trailing split; empty input ok', () {
    expect(computeSplits(_track(11)).length, 1);
    expect(computeSplits([]), isEmpty);
    expect(computeSplits(_track(1)), isEmpty);
  });
}
