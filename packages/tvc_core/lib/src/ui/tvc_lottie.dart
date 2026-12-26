import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// One of our own animations (tools/lottie/make.py), painted in the colours of the app theme, so the
/// same file works in light and dark. Plays once and rests on its last frame. With "remove animations"
/// on, it shows that last frame straight away.
class TvcLottie extends StatelessWidget {
  const TvcLottie(this.asset, {super.key, this.package, this.progress});

  final String asset;
  final String? package;

  /// Holds the animation at this point, 0 to 1. For pictures and tests.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final at = progress ?? (tvcReduceMotion(context) ? 1.0 : null);
    return Lottie.asset(
      asset,
      package: package,
      repeat: false,
      controller: at == null ? null : AlwaysStoppedAnimation(at),
      fit: BoxFit.contain,
      delegates: LottieDelegates(values: [
        for (final (name, colour) in [
          ('brand', s.primary),
          ('tint', s.surfaceContainerHigh),
          ('ink', s.onSurface),
          ('line', s.outline),
          ('accent', s.secondary),
          ('paper', s.surfaceContainerLow),
        ]) ...[
          ValueDelegate.color(['**', name, '**'], value: colour),
          ValueDelegate.strokeColor(['**', name, '**'], value: colour),
        ],
      ]),
    );
  }
}
