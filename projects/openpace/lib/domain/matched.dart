import 'geo.dart';
import 'series.dart';

/// True if both tracks follow the same way in the same direction: at every tenth of the way they
/// are within [near] metres of each other.
bool sameRoute(List<SeriesPoint> a, List<SeriesPoint> b, {double near = 80}) {
  if (a.length < 2 || b.length < 2) return false;
  for (var i = 0; i <= 10; i++) {
    final (la, ga) = _at(a, i / 10);
    final (lb, gb) = _at(b, i / 10);
    if (haversineMeters(la, ga, lb, gb) > near) return false;
  }
  return true;
}

/// The place after a share [f] of the distance, between the two samples around it.
(double, double) _at(List<SeriesPoint> s, double f) {
  final want = s.last.distance * f;
  final j = s.indexWhere((p) => p.distance >= want);
  if (j <= 0) return (s.first.lat, s.first.lng);
  final p = s[j - 1], q = s[j], d = q.distance - p.distance;
  final t = d <= 0 ? 0.0 : (want - p.distance) / d;
  return (p.lat + (q.lat - p.lat) * t, p.lng + (q.lng - p.lng) * t);
}

/// The track without the first and last [metres], so a shared picture does not show a front door.
/// Shorter tracks lose at most a quarter at each end.
List<SeriesPoint> hideEnds(List<SeriesPoint> s, {double metres = 200}) {
  if (s.length < 2) return s;
  final total = s.last.distance, cut = metres < total / 4 ? metres : total / 4;
  return [for (final p in s) if (p.distance >= cut && p.distance <= total - cut) p];
}
