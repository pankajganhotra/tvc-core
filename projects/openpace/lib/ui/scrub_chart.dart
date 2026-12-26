import 'package:material_ui/material_ui.dart';

/// A line chart you drag a finger along. [values] are plotted against [xs] (metres); the
/// chart reports the touched sample index through [onSelect] and null when the finger lifts.
/// A null value breaks the line. [formatY] makes the labels and the readout.
class ScrubChart extends StatelessWidget {
  const ScrubChart({
    super.key,
    required this.title,
    required this.xs,
    required this.values,
    required this.formatY,
    required this.onSelect,
    this.selected,
    this.height = 140,
    this.invertLabels = false,
  });

  final String title;
  final List<double> xs;
  final List<double?> values;
  final String Function(double) formatY;
  final ValueChanged<int?> onSelect;
  final int? selected;
  final double height;

  /// Show the larger value at the bottom (pace: a smaller number is faster).
  final bool invertLabels;

  void _touch(Offset local, double width) {
    if (xs.isEmpty) return;
    final f = (local.dx / width).clamp(0.0, 1.0);
    final target = xs.first + (xs.last - xs.first) * f;
    var best = 0;
    var gap = double.infinity;
    for (var i = 0; i < xs.length; i++) {
      final g = (xs[i] - target).abs();
      if (g < gap) {
        gap = g;
        best = i;
      }
    }
    onSelect(best);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final sel = selected;
    final readout = sel != null && sel < values.length && values[sel] != null
        ? formatY(values[sel]!)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: text.titleMedium)),
            Text(
              readout ?? 'Drag to explore',
              style: text.labelLarge?.copyWith(
                color: readout == null ? s.onSurfaceVariant : s.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          label: '$title chart. Drag to read values along the route.',
          child: LayoutBuilder(
            builder: (context, c) {
              return Listener(
                onPointerUp: (_) => onSelect(null),
                onPointerCancel: (_) => onSelect(null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) =>
                      _touch(d.localPosition, c.maxWidth),
                  onHorizontalDragUpdate: (d) =>
                      _touch(d.localPosition, c.maxWidth),
                  onHorizontalDragEnd: (_) => onSelect(null),
                  onHorizontalDragCancel: () => onSelect(null),
                  child: SizedBox(
                    height: height,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _ChartPainter(
                        xs: xs,
                        values: values,
                        selected: sel,
                        line: s.primary,
                        fill: s.primary.withValues(alpha: 0.14),
                        grid: s.outlineVariant,
                        marker: s.secondary,
                        labelStyle: (text.labelSmall ?? const TextStyle())
                            .copyWith(color: s.onSurfaceVariant),
                        formatY: formatY,
                        invertLabels: invertLabels,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.xs,
    required this.values,
    required this.selected,
    required this.line,
    required this.fill,
    required this.grid,
    required this.marker,
    required this.labelStyle,
    required this.formatY,
    required this.invertLabels,
  });

  final List<double> xs;
  final List<double?> values;
  final int? selected;
  final Color line, fill, grid, marker;
  final TextStyle labelStyle;
  final String Function(double) formatY;
  final bool invertLabels;

  @override
  void paint(Canvas canvas, Size size) {
    final vs = [
      for (final v in values)
        if (v != null) v,
    ];
    if (vs.length < 2 || xs.length != values.length) return;
    var lo = vs.reduce((a, b) => a < b ? a : b),
        hi = vs.reduce((a, b) => a > b ? a : b);
    if (hi - lo < 1e-6) {
      lo -= 1;
      hi += 1;
    }
    final padY = (hi - lo) * 0.1;
    lo -= padY;
    hi += padY;
    final x0 = xs.first, x1 = xs.last == xs.first ? xs.first + 1 : xs.last;
    Offset at(int i) => Offset(
      (xs[i] - x0) / (x1 - x0) * size.width,
      size.height - (values[i]! - lo) / (hi - lo) * size.height,
    );
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final path = Path();
    final area = Path();
    Offset? first, last;
    var open = false;
    for (var i = 0; i < values.length; i++) {
      if (values[i] == null) {
        open = false;
        continue;
      }
      final p = at(i);
      if (!open) {
        path.moveTo(p.dx, p.dy);
        area.moveTo(p.dx, size.height);
        area.lineTo(p.dx, p.dy);
        open = true;
      } else {
        path.lineTo(p.dx, p.dy);
        area.lineTo(p.dx, p.dy);
      }
      first ??= p;
      last = p;
    }
    if (first != null && last != null) {
      area.lineTo(last.dx, size.height);
      canvas.drawPath(area, Paint()..color = fill);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    // Top and bottom labels.
    final top = formatY(invertLabels ? lo : hi),
        bottom = formatY(invertLabels ? hi : lo);
    _text(canvas, top, const Offset(4, 2));
    _text(canvas, bottom, Offset(4, size.height - 16));
    final sel = selected;
    if (sel != null && sel < values.length && values[sel] != null) {
      final p = at(sel);
      canvas.drawLine(
        Offset(p.dx, 0),
        Offset(p.dx, size.height),
        Paint()
          ..color = marker
          ..strokeWidth = 2,
      );
      canvas.drawCircle(p, 7, Paint()..color = marker);
      canvas.drawCircle(p, 3, Paint()..color = Colors.white);
    }
  }

  void _text(Canvas c, String t, Offset o) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, o);
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.selected != selected || old.values != values || old.line != line;
}
