import 'dart:math';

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

  /// Replaces the big icon when you have real artwork, for example a [TvcLottie].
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

  Widget _skip() => Align(
        alignment: AlignmentDirectional.centerEnd,
        // Keeps the layout steady: Skip is hidden, not removed, on the last page.
        child: Visibility(
          visible: !_last,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: TextButton(
            style: TextButton.styleFrom(
              // onSurface, not the brand colour: Skip must reach 4.5:1 on any app theme.
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.standard, // web default (compact) shaves 8 px off the minimum
            ),
            onPressed: widget.onDone,
            child: const Text('Skip'),
          ),
        ),
      );

  Widget _dots(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final k = context.tvcOrDefault;
    final reduce = tvcReduceMotion(context);
    final n = widget.pages.length;
    // Visual only (not a tap target): spoken as "Page n of N".
    return Semantics(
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
    );
  }

  Widget _button() => SizedBox(
        width: double.infinity,
        child: TvcPillButton(onPressed: _next, label: _last ? 'Get started' : 'Next'),
      );

  Widget _pages(bool compact, bool narrow, {required bool illustration}) => PageView.builder(
        controller: _controller,
        itemCount: widget.pages.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) => _PageBody(
          page: widget.pages[i],
          compact: compact,
          narrow: narrow,
          illustration: illustration,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final compact = h < 480 || scale >= 1.5;
          final narrow = w < 240;
          final landscape = w > h && h < 480;
          final footerPad = compact ? const EdgeInsets.fromLTRB(24, 8, 24, 12) : const EdgeInsets.fromLTRB(24, 20, 24, 24);
          final gap = compact ? 8.0 : 20.0;

          if (landscape) {
            // Two columns: artwork on the left, text and controls on the right.
            final page = widget.pages[_index];
            return Row(children: [
              Expanded(
                flex: 35,
                child: Center(child: ExcludeSemantics(child: _illustration(context, page, 72))),
              ),
              Expanded(
                flex: 65,
                child: Column(children: [
                  _skip(),
                  Expanded(child: _pages(true, narrow, illustration: false)),
                  _dots(context),
                  Padding(padding: footerPad.copyWith(top: gap, left: 0), child: _button()),
                ]),
              ),
            ]);
          }

          final footer = Column(mainAxisSize: MainAxisSize.min, children: [
            _dots(context),
            Padding(padding: footerPad.copyWith(top: gap), child: _button()),
          ]);
          // Estimated room left for the body once Skip and the footer have their own height.
          final room = h - 48 - (compact ? 96 : 136);
          // Short screen, or large text on a small one: drop the artwork so the body can show in full.
          final art = !(h < 480 || (scale >= 1.5 && h < 600));
          if (room < max(120, h * 0.28) || (narrow && h < 480)) {
            // Too short for the body plus controls: the whole screen scrolls as one.
            return SingleChildScrollView(
              child: Column(children: [
                _skip(),
                SizedBox(height: narrow ? max(240.0, h - 48 - 112) : max(240, h * 0.6), child: _pages(compact, narrow, illustration: art)),
                footer,
              ]),
            );
          }
          return Column(children: [
            _skip(),
            Expanded(child: _pages(compact, narrow, illustration: art)),
            footer,
          ]);
        }),
      ),
    );
  }
}

Widget _illustration(BuildContext context, TvcOnboardingPage page, double size) {
  final scheme = Theme.of(context).colorScheme;
  final art = page.illustration;
  // Artwork gets more room than the plain icon, and never pushes the words off the page.
  if (art != null) return ConstrainedBox(constraints: BoxConstraints.loose(Size.square(size * 1.6)), child: art);
  return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
        child: Icon(page.icon, size: size / 2, color: scheme.onPrimaryContainer),
      );
}

class _PageBody extends StatefulWidget {
  const _PageBody({required this.page, required this.compact, required this.narrow, required this.illustration});

  final TvcOnboardingPage page;
  final bool compact;
  final bool narrow;
  final bool illustration;

  @override
  State<_PageBody> createState() => _PageBodyState();
}

class _PageBodyState extends State<_PageBody> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final page = widget.page;
    final compact = widget.compact;
    final titleStyle = widget.narrow ? theme.textTheme.titleLarge : theme.textTheme.headlineSmall;
    // Scrolls (with a scrollbar and a fade at the bottom edge) instead of clipping.
    return LayoutBuilder(
      builder: (_, box) => Stack(children: [
        Scrollbar(
          controller: _scroll,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(widget.narrow ? 16 : 32, 0, widget.narrow ? 16 : 32, 0),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (widget.illustration) ...[
                  ExcludeSemantics(child: _illustration(context, page, compact ? 72 : 160)),
                  SizedBox(height: compact ? 12 : 32),
                ],
                Semantics(
                  header: true,
                  child: Text(page.title, textAlign: TextAlign.center, style: titleStyle),
                ),
                SizedBox(height: compact ? 8 : 12),
                Text(page.body, textAlign: TextAlign.center, style: widget.narrow ? theme.textTheme.bodyMedium : theme.textTheme.bodyLarge),
              ]),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 16,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.scaffoldBackgroundColor.withValues(alpha: 0),
                    theme.scaffoldBackgroundColor,
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
