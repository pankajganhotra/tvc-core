import 'package:material_ui/material_ui.dart';

/// Shape language of a direction: a radius scale plus how a card's corners are cut.
/// Read with `context.tvcShape`; a plain theme (no direction) gets [TvcShape.uniform].
@immutable
class TvcShape extends ThemeExtension<TvcShape> {
  const TvcShape({
    this.xs = 4,
    this.s = 8,
    this.m = 14,
    this.l = 22,
    this.full = 999,
    this.cardTop = 22,
    this.cardBottom = 22,
    this.sheetTop = 28,
    this.mediaBottom = 22,
  });

  /// Ledger & Larder "folio": a page tab. Top corners 22, bottom 8; media bleeds in with a flat foot.
  static const folio = TvcShape(cardBottom: 8, mediaBottom: 0);

  /// Same radius on every corner (what apps without a direction get).
  static const uniform = TvcShape();

  final double xs, s, m, l, full;

  /// Card corner radii: both top corners [cardTop], both bottom corners [cardBottom].
  final double cardTop, cardBottom;

  /// Top radius of bottom sheets.
  final double sheetTop;

  /// Bottom radius of a photo that sits at the top of a card (0 = bleeds into the card body).
  final double mediaBottom;

  BorderRadius get cardRadius => BorderRadius.vertical(top: Radius.circular(cardTop), bottom: Radius.circular(cardBottom));
  BorderRadius get mediaRadius => BorderRadius.vertical(top: Radius.circular(cardTop), bottom: Radius.circular(mediaBottom));
  BorderRadius get sheetRadius => BorderRadius.vertical(top: Radius.circular(sheetTop));

  /// The card outline, with an optional border [side].
  ShapeBorder card({BorderSide side = BorderSide.none}) => RoundedRectangleBorder(borderRadius: cardRadius, side: side);

  @override
  TvcShape copyWith({double? xs, double? s, double? m, double? l, double? full, double? cardTop, double? cardBottom, double? sheetTop, double? mediaBottom}) => TvcShape(
        xs: xs ?? this.xs,
        s: s ?? this.s,
        m: m ?? this.m,
        l: l ?? this.l,
        full: full ?? this.full,
        cardTop: cardTop ?? this.cardTop,
        cardBottom: cardBottom ?? this.cardBottom,
        sheetTop: sheetTop ?? this.sheetTop,
        mediaBottom: mediaBottom ?? this.mediaBottom,
      );

  @override
  TvcShape lerp(TvcShape? other, double t) {
    if (other == null) return this;
    double d(double a, double b) => a + (b - a) * t;
    return TvcShape(
      xs: d(xs, other.xs),
      s: d(s, other.s),
      m: d(m, other.m),
      l: d(l, other.l),
      full: d(full, other.full),
      cardTop: d(cardTop, other.cardTop),
      cardBottom: d(cardBottom, other.cardBottom),
      sheetTop: d(sheetTop, other.sheetTop),
      mediaBottom: d(mediaBottom, other.mediaBottom),
    );
  }
}

extension TvcShapeContext on BuildContext {
  TvcShape get tvcShape => Theme.of(this).extension<TvcShape>() ?? TvcShape.uniform;
}

/// The signature motion of a direction (see its spec). Reduced motion skips it.
enum TvcSignature {
  none,

  /// Ledger & Larder: a hero amount counts up while its display face sharpens.
  inkSettle,
}

/// Duration and curve of a direction's signature motion.
@immutable
class TvcSignatureMotion {
  const TvcSignatureMotion(this.kind, this.duration, this.curve);

  /// "Ink settle": 480 ms, easeOutQuart.
  static const inkSettle = TvcSignatureMotion(TvcSignature.inkSettle, Duration(milliseconds: 480), Curves.easeOutQuart);
  static const none = TvcSignatureMotion(TvcSignature.none, Duration.zero, Curves.linear);

  final TvcSignature kind;
  final Duration duration;
  final Curve curve;

  /// [duration], or zero when the OS asks for reduced motion.
  Duration of(BuildContext context) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
