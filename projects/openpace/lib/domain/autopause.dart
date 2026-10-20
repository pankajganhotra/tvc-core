import 'geo.dart';
import 'track_point.dart';

/// Pauses after 10 s (by point timestamps) below pauseSpeed; resumes on the
/// first point above 2 x pauseSpeed.
class AutoPauseDetector {
  final double pauseSpeed;
  bool _paused = false;
  int? _belowSinceMs;
  TrackPoint? _prev;

  AutoPauseDetector(Sport sport) : pauseSpeed = sport == Sport.ride ? 1.5 : 0.5;

  bool get paused => _paused;

  bool update(TrackPoint p) {
    final prev = _prev;
    _prev = p;

    double? speed = p.speed;
    if (speed == null && prev != null && p.timeMs > prev.timeMs) {
      speed =
          haversineMeters(prev.lat, prev.lng, p.lat, p.lng) /
          ((p.timeMs - prev.timeMs) / 1000);
    }
    if (speed == null) return _paused; // no information yet

    if (_paused) {
      if (speed > 2 * pauseSpeed) {
        _paused = false;
        _belowSinceMs = null;
      }
    } else if (speed < pauseSpeed) {
      _belowSinceMs ??= p.timeMs;
      if (p.timeMs - _belowSinceMs! >= 10000) _paused = true;
    } else {
      _belowSinceMs = null;
    }
    return _paused;
  }
}
