import 'geo.dart';
import 'track_point.dart';

class TrackStats {
  final double distanceMeters;
  final int movingSeconds;
  final int elapsedSeconds;
  final double elevationGainMeters;
  final double avgSpeedMps;
  final double maxSpeedMps;

  const TrackStats({
    required this.distanceMeters,
    required this.movingSeconds,
    required this.elapsedSeconds,
    required this.elevationGainMeters,
    required this.avgSpeedMps,
    required this.maxSpeedMps,
  });
}

const double _hysteresisMeters = 3;
const int _smoothWindow = 5;

TrackStats computeStats(List<TrackPoint> pts, {int gapSeconds = 30}) {
  var distance = 0.0;
  var movingMs = 0;
  var maxSpeed = 0.0;
  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final dtMs = b.timeMs - a.timeMs;
    if (dtMs <= 0 || dtMs > gapSeconds * 1000) continue;
    final d = haversineMeters(a.lat, a.lng, b.lat, b.lng);
    distance += d;
    movingMs += dtMs;
    final s = d / (dtMs / 1000);
    if (s > maxSpeed) maxSpeed = s;
  }
  final movingSeconds = movingMs ~/ 1000;
  final elapsed = pts.length < 2
      ? 0
      : (pts.last.timeMs - pts.first.timeMs) ~/ 1000;
  return TrackStats(
    distanceMeters: distance,
    movingSeconds: movingSeconds,
    elapsedSeconds: elapsed,
    elevationGainMeters: _elevationGain(pts),
    avgSpeedMps: movingSeconds == 0 ? 0 : distance / movingSeconds,
    maxSpeedMps: maxSpeed,
  );
}

double _elevationGain(List<TrackPoint> pts) {
  final alts = [
    for (final p in pts)
      if (p.altitude != null) p.altitude!,
  ];
  if (alts.length < 2) return 0;
  const half = _smoothWindow ~/ 2;
  final smooth = <double>[];
  for (var i = 0; i < alts.length; i++) {
    final lo = i - half < 0 ? 0 : i - half;
    final hi = i + half >= alts.length ? alts.length - 1 : i + half;
    var sum = 0.0;
    for (var j = lo; j <= hi; j++) {
      sum += alts[j];
    }
    smooth.add(sum / (hi - lo + 1));
  }
  var ref = smooth.first;
  var gain = 0.0;
  for (final a in smooth.skip(1)) {
    if (a - ref >= _hysteresisMeters) {
      gain += a - ref;
      ref = a;
    } else if (ref - a >= _hysteresisMeters) {
      ref = a;
    }
  }
  return gain;
}
