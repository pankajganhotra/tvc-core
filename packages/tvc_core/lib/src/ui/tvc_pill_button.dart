import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Full-pill button, 52 high. Filled (primary) by default, [tonal] uses primaryContainer.
/// Scales to 0.98 while pressed. One primary button per screen.
class TvcPillButton extends StatefulWidget {
  const TvcPillButton({super.key, required this.label, required this.onPressed, this.tonal = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool tonal;
  final IconData? icon;

  @override
  State<TvcPillButton> createState() => _TvcPillButtonState();
}

class _TvcPillButtonState extends State<TvcPillButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && widget.onPressed != null) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final k = context.tvcOrDefault;
    final style = widget.tonal
        ? FilledButton.styleFrom(backgroundColor: scheme.primaryContainer, foregroundColor: scheme.onPrimaryContainer)
        : null;
    final button = widget.icon == null
        ? FilledButton(onPressed: widget.onPressed, style: style, child: Text(widget.label))
        : FilledButton.icon(
            onPressed: widget.onPressed, style: style, icon: Icon(widget.icon), label: Text(widget.label));
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !tvcReduceMotion(context) ? 0.98 : 1,
        duration: k.fast,
        child: button,
      ),
    );
  }
}
