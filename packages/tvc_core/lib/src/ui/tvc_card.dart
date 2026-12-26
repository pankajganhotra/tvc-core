import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Rounded card: 1px outlineVariant border and the soft card shadow (none in dark mode).
/// [hero] uses the larger radius and padding for the one big card on a screen.
class TvcCard extends StatelessWidget {
  const TvcCard({super.key, required this.child, this.padding, this.onTap, this.hero = false});

  final Widget child;

  /// Defaults to 16 (20 for [hero]).
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final scheme = Theme.of(context).colorScheme;
    final radius = hero ? k.borderXl : k.borderLg;
    final inner = Padding(padding: padding ?? EdgeInsets.all(hero ? k.gutter : k.lg), child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: k.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        // Always a Material, so list tiles and switches inside a card can show their press effect.
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null ? inner : InkWell(onTap: onTap, child: inner),
        ),
      ),
    );
  }
}
