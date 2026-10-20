enum Sport { run, ride, walk, hike }

class TrackPoint {
  /// UTC epoch milliseconds.
  final int timeMs;
  final double lat, lng;
  final double? altitude;
  final double accuracy;
  final double? speed;

  const TrackPoint({
    required this.timeMs,
    required this.lat,
    required this.lng,
    this.altitude,
    required this.accuracy,
    this.speed,
  });

  @override
  bool operator ==(Object other) =>
      other is TrackPoint &&
      other.timeMs == timeMs &&
      other.lat == lat &&
      other.lng == lng &&
      other.altitude == altitude &&
      other.accuracy == accuracy &&
      other.speed == speed;

  @override
  int get hashCode => Object.hash(timeMs, lat, lng, altitude, accuracy, speed);

  @override
  String toString() =>
      'TrackPoint($timeMs, $lat, $lng, alt=$altitude, acc=$accuracy, spd=$speed)';
}
