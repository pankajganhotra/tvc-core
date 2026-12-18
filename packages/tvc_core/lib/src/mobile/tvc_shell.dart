import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../ui/tvc_bottom_bar.dart';
import 'mobile.dart';

/// The app shell of the mobile standard: tabs at the bottom (3-5), each tab keeps its scroll
/// position and state, switching fades through (M3) with a selection haptic. Optional:
/// [centre] raised action in the bar (PlateWise camera, Settle Up "+"), [floating] action above
/// the bar on the end edge, and [miniBar] (a "now playing"/"run in progress"/cart summary strip
/// pinned above the bar, Spotify-style).
///
/// Use with or without go_router: pass [index] + [onIndex] from the router's
/// `StatefulNavigationShell`, or let the shell keep the index itself.
class TvcAppShell extends StatefulWidget {
  const TvcAppShell({
    super.key,
    required this.destinations,
    required this.tabs,
    this.index,
    this.onIndex,
    this.centre,
    this.floating,
    this.miniBar,
  }) : assert(destinations.length == tabs.length, 'one tab per destination'),
       assert(destinations.length >= 2 && destinations.length <= 5, '2-5 tabs');

  final List<TvcDestination> destinations;
  final List<Widget> tabs;
  final int? index;
  final ValueChanged<int>? onIndex;
  final TvcCentreAction? centre;
  final Widget? floating, miniBar;

  @override
  State<TvcAppShell> createState() => _TvcAppShellState();
}

class _TvcAppShellState extends State<TvcAppShell> {
  int _own = 0;
  late final List<bool> _built = List.filled(widget.tabs.length, false);

  int get _index => widget.index ?? _own;

  void _select(int i) {
    if (i == _index) return;
    TvcHaptics.play(TvcHaptic.selection);
    if (widget.index == null) setState(() => _own = i);
    widget.onIndex?.call(i);
  }

  @override
  Widget build(BuildContext context) {
    final i = _index;
    _built[i] = true;
    final reduce = tvcReduceMotion(context);
    // Tabs are built lazily on first visit, then kept alive (IndexedStack-like) so scroll
    // position and form state survive switching.
    final body = Stack(fit: StackFit.expand, children: [
      for (var t = 0; t < widget.tabs.length; t++)
        if (_built[t])
          Offstage(
            offstage: t != i,
            child: TickerMode(
              enabled: t == i,
              child: _TabHost(key: ValueKey(t), active: t == i, animate: !reduce, child: widget.tabs[t]),
            ),
          ),
    ]);
    return Scaffold(
      body: body,
      floatingActionButton: widget.floating,
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ?widget.miniBar,
        TvcBottomBar(destinations: widget.destinations, selected: i, onSelected: _select, centre: widget.centre),
      ]),
    );
  }
}

/// Keeps one tab alive and plays the M3 fade-through each time it becomes the active tab.
class _TabHost extends StatefulWidget {
  const _TabHost({super.key, required this.active, required this.animate, required this.child});

  final bool active, animate;
  final Widget child;

  @override
  State<_TabHost> createState() => _TabHostState();
}

class _TabHostState extends State<_TabHost> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: TvcMotion.standard);

  @override
  void initState() {
    super.initState();
    widget.animate ? _c.forward() : _c.value = 1;
  }

  @override
  void didUpdateWidget(_TabHost old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) widget.animate ? _c.forward(from: 0) : _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeThroughTransition(
        animation: _c,
        secondaryAnimation: kAlwaysDismissedAnimation,
        fillColor: Colors.transparent,
        child: widget.child,
      );
}

/// Card → detail with the M3 container transform. [closed] is the card in the list, [open]
/// builds the detail page. Haptic on open.
class TvcOpen extends StatelessWidget {
  const TvcOpen({super.key, required this.closed, required this.open, this.radius});

  final Widget Function(BuildContext context, VoidCallback open) closed;
  final WidgetBuilder open;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    return OpenContainer(
      transitionDuration: TvcMotion.of(context, TvcMotion.enter),
      closedElevation: 0,
      openElevation: 0,
      closedColor: s.surfaceContainerLow,
      openColor: s.surface,
      middleColor: s.surface,
      closedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius ?? k.radiusLg)),
      openBuilder: (context, _) => open(context),
      closedBuilder: (context, action) => closed(context, () {
        TvcHaptics.play(TvcHaptic.light);
        action();
      }),
    );
  }
}

/// Sticky bottom bar for the main action of a screen (Zepto cart bar, "Save expense", "Start
/// run"): optional [summary] on the leading side, the button on the trailing side (or full
/// width without a summary). Sits above the keyboard and the system inset.
class TvcBottomActionBar extends StatelessWidget {
  const TvcBottomActionBar({super.key, required this.action, this.summary, this.secondary});

  final Widget action;
  final Widget? summary;

  /// A smaller action above the main one (e.g. "Split unequally").
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    return Material(
      color: s.surfaceContainerLow,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: s.outlineVariant))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(k.gutter, k.md, k.gutter, k.md),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (secondary != null) ...[Center(child: secondary), SizedBox(height: k.sm)],
              summary == null
                  ? action
                  : Row(children: [
                      Expanded(child: summary!),
                      SizedBox(width: k.lg),
                      action,
                    ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A screen whose content fills the height with the main action pinned low (use [Spacer]s in
/// [child]'s Column), and that scrolls instead of overflowing when text is large or the phone is
/// short. Game menus, onboarding-like screens, confirmations.
class TvcFillScroll extends StatelessWidget {
  const TvcFillScroll({super.key, required this.child, this.padding = EdgeInsets.zero});

  /// Usually a Column. Must not contain lazy scrollables (ListView/GridView): they have no
  /// intrinsic height.
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight - padding.vertical),
            child: IntrinsicHeight(child: child),
          ),
        ),
      );
}
