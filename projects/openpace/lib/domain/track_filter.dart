import 'geo.dart';
import 'track_point.dart';

export 'track_point.dart' show Sport;

const Map<Sport, double> maxSpeedMps = {
  Sport.run: 12,
  Sport.walk: 4,
  Sport.hike: 4,
  Sport.ride: 30,
};

const double maxAccuracyMeters = 25;
const double minMoveMeters = 2;

/// Drops inaccurate, implausibly fast and sub-2 m points.
List<TrackPoint> filterTrack(List<TrackPoint> raw, Sport sport) {
  final out = <TrackPoint>[];
  final limit = maxSpeedMps[sport]!;
  for (final p in raw) {
    if (p.accuracy > maxAccuracyMeters) continue;
    if (out.isEmpty) {
      out.add(p);
      continue;
    }
    final last = out.last;
    final d = haversineMeters(last.lat, last.lng, p.lat, p.lng);
    if (d < minMoveMeters) continue;
    final dt = (p.timeMs - last.timeMs) / 1000;
    if (dt <= 0) continue;
    if (d / dt > limit) continue;
    out.add(p);
  }
  return out;
}
