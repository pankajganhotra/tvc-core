import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme/tokens.dart';
import 'ui/tvc_pill_button.dart';

const _seenKey = 'tvc_onboarding_seen_v1';

/// One onboarding page: an icon (or any [illustration]), a title and one line of text.
class TvcOnboardingPage {
  const TvcOnboardingPage({required this.icon, required this.title, required this.body, this.illustration});

  final IconData icon;
  final String title;
  final String body;

  /// Replaces the big icon when you have real artwork.
  final Widget? illustration;
}

/// Shows [child] straight away once onboarding has been seen; shows [TvcOnboarding] first on
/// the first launch. Put it above sign-in: `home: TvcOnboardingGate(pages: ..., child: AuthGate())`.
class TvcOnboardingGate extends StatefulWidget {
  const TvcOnboardingGate({super.key, required this.pages, required this.child});

  final List<TvcOnboardingPage> pages;
  final Widget child;

  @override
  State<TvcOnboardingGate> createState() => _TvcOnboardingGateState();
}

class _TvcOnboardingGateState extends State<TvcOnboardingGate> {
  bool? _seen;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _seen = p.getBool(_seenKey) ?? false);
    });
  }

  Future<void> _finish() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_seenKey, true);
    if (mounted) setState(() => _seen = true);
  }

  @override
  Widget build(BuildContext context) {
    final seen = _seen;
    // Blank until the flag is read (a few ms); the native splash covers it.
    if (seen == null) return const Scaffold(body: SizedBox.expand());
    if (seen) return widget.child;
    return TvcOnboarding(pages: widget.pages, onDone: _finish);
  }
}

/// Swipeable intro: page indicator, Skip, Next and Get started on the last page.
class TvcOnboarding extends StatefulWidget {
  const TvcOnboarding({super.key, required this.pages, required this.onDone})
      : assert(pages.length > 0);

  final List<TvcOnboardingPage> pages;

  /// Called by Skip and by Get started.
  final VoidCallback onDone;

  @override
  State<TvcOnboarding> createState() => _TvcOnboardingState();
}

class _TvcOnboardingState extends State<TvcOnboarding> {
  final _controller = PageController();
  int _index = 0;

  bool get _last => _index == widget.pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_last) return widget.onDone();
    if (tvcReduceMotion(context)) {
      _controller.jumpToPage(_index + 1);
    } else {
      _controller.nextPage(duration: context.tvcOrDefault.base, curve: context.tvcOrDefault.enter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final k = context.tvcOrDefault;
    final reduce = tvcReduceMotion(context);
    final n = widget.pages.length;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            // Keeps the layout steady: Skip is hidden, not removed, on the last page.
            child: Visibility(
              visible: !_last,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard, // web default (compact) shaves 8 px off the minimum
                ),
                onPressed: widget.onDone,
                child: const Text('Skip'),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: n,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => _PageBody(page: widget.pages[i], active: i == _index),
            ),
          ),
          Semantics(
            label: 'Page ${_index + 1} of $n',
            excludeSemantics: true,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < n; i++)
                AnimatedContainer(
                  duration: reduce ? Duration.zero : k.fast,
                  margin: EdgeInsets.symmetric(horizontal: k.xs),
                  height: k.sm,
                  width: i == _index ? k.xl : k.sm,
                  decoration: BoxDecoration(
                    color: i == _index ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(k.xs),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(k.xl, k.gutter, k.xl, k.xl),
            child: SizedBox(
              width: double.infinity,
              child: TvcPillButton(onPressed: _next, label: _last ? 'Get started' : 'Next'),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({required this.page, required this.active});

  final TvcOnboardingPage page;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final k = context.tvcOrDefault;
    // Scrolls instead of overflowing when the system font size is large.
    return LayoutBuilder(
      builder: (_, box) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: k.xxl),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            ExcludeSemantics(
              child: page.illustration ??
                  Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, shape: BoxShape.circle),
                    child: Icon(page.icon, size: 80, color: theme.colorScheme.onPrimaryContainer),
                  ),
            ),
            SizedBox(height: k.xxl),
            Semantics(
              header: true,
              child: Text(page.title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
            ),
            SizedBox(height: k.md),
            Text(page.body, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          ]),
        ),
      ),
    );
  }
}
