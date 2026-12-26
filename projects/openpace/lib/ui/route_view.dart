import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/series.dart';

/// The route drawn as the hero of an activity: line, start, finish, a mark at each [markEvery]
/// metres and an optional [selected] sample from the charts. No map tiles, so it works offline.
class RouteView extends StatelessWidget {
  const RouteView({
    super.key,
    required this.series,
    this.selected,
    this.markEvery = 1000,
    this.markLabel = 'km',
    this.aspect = 1.1,
  });

  final List<SeriesPoint> series;
  final int? selected;
  final double markEvery;
  final String markLabel;
  final double aspect;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Route map. Start, finish and a mark at every $markLabel.',
      child: AspectRatio(
        aspectRatio: aspect,
        child: CustomPaint(
          painter: RoutePainter(
            series: series,
            selected: selected,
            markEvery: markEvery,
            line: s.primary,
            start: s.onSurface,
            ink: s.onSurface,
            paper: s.surfaceContainerLow,
            accent: s.secondary,
            contour: s.outlineVariant,
            textStyle:
                Theme.of(context).textTheme.labelSmall ??
                const TextStyle(fontSize: 11),
          ),
        ),
      ),
    );
  }
}

class RoutePainter extends CustomPainter {
  RoutePainter({
    required this.series,
    required this.selected,
    required this.markEvery,
    required this.line,
    required this.start,
    required this.ink,
    required this.paper,
    required this.accent,
    required this.contour,
    required this.textStyle,
    this.thumb = false,
  });

  final List<SeriesPoint> series;
  final int? selected;
  final double markEvery;
  final Color line, start, ink, paper, accent, contour;
  final TextStyle textStyle;

  /// Thumbnail mode: just the line, thicker, no marks or text.
  final bool thumb;

  /// Maps lat/lng to the box. Longitude is squeezed by cos(latitude) so shapes are not stretched.
  static List<Offset> project(List<SeriesPoint> s, Size size, double pad) {
    if (s.isEmpty) return [];
    var minLat = s.first.lat,
        maxLat = s.first.lat,
        minLng = s.first.lng,
        maxLng = s.first.lng;
    for (final p in s) {
      minLat = math.min(minLat, p.lat);
      maxLat = math.max(maxLat, p.lat);
      minLng = math.min(minLng, p.lng);
      maxLng = math.max(maxLng, p.lng);
    }
    final k = math.cos((minLat + maxLat) / 2 * math.pi / 180);
    final w = math.max((maxLng - minLng) * k, 1e-7),
        h = math.max(maxLat - minLat, 1e-7);
    final aw = size.width - 2 * pad, ah = size.height - 2 * pad;
    final scale = math.min(aw / w, ah / h);
    final ox = pad + (aw - w * scale) / 2, oy = pad + (ah - h * scale) / 2;
    return [
      for (final p in s)
        Offset(
          ox + (p.lng - minLng) * k * scale,
          oy + (maxLat - p.lat) * scale,
        ),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (!thumb) {
      canvas.clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)),
        Paint()..color = paper,
      );
      // Faint contour rings behind the route.
      final ring = Paint()
        ..color = contour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      final c = Offset(size.width * 0.62, size.height * 0.38);
      for (var i = 1; i <= 6; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: c,
            width: size.width * 0.28 * i,
            height: size.height * 0.2 * i,
          ),
          ring,
        );
      }
    }
    final pad = thumb ? 6.0 : 32.0;
    final pts = project(series, size, pad);
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = thumb ? 2.5 : 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (thumb) return;

    // Kilometre marks: small ticks with the number, thinned so they never crowd.
    final total = series.last.distance;
    final every = total / markEvery > 24 ? markEvery * 5 : markEvery;
    for (var m = every; m < total - every * 0.3; m += every) {
      final i = nearestByDistance(series, m);
      _dot(canvas, pts[i], 5, paper, ink, 2);
      _label(canvas, '${(m / markEvery).round()}', pts[i], size);
    }
    _dot(canvas, pts.first, 9, start, paper, 3); // start
    _flag(canvas, pts.last); // finish
    if (selected != null && selected! < pts.length) {
      _dot(canvas, pts[selected!], 11, accent, paper, 4);
    }
  }

  void _dot(
    Canvas c,
    Offset o,
    double r,
    Color fill,
    Color edge,
    double ringW,
  ) {
    c.drawCircle(o, r + ringW, Paint()..color = edge);
    c.drawCircle(o, r, Paint()..color = fill);
  }

  void _flag(Canvas c, Offset o) {
    final r = Rect.fromCenter(center: o, width: 22, height: 22);
    c.drawRRect(
      RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(8)),
      Paint()..color = paper,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = ink,
    );
    final sq = Paint()..color = paper;
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        if ((i + j).isEven) {
          c.drawRect(
            Rect.fromLTWH(r.left + 2 + i * 6, r.top + 2 + j * 6, 6, 6),
            sq,
          );
        }
      }
    }
  }

  void _label(Canvas c, String t, Offset o, Size size) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: textStyle.copyWith(color: ink, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = (o.dx + 9 + tp.width > size.width) ? -tp.width - 9 : 9;
    tp.paint(c, o + Offset(dx.toDouble(), -tp.height - 2));
  }

  @override
  bool shouldRepaint(RoutePainter old) =>
      old.series != series ||
      old.selected != selected ||
      old.line != line ||
      old.paper != paper;
}
