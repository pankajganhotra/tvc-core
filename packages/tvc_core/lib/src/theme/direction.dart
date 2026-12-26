import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// One complete look: palettes (light and dark), typefaces, shape and motion. An app picks a
/// direction instead of hand-tuning tokens, so apps stop looking alike (TVC-268).
@immutable
class TvcDirection {
  const TvcDirection({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
    this.displayFamily,
    this.displayPackage = 'tvc_core',
    this.bodyFamily,
    this.bodyPackage = 'tvc_core',
    this.radii = const TvcRadii(),
    this.enter = Curves.easeOutCubic,
    this.motionScale = 1,
    this.shape = TvcShape.uniform,
    this.signature = TvcSignatureMotion.none,
    this.adjustText,
    this.adjustTokens,
  });

  final String id, name;
  final TvcPalette light, dark;
  final String? displayFamily, displayPackage, bodyFamily, bodyPackage;
  final TvcRadii radii;

  /// The direction's signature entrance curve and a speed factor (1 = standard durations).
  final Curve enter;
  final double motionScale;

  /// How cards and media are cut (asymmetric corners etc.) and the signature motion.
  final TvcShape shape;
  final TvcSignatureMotion signature;

  /// Hooks for what the radii and the standard text scale cannot say (display sizes and
  /// variations, flat elevation).
  final TextTheme Function(TextTheme base)? adjustText;
  final TvcTokens Function(TvcTokens base, Brightness b)? adjustTokens;

  TvcPalette palette(Brightness b) => b == Brightness.dark ? dark : light;

  /// Tokens for [b]: the palette's colours and shadows with this direction's shape and motion.
  TvcTokens tokens(Brightness b) {
    final base = TvcTokens.fromPalette(palette(b));
    Duration d(Duration x) => Duration(microseconds: (x.inMicroseconds * motionScale).round());
    final t = base.copyWith(
      radiusSm: radii.sm,
      radiusMd: radii.md,
      radiusLg: radii.lg,
      radiusXl: radii.xl,
      enter: enter,
      fast: d(base.fast),
      base: d(base.base),
      slow: d(base.slow),
      entrance: d(base.entrance),
    );
    return adjustTokens?.call(t, b) ?? t;
  }

  ThemeData theme(Brightness b) => tvcTheme(
        palette(b),
        tokens: tokens(b),
        displayFamily: displayFamily,
        displayPackage: displayPackage,
        bodyFamily: bodyFamily,
        bodyPackage: bodyPackage,
        shape: shape,
        adjustText: adjustText,
      );
}

/// Corner radii of a direction. Cards use [lg], sheets [xl]; set them unequal for soft, un-boxy shapes.
@immutable
class TvcRadii {
  const TvcRadii({this.sm = 10, this.md = 16, this.lg = 24, this.xl = 32});
  final double sm, md, lg, xl;
}
