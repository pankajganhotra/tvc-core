import 'package:material_ui/material_ui.dart';

import '../directions/ledger_larder.dart';
import '../theme/shape.dart';

/// "Ink settle": a hero amount (balance, calories left) counts up from [from] (or its previous value)
/// in 480 ms with easeOutQuart while the Fraunces optical size goes 72 to 144, so the figure seems
/// to sharpen like drying ink. With reduced motion the final number shows at once.
class TvcInkAmount extends StatelessWidget {
  const TvcInkAmount({super.key, required this.value, required this.format, this.from = 0, this.style, this.semanticsLabel});

  final double value;

  /// Turns the running value into text, e.g. `(v) => TvcMoney.inr(v)`.
  final String Function(double value) format;

  /// Where the first count-up starts. Later changes of [value] start from what is on screen.
  final double from;
  final TextStyle? style;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.displayLarge!;
    const motion = TvcSignatureMotion.inkSettle;
    Widget text(String t, double opsz) => Text(t, maxLines: 1, softWrap: false, style: LedgerLarder.fraunces(base, opsz: opsz));
    final label = semanticsLabel ?? format(value);
    if (MediaQuery.disableAnimationsOf(context)) {
      return Semantics(label: label, excludeSemantics: true, child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: text(format(value), 144)));
    }
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: from, end: value),
        duration: motion.duration,
        curve: motion.curve,
        builder: (context, v, _) {
          final span = (value - from).abs();
          final t = span == 0 ? 1.0 : ((v - from).abs() / span).clamp(0.0, 1.0);
          return FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: text(format(v), 72 + 72 * t));
        },
      ),
    );
  }
}
