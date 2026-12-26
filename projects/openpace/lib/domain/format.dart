String _two(int n) => n.toString().padLeft(2, '0');

/// Speed in m/s -> "5:30 /km".
String formatPace(double mps) {
  if (!(mps >= 0.3)) return '–:–– /km';
  final total = (1000 / mps).round();
  return '${total ~/ 60}:${_two(total % 60)} /km';
}

/// Speed in m/s -> "24.3 km/h".
String formatSpeed(double mps) => '${(mps * 3.6).toStringAsFixed(1)} km/h';

String formatDistance(double m) =>
    m >= 1000 ? '${(m / 1000).toStringAsFixed(2)} km' : '${m.round()} m';

String formatDuration(int s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(sec)}' : '$m:${_two(sec)}';
}
