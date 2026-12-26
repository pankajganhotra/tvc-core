String _two(int n) => n.toString().padLeft(2, '0');

enum Units { km, mi }

/// The person's choice, kept by `unitsProvider`. Every formatter below reads it.
Units units = Units.km;

const double metersPerMile = 1609.344;

/// Length of one split and one route mark in the chosen unit.
double get unitMeters => units == Units.km ? 1000 : metersPerMile;

/// "km" or "mi".
String get unitName => units == Units.km ? 'km' : 'mi';

/// Metres -> a number in the chosen unit.
double toUnit(double m) => m / unitMeters;

/// Speed in m/s -> "5:30 /km" (or "/mi").
String formatPace(double mps) {
  if (!(mps >= 0.3)) return '–:–– /$unitName';
  final total = (unitMeters / mps).round();
  return '${total ~/ 60}:${_two(total % 60)} /$unitName';
}

/// Speed in m/s -> "24.3 km/h" (or "mph").
String formatSpeed(double mps) => units == Units.km
    ? '${(mps * 3.6).toStringAsFixed(1)} km/h'
    : '${(mps * 3600 / metersPerMile).toStringAsFixed(1)} mph';

String formatDistance(double m) {
  if (units == Units.mi) return '${(m / metersPerMile).toStringAsFixed(2)} mi';
  return m >= 1000 ? '${(m / 1000).toStringAsFixed(2)} km' : '${m.round()} m';
}

String formatDuration(int s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(sec)}' : '$m:${_two(sec)}';
}
