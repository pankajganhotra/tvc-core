import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'mobile.dart';

/// Scales its child to [TvcMotion.pressScale] while a finger is down and plays [haptic] on tap.
/// Wrap tappable cards and tiles in it; [TvcButton] already uses it.
class TvcPressable extends StatefulWidget {
  const TvcPressable({super.key, required this.child, this.onTap, this.haptic, this.scale = TvcMotion.pressScale});

  final Widget child;
  final VoidCallback? onTap;
  final TvcHaptic? haptic;
  final double scale;

  @override
  State<TvcPressable> createState() => _TvcPressableState();
}

class _TvcPressableState extends State<TvcPressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && widget.onTap != null) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !tvcReduceMotion(context) ? widget.scale : 1,
        duration: TvcMotion.press,
        curve: TvcMotion.standardCurve,
        child: widget.child,
      ),
    );
  }
}

enum TvcButtonKind {
  /// The one main action of a screen (filled accent).
  primary,

  /// A second, softer action (accent container).
  tonal,

  /// Neutral action next to a primary one.
  outline,

  /// Text-only, for low-emphasis actions ("Skip", "Not now").
  ghost,

  /// Deletes or leaves something. Filled error colour, heavy haptic.
  destructive,
}

/// The mobile standard button: 56 high (48 when [compact]), full pill, press-scale, a haptic per
/// [kind], and a [loading] state that keeps the width and shows a spinner instead of the label.
/// [expand] stretches it to the row width, as primary actions at the bottom of a screen should.
class TvcButton extends StatelessWidget {
  const TvcButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = TvcButtonKind.primary,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final TvcButtonKind kind;
  final IconData? icon;
  final bool loading, expand, compact;

  TvcHaptic get _haptic => switch (kind) {
        TvcButtonKind.primary || TvcButtonKind.tonal => TvcHaptic.light,
        TvcButtonKind.destructive => TvcHaptic.heavy,
        _ => TvcHaptic.selection,
      };

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final enabled = onPressed != null && !loading;
    final (Color bg, Color fg, BorderSide? side) = switch (kind) {
      TvcButtonKind.primary => (s.primary, s.onPrimary, null),
      TvcButtonKind.tonal => (s.primaryContainer, s.onPrimaryContainer, null),
      TvcButtonKind.outline => (Colors.transparent, s.onSurface, BorderSide(color: s.outline)),
      TvcButtonKind.ghost => (Colors.transparent, s.primary, null),
      TvcButtonKind.destructive => (s.error, s.onError, null),
    };
    final height = compact ? TvcMobile.buttonHeightCompact : TvcMobile.buttonHeight;
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(expand ? double.infinity : 64, height)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: compact ? 20 : 28)),
      textStyle: WidgetStatePropertyAll(compact ? text.labelLarge : text.titleMedium),
      backgroundColor: WidgetStateProperty.resolveWith((st) =>
          st.contains(WidgetState.disabled) && !loading && bg != Colors.transparent ? s.onSurface.withValues(alpha: 0.12) : bg),
      foregroundColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.disabled) && !loading ? s.onSurface.withValues(alpha: 0.38) : fg),
      side: side == null ? null : WidgetStatePropertyAll(side),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: 0.08)),
      elevation: const WidgetStatePropertyAll(0),
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    final content = loading
        ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: fg))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis)),
          ]);
    return Semantics(
      button: true,
      enabled: enabled,
      label: loading ? '$label, loading' : null,
      excludeSemantics: loading,
      child: TvcPressable(
        onTap: enabled ? onPressed : null,
        child: TextButton(
          onPressed: enabled
              ? () {
                  TvcHaptics.play(_haptic);
                  onPressed!();
                }
              : null,
          style: style,
          child: content,
        ),
      ),
    );
  }
}
