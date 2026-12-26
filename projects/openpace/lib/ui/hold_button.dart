import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The part already held, a step away from the words so they stay readable on it.
Color holdFill(Color bg, Color fg) => Color.lerp(
  bg,
  fg.computeLuminance() > bg.computeLuminance() ? Colors.black : Colors.white,
  0.45,
)!;

/// A button you press and hold until the fill reaches the end, so a pocket or a sweaty thumb
/// cannot trigger it. Lifting early resets it. Screen readers can double-tap it instead.
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.label,
    required this.onDone,
    this.hold = const Duration(milliseconds: 1200),
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onDone;
  final Duration hold;
  final IconData? icon;
  final bool destructive;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.hold)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            HapticFeedback.heavyImpact();
            widget.onDone();
            _c.value = 0;
          }
        });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final bg = widget.destructive ? s.error : s.primary;
    final fg = widget.destructive ? s.onError : s.onPrimary;
    return Semantics(
      button: true,
      label: '${widget.label}. Press and hold.',
      onTap: widget.onDone,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) {
          HapticFeedback.selectionClick();
          _c.forward(from: 0);
        },
        onPointerUp: (_) => mounted ? _c.reverse() : null,
        onPointerCancel: (_) => mounted ? _c.reverse() : null,
        child: SizedBox(
          height: 64,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: bg),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _c.value,
                    child: ColoredBox(color: holdFill(bg, fg)),
                  ),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, color: fg),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.label,
                          style: text.titleMedium?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
