import 'geo.dart';
import 'track_point.dart';

class Split {
  final int index;
  final double meters;
  final int seconds;
  final double elevationDelta;

  const Split({
    required this.index,
    required this.meters,
    required this.seconds,
    required this.elevationDelta,
  });

  @override
  String toString() =>
      'Split($index, ${meters}m, ${seconds}s, d$elevationDelta)';
}

/// Splits the track every [splitMeters]; crossing time and altitude are
/// linearly interpolated. A trailing partial split is included if non-empty.
List<Split> computeSplits(List<TrackPoint> pts, {double splitMeters = 1000}) {
  final out = <Split>[];
  if (pts.length < 2) return out;

  var cum = 0.0;
  var next = splitMeters;
  var startCum = 0.0;
  var startTime = pts.first.timeMs.toDouble();
  double? startAlt = pts.first.altitude;

  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final d = haversineMeters(a.lat, a.lng, b.lat, b.lng);
    final c1 = cum + d;
    while (d > 0 && next <= c1) {
      final f = (next - cum) / d;
      final t = a.timeMs + (b.timeMs - a.timeMs) * f;
      final alt = (a.altitude != null && b.altitude != null)
          ? a.altitude! + (b.altitude! - a.altitude!) * f
          : null;
      out.add(
        Split(
          index: out.length + 1,
          meters: next - startCum,
          seconds: ((t - startTime) / 1000).round(),
          elevationDelta: (alt != null && startAlt != null)
              ? alt - startAlt
              : 0,
        ),
      );
      startCum = next;
      startTime = t;
      startAlt = alt;
      next += splitMeters;
    }
    cum = c1;
  }

  final rest = cum - startCum;
  if (rest > 0.01) {
    final last = pts.last;
    out.add(
      Split(
        index: out.length + 1,
        meters: rest,
        seconds: ((last.timeMs - startTime) / 1000).round(),
        elevationDelta: (last.altitude != null && startAlt != null)
            ? last.altitude! - startAlt
            : 0,
      ),
    );
  }
  return out;
}
