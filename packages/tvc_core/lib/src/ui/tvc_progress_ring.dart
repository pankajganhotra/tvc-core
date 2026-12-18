import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Progress ring: fills 0 to [value] of [target] on first build. Over target the ring stays
/// full in the secondary colour (never error red). Holds no domain logic: pass the text for the
/// middle as [centre], or leave it out for label / number / unit.
class TvcProgressRing extends StatelessWidget {
  const TvcProgressRing({
    super.key,
    required this.value,
    required this.target,
    this.label,
    this.unit,
    this.centre,
    this.size = 200,
    this.stroke = 16,
    this.semanticsLabel,
  }) : assert(target > 0);

  final double value, target;
  final String? label, unit;

  /// Replaces the default centre (label above, number, unit below).
  final Widget? centre;
  final double size, stroke;
  final String? semanticsLabel;

  bool get over => value > target;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fraction = over ? 1.0 : (value / target).clamp(0.0, 1.0);
    final colour = over ? scheme.secondary : scheme.primary;
    final reduce = tvcReduceMotion(context);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraction),
          duration: reduce ? Duration.zero : k.slow,
          curve: k.emphasized,
          builder: (_, f, child) => CustomPaint(
            painter: _RingPainter(fraction: f, stroke: stroke, track: scheme.primaryContainer, colour: colour),
            child: child,
          ),
          // The centre fits the square inscribed in the inner circle, so at large text the
          // number never comes within 8 dp of the stroke.
          child: Center(
            child: SizedBox.square(
              dimension: (size - 2 * stroke) / math.sqrt2 - 2 * k.sm,
              child: centre ??
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (label != null)
                        Text(label!, style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      Text(_format(value), style: text.displayLarge),
                      if (unit != null) Text(unit!, style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ]),
                  ),
            ),
          ),
        ),
      ),
    );
  }

  static String _format(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.stroke, required this.track, required this.colour});

  final double fraction, stroke;
  final Color track, colour;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (fraction > 0) {
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * fraction, false, paint..color = colour);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.fraction != fraction || o.stroke != stroke || o.track != track || o.colour != colour;
}
