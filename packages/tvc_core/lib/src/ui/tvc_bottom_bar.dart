import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

class TvcDestination {
  const TvcDestination({required this.icon, required this.label, this.selectedIcon});

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
}

/// The raised button in the middle of a [TvcBottomBar] (e.g. camera). [tooltip] is required.
class TvcCentreAction {
  const TvcCentreAction({required this.icon, required this.tooltip, required this.onPressed, this.semanticsLabel});

  final IconData icon;
  final String tooltip;
  final String? semanticsLabel;
  final VoidCallback onPressed;
}

/// Bottom navigation. Without [centre] it is a plain NavigationBar. With [centre] the
/// destinations split around a 64px button raised 12px above the bar. Labels are always shown
/// (their text scale is capped at 130% so they stay on one line).
class TvcBottomBar extends StatelessWidget {
  const TvcBottomBar({
    super.key,
    required this.destinations,
    required this.selected,
    required this.onSelected,
    this.centre,
  }) : assert(destinations.length >= 2);

  final List<TvcDestination> destinations;
  final int selected;
  final ValueChanged<int> onSelected;
  final TvcCentreAction? centre;

  @override
  Widget build(BuildContext context) {
    if (centre == null) {
      return NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: onSelected,
        destinations: [
          for (final d in destinations)
            NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon ?? d.icon), label: d.label),
        ],
      );
    }
    final k = context.tvc;
    final scheme = Theme.of(context).colorScheme;
    final c = centre!;
    final left = (destinations.length + 1) ~/ 2;
    Widget item(int i) => Expanded(
          child: _Item(destination: destinations[i], selected: i == selected, onTap: () => onSelected(i)),
        );
    return Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Material(
        color: scheme.surfaceContainerLow,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 80,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Row(children: [
                for (var i = 0; i < left; i++) item(i),
                const SizedBox(width: 80),
                for (var i = left; i < destinations.length; i++) item(i),
              ]),
            ),
          ),
        ),
      ),
      Positioned(
        top: -12,
        child: Semantics(
          button: true,
          label: c.semanticsLabel ?? c.tooltip,
          excludeSemantics: true,
          child: Tooltip(
            message: c.tooltip,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primary, boxShadow: k.sheetShadow),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: c.onPressed,
                  child: SizedBox(width: 64, height: 64, child: Icon(c.icon, size: 28, color: scheme.onPrimary)),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.destination, required this.selected, required this.onTap});

  final TvcDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final k = context.tvc;
    final colour = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: tvcReduceMotion(context) ? Duration.zero : k.fast,
            width: 56,
            height: 28,
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(k.radiusPill),
            ),
            child: Icon(
              selected ? (destination.selectedIcon ?? destination.icon) : destination.icon,
              color: selected ? scheme.onPrimaryContainer : colour,
              size: 24,
            ),
          ),
          SizedBox(height: k.xs),
          // Labels (already capped at 1.3x by the bar) scale down to their slot with a gap, so
          // neighbours never run together ("FriendsActiv…"). Screen readers get the full label.
          Padding(
            padding: EdgeInsets.symmetric(horizontal: k.xs),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                destination.label,
                maxLines: 1,
                softWrap: false,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colour),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
