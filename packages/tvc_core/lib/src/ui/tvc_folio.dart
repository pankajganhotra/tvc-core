import 'package:material_ui/material_ui.dart';

import '../theme/shape.dart';
import '../theme/tokens.dart';

/// Page-tab card of the "folio" shape: [TvcShape.cardRadius] corners, `surfaceContainerLow`, a 1 px
/// `outlineVariant` border and no shadow (paper on paper). Give it a [media] photo and the photo
/// bleeds into the card: it fills the top, fades into the card colour, and the body overlaps its
/// lower [bleed] dp.
class TvcFolioCard extends StatelessWidget {
  const TvcFolioCard({super.key, required this.child, this.media, this.mediaHeight = 220, this.bleed = 64, this.padding, this.onTap, this.semanticLabel});

  final Widget child;

  /// Photo at the top (an `Image`); sized to the card width and [mediaHeight].
  final Widget? media;
  final double mediaHeight, bleed;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final shape = context.tvcShape;
    final pad = padding ?? EdgeInsets.all(k.lg);
    final body = media == null
        ? Padding(padding: pad, child: child)
        : Padding(padding: EdgeInsets.only(top: mediaHeight - bleed), child: Padding(padding: pad, child: child));
    final content = media == null
        ? body
        : Stack(children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: mediaHeight,
              child: ExcludeSemantics(
                child: Stack(fit: StackFit.expand, children: [
                  media!,
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, .3, .72],
                        colors: [s.surfaceContainerLow.withValues(alpha: 0), s.surfaceContainerLow.withValues(alpha: 0), s.surfaceContainerLow],
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            body,
          ]);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Material(
        color: s.surfaceContainerLow,
        shape: shape.card(side: BorderSide(color: s.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Receipt-style dashed rule (1 px, `outlineVariant`, dash 4 / gap 4). Use at most once per card,
/// between its header and its rows.
class TvcReceiptDivider extends StatelessWidget {
  const TvcReceiptDivider({super.key, this.margin = const EdgeInsets.symmetric(vertical: 12)});
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: ExcludeSemantics(
          child: SizedBox(height: 1, width: double.infinity, child: CustomPaint(painter: _Dashes(Theme.of(context).colorScheme.outlineVariant))),
        ),
      );
}

class _Dashes extends CustomPainter {
  _Dashes(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, .5), Offset((x + 4).clamp(0, size.width), .5), p);
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
