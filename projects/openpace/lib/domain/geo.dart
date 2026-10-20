import 'dart:math' as math;

const double earthRadiusMeters = 6371008.8;

/// Great-circle distance in meters between two lat/lng points (degrees).
double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
  const toRad = math.pi / 180;
  final dLat = (lat2 - lat1) * toRad;
  final dLng = (lng2 - lng1) * toRad;
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1 * toRad) *
          math.cos(lat2 * toRad) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * earthRadiusMeters * math.asin(math.min(1.0, math.sqrt(a)));
}
