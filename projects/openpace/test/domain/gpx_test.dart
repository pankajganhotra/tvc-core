import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/gpx.dart';
import 'package:openpace/domain/track_point.dart';

void main() {
  final pts = [
    for (var i = 0; i < 5; i++)
      TrackPoint(
        timeMs: 1760000000000 + i * 5000,
        lat: 12.9 + i * 0.0001,
        lng: 77.6,
        altitude: i == 2 ? null : 900.0 + i,
        accuracy: 4,
      ),
  ];

  test('round trip keeps points, sport and a name with symbols', () {
    final xml = toGpx([GpxTrack('Tom & "Jerry" <loop>', Sport.ride, pts)]);
    final back = parseGpx(xml);
    expect(back, hasLength(1));
    expect(back[0].name, 'Tom & "Jerry" <loop>');
    expect(back[0].sport, Sport.ride);
    expect(back[0].points, hasLength(5));
    expect(back[0].points[1].timeMs, pts[1].timeMs);
    expect(back[0].points[1].lat, closeTo(pts[1].lat, 1e-9));
    expect(back[0].points[2].altitude, isNull);
    expect(back[0].points[3].altitude, closeTo(903, 0.05));
  });

  test('several tracks in one file', () {
    final xml = toGpx([
      GpxTrack('a', Sport.run, pts),
      GpxTrack('b', Sport.hike, pts),
    ]);
    expect(parseGpx(xml).map((t) => t.sport), [Sport.run, Sport.hike]);
  });

  test('reads a file written by another app', () {
    const xml = '''<?xml version="1.0"?>
<gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1"><trk><name>Lunch</name><type>walking</type><trkseg>
<trkpt lat="1.0" lon="2.0"><ele>10</ele><time>2026-01-01T10:00:00Z</time></trkpt>
<trkpt lat="1.0001" lon="2.0"><time>2026-01-01T10:00:10Z</time></trkpt>
<trkpt lat="1.0002" lon="2.0"></trkpt>
</trkseg></trk></gpx>''';
    final t = parseGpx(xml).single;
    expect(t.sport, Sport.walk);
    expect(t.points, hasLength(2));
    expect(t.points[0].timeMs, DateTime.utc(2026, 1, 1, 10).millisecondsSinceEpoch);
  });

  test('rejects text that is not GPX and tracks without times', () {
    expect(() => parseGpx('hello'), throwsFormatException);
    expect(
      () => parseGpx('<gpx><trk><trkseg><trkpt lat="1" lon="2"/><trkpt lat="1" lon="2"/></trkseg></trk></gpx>'),
      throwsFormatException,
    );
  });
}
