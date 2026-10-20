import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/autopause.dart';
import 'package:openpace/domain/track_point.dart';

TrackPoint _p(int sec, double speed) =>
    TrackPoint(timeMs: sec * 1000, lat: 0, lng: 0, accuracy: 5, speed: speed);

void main() {
  test('run pauses after 10 s slow, resumes above 2x pauseSpeed', () {
    final d = AutoPauseDetector(Sport.run);
    for (var t = 0; t <= 9; t++) {
      expect(d.update(_p(t, 0.2)), false, reason: 't=$t');
    }
    for (var t = 10; t <= 12; t++) {
      expect(d.update(_p(t, 0.2)), true);
    }
    expect(d.paused, true);
    expect(d.update(_p(13, 0.8)), true); // between 0.5 and 1.0: stays paused
    expect(d.update(_p(14, 1.2)), false);
    expect(d.paused, false);
  });

  test('brief slowdown does not pause; ride threshold 1.5', () {
    final d = AutoPauseDetector(Sport.run);
    d.update(_p(0, 0.2));
    d.update(_p(5, 0.2));
    d.update(_p(6, 2.0));
    expect(d.update(_p(14, 0.2)), false);
    final r = AutoPauseDetector(Sport.ride);
    r.update(_p(0, 1.0));
    expect(r.update(_p(11, 1.0)), true);
    expect(r.update(_p(12, 3.5)), false);
  });

  test('derives speed from distance when speed null', () {
    final d = AutoPauseDetector(Sport.run);
    d.update(const TrackPoint(timeMs: 0, lat: 0, lng: 0, accuracy: 5));
    var paused = false;
    for (var t = 1; t <= 12; t++) {
      paused = d.update(
        TrackPoint(timeMs: t * 1000, lat: 0, lng: 0, accuracy: 5),
      );
    }
    expect(paused, true);
  });
}
