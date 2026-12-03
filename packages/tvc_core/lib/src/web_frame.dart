import 'package:material_ui/material_ui.dart';

import 'theme/tokens.dart';

/// Centers the phone layout in a column on wide screens (web). Use in `MaterialApp.builder` when `kIsWeb`.
class WebFrame extends StatelessWidget {
  const WebFrame({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.breakpoint = 600,
    this.backdrop,
  });

  final Widget child;
  final double maxWidth;
  final double breakpoint;

  /// Overrides the theme's `TvcTokens.webBackdrop`.
  final Color? backdrop;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width <= breakpoint) return child;
    return ColoredBox(
      color: backdrop ?? context.tvcOrDefault.webBackdrop,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.symmetric(
                vertical: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
