import 'package:xml/xml.dart';

import 'track_point.dart';

/// One track read from, or written to, a GPX file.
class GpxTrack {
  final String name;
  final Sport sport;
  final List<TrackPoint> points;
  const GpxTrack(this.name, this.sport, this.points);
}

String _type(Sport s) => switch (s) {
  Sport.run => 'running',
  Sport.ride => 'cycling',
  Sport.walk => 'walking',
  Sport.hike => 'hiking',
};

Sport _sportOf(String? t) {
  final v = (t ?? '').toLowerCase();
  if (v.contains('cycl') || v.contains('bik') || v.contains('ride')) {
    return Sport.ride;
  }
  if (v.contains('hik')) return Sport.hike;
  if (v.contains('walk')) return Sport.walk;
  return Sport.run;
}

/// GPX 1.1 with one `<trk>` per activity.
String toGpx(List<GpxTrack> tracks) {
  final b = XmlBuilder();
  b.processing('xml', 'version="1.0" encoding="UTF-8"');
  b.element(
    'gpx',
    attributes: {
      'version': '1.1',
      'creator': 'OpenPace',
      'xmlns': 'http://www.topografix.com/GPX/1/1',
    },
    nest: () {
      for (final t in tracks) {
        b.element(
          'trk',
          nest: () {
            b.element('name', nest: t.name);
            b.element('type', nest: _type(t.sport));
            b.element(
              'trkseg',
              nest: () {
                for (final p in t.points) {
                  b.element(
                    'trkpt',
                    attributes: {'lat': '${p.lat}', 'lon': '${p.lng}'},
                    nest: () {
                      if (p.altitude != null) {
                        b.element('ele', nest: p.altitude!.toStringAsFixed(1));
                      }
                      b.element(
                        'time',
                        nest: DateTime.fromMillisecondsSinceEpoch(
                          p.timeMs,
                          isUtc: true,
                        ).toIso8601String(),
                      );
                    },
                  );
                }
              },
            );
          },
        );
      }
    },
  );
  return b.buildDocument().toXmlString();
}

/// Reads every `<trk>` that has at least two timed points. Throws
/// [FormatException] if the text is not GPX or has nothing usable.
List<GpxTrack> parseGpx(String text) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(text);
  } on XmlException {
    throw const FormatException('This file is not a GPX file.');
  }
  final out = <GpxTrack>[];
  for (final trk in doc.findAllElements('trk')) {
    final pts = <TrackPoint>[];
    for (final e in trk.findAllElements('trkpt')) {
      final lat = double.tryParse(e.getAttribute('lat') ?? '');
      final lng = double.tryParse(e.getAttribute('lon') ?? '');
      final time = DateTime.tryParse(
        e.getElement('time')?.innerText.trim() ?? '',
      );
      if (lat == null || lng == null || time == null) continue;
      pts.add(
        TrackPoint(
          timeMs: time.toUtc().millisecondsSinceEpoch,
          lat: lat,
          lng: lng,
          altitude: double.tryParse(e.getElement('ele')?.innerText.trim() ?? ''),
          accuracy: 5,
        ),
      );
    }
    if (pts.length < 2) continue;
    out.add(
      GpxTrack(
        trk.getElement('name')?.innerText.trim() ?? '',
        _sportOf(trk.getElement('type')?.innerText),
        pts,
      ),
    );
  }
  if (out.isEmpty) {
    throw const FormatException(
      'No timed track was found in this file. A GPX track needs a time on each point.',
    );
  }
  return out;
}
