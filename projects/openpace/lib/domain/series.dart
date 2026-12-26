import 'geo.dart';
import 'track_point.dart';

/// One sample of a track for drawing: cumulative distance, moving seconds, smoothed speed.
class SeriesPoint {
  final double distance; // metres from start
  final int seconds; // moving seconds from start
  final double speedMps; // smoothed
  final double? altitude;
  final double lat, lng;

  const SeriesPoint({
    required this.distance,
    required this.seconds,
    required this.speedMps,
    required this.altitude,
    required this.lat,
    required this.lng,
  });
}

/// Turns a filtered track into at most [maxPoints] chart samples. Gaps over [gapSeconds] add no
/// distance or time (same rule as `computeStats`). Speed is averaged over about [window] metres
/// so pace does not jitter.
List<SeriesPoint> buildSeries(
  List<TrackPoint> pts, {
  int maxPoints = 240,
  int gapSeconds = 30,
  double window = 40,
}) {
  if (pts.length < 2) return [];
  final dist = <double>[0];
  final secs = <double>[0];
  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final dt = b.timeMs - a.timeMs;
    var d = 0.0, t = 0.0;
    if (dt > 0 && dt <= gapSeconds * 1000) {
      d = haversineMeters(a.lat, a.lng, b.lat, b.lng);
      t = dt / 1000;
    }
    dist.add(dist.last + d);
    secs.add(secs.last + t);
  }
  final out = <SeriesPoint>[];
  var lo = 0;
  for (var i = 0; i < pts.length; i++) {
    while (dist[i] - dist[lo] > window && lo < i) {
      lo++;
    }
    final dd = dist[i] - dist[lo], tt = secs[i] - secs[lo];
    out.add(
      SeriesPoint(
        distance: dist[i],
        seconds: secs[i].round(),
        speedMps: tt > 0 ? dd / tt : 0,
        altitude: pts[i].altitude,
        lat: pts[i].lat,
        lng: pts[i].lng,
      ),
    );
  }
  if (out.length <= maxPoints) return out;
  final step = (out.length - 1) / (maxPoints - 1);
  return [for (var i = 0; i < maxPoints; i++) out[(i * step).round()]];
}

/// Index of the sample whose distance is closest to [metres].
int nearestByDistance(List<SeriesPoint> s, double metres) {
  var lo = 0, hi = s.length - 1;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    if (s[mid].distance < metres) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  if (lo > 0 && (metres - s[lo - 1].distance) < (s[lo].distance - metres)) {
    return lo - 1;
  }
  return lo;
}
