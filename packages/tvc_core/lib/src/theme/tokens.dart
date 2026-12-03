import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// Spacing, radii, shadows, motion and semantic colours. Read with `context.tvc`.
///
/// App-specific colours (e.g. PlateWise macro colours) do not belong here: put them in an
/// app-owned `ThemeExtension`.
@immutable
class TvcTokens extends ThemeExtension<TvcTokens> {
  const TvcTokens({
    this.xs = 4,
    this.sm = 8,
    this.md = 12,
    this.lg = 16,
    this.xl = 24,
    this.xxl = 32,
    this.xxxl = 48,
    this.gutter = 20,
    this.radiusSm = 10,
    this.radiusMd = 16,
    this.radiusLg = 24,
    this.radiusXl = 32,
    this.radiusPill = 999,
    this.cardShadow = const [BoxShadow(color: Color(0x0F171A18), offset: Offset(0, 2), blurRadius: 12)],
    this.sheetShadow = const [BoxShadow(color: Color(0x24000000), offset: Offset(0, 8), blurRadius: 24)],
    this.instant = const Duration(milliseconds: 50),
    this.fast = const Duration(milliseconds: 150),
    this.base = const Duration(milliseconds: 250),
    this.slow = const Duration(milliseconds: 350),
    this.entrance = const Duration(milliseconds: 600),
    this.entranceLong = const Duration(milliseconds: 800),
    this.enter = Curves.easeOutCubic,
    this.exit = Curves.easeInCubic,
    this.emphasized = Curves.easeInOutCubicEmphasized,
    this.spring = const Cubic(0.34, 1.56, 0.64, 1),
    this.positive = const Color(0xFF1F6B4A),
    this.info = const Color(0xFF2563A8),
    this.webBackdrop = const Color(0xFF0B0D12),
  });

  /// Light-mode defaults.
  static const standard = TvcTokens();

  /// Tokens matching [palette]: its semantic colours, and no shadows in dark mode.
  factory TvcTokens.fromPalette(TvcPalette palette) => TvcTokens(
        cardShadow: palette.brightness == Brightness.dark ? const [] : standard.cardShadow,
        sheetShadow: palette.brightness == Brightness.dark ? const [] : standard.sheetShadow,
        positive: palette.positive,
        info: palette.info,
        webBackdrop: palette.webBackdrop,
      );

  /// Spacing on a 4pt grid; [gutter] is the screen edge padding.
  final double xs, sm, md, lg, xl, xxl, xxxl, gutter;
  final double radiusSm, radiusMd, radiusLg, radiusXl, radiusPill;

  /// Empty in dark mode (surface tone steps do the work).
  final List<BoxShadow> cardShadow, sheetShadow;

  final Duration instant, fast, base, slow, entrance, entranceLong;
  final Curve enter, exit, emphasized, spring;
  final Color positive, info;

  /// Behind the `WebFrame` column on wide screens.
  final Color webBackdrop;

  BorderRadius get borderSm => BorderRadius.circular(radiusSm);
  BorderRadius get borderMd => BorderRadius.circular(radiusMd);
  BorderRadius get borderLg => BorderRadius.circular(radiusLg);
  BorderRadius get borderXl => BorderRadius.circular(radiusXl);

  @override
  TvcTokens copyWith({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? xxl,
    double? xxxl,
    double? gutter,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    double? radiusXl,
    double? radiusPill,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? sheetShadow,
    Duration? instant,
    Duration? fast,
    Duration? base,
    Duration? slow,
    Duration? entrance,
    Duration? entranceLong,
    Curve? enter,
    Curve? exit,
    Curve? emphasized,
    Curve? spring,
    Color? positive,
    Color? info,
    Color? webBackdrop,
  }) =>
      TvcTokens(
        xs: xs ?? this.xs,
        sm: sm ?? this.sm,
        md: md ?? this.md,
        lg: lg ?? this.lg,
        xl: xl ?? this.xl,
        xxl: xxl ?? this.xxl,
        xxxl: xxxl ?? this.xxxl,
        gutter: gutter ?? this.gutter,
        radiusSm: radiusSm ?? this.radiusSm,
        radiusMd: radiusMd ?? this.radiusMd,
        radiusLg: radiusLg ?? this.radiusLg,
        radiusXl: radiusXl ?? this.radiusXl,
        radiusPill: radiusPill ?? this.radiusPill,
        cardShadow: cardShadow ?? this.cardShadow,
        sheetShadow: sheetShadow ?? this.sheetShadow,
        instant: instant ?? this.instant,
        fast: fast ?? this.fast,
        base: base ?? this.base,
        slow: slow ?? this.slow,
        entrance: entrance ?? this.entrance,
        entranceLong: entranceLong ?? this.entranceLong,
        enter: enter ?? this.enter,
        exit: exit ?? this.exit,
        emphasized: emphasized ?? this.emphasized,
        spring: spring ?? this.spring,
        positive: positive ?? this.positive,
        info: info ?? this.info,
        webBackdrop: webBackdrop ?? this.webBackdrop,
      );

  @override
  TvcTokens lerp(ThemeExtension<TvcTokens>? other, double t) {
    if (other is! TvcTokens) return this;
    double d(double a, double b) => a + (b - a) * t;
    Duration dur(Duration a, Duration b) => Duration(microseconds: d(a.inMicroseconds.toDouble(), b.inMicroseconds.toDouble()).round());
    return TvcTokens(
      xs: d(xs, other.xs),
      sm: d(sm, other.sm),
      md: d(md, other.md),
      lg: d(lg, other.lg),
      xl: d(xl, other.xl),
      xxl: d(xxl, other.xxl),
      xxxl: d(xxxl, other.xxxl),
      gutter: d(gutter, other.gutter),
      radiusSm: d(radiusSm, other.radiusSm),
      radiusMd: d(radiusMd, other.radiusMd),
      radiusLg: d(radiusLg, other.radiusLg),
      radiusXl: d(radiusXl, other.radiusXl),
      radiusPill: d(radiusPill, other.radiusPill),
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t) ?? const [],
      sheetShadow: BoxShadow.lerpList(sheetShadow, other.sheetShadow, t) ?? const [],
      instant: dur(instant, other.instant),
      fast: dur(fast, other.fast),
      base: dur(base, other.base),
      slow: dur(slow, other.slow),
      entrance: dur(entrance, other.entrance),
      entranceLong: dur(entranceLong, other.entranceLong),
      enter: t < 0.5 ? enter : other.enter,
      exit: t < 0.5 ? exit : other.exit,
      emphasized: t < 0.5 ? emphasized : other.emphasized,
      spring: t < 0.5 ? spring : other.spring,
      positive: Color.lerp(positive, other.positive, t)!,
      info: Color.lerp(info, other.info, t)!,
      webBackdrop: Color.lerp(webBackdrop, other.webBackdrop, t)!,
    );
  }
}

/// `context.tvc`: the design tokens of the nearest [Theme].
extension TvcContext on BuildContext {
  TvcTokens get tvc {
    final t = Theme.of(this).extension<TvcTokens>();
    assert(t != null, 'No TvcTokens in the theme. Build the app theme with tvcTheme(TvcPalette...).');
    return t ?? TvcTokens.standard;
  }

  /// Like [tvc] but falls back to [TvcTokens.standard] instead of asserting. For widgets that
  /// must also work under an older app theme (onboarding under `lifafaTheme()`).
  TvcTokens get tvcOrDefault => Theme.of(this).extension<TvcTokens>() ?? TvcTokens.standard;
}

/// True when the user asked the OS to reduce animation. Skip or shorten motion when it is.
bool tvcReduceMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);
