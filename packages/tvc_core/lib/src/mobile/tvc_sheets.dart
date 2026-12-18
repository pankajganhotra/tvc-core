import 'package:material_ui/material_ui.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import '../theme/tokens.dart';
import 'mobile.dart';
import 'tvc_button.dart';

/// One page of a [TvcPagedSheet]. [primaryLabel] becomes a sticky full-width button at the
/// bottom of the page (thumb zone); returning `false` from [onPrimary] keeps the user on the page.
class TvcSheetPage {
  const TvcSheetPage({required this.title, required this.child, this.primaryLabel, this.onPrimary});

  final String title;
  final Widget child;
  final String? primaryLabel;
  final Future<bool> Function()? onPrimary;
}

/// Bottom sheet with several steps (Wolt pattern): pages slide sideways inside one sheet instead
/// of stacking dialogs. The primary button of a page moves to the next page, the last one
/// closes the sheet. Drag down or tap the scrim to dismiss; a back arrow appears from page 2.
abstract final class TvcPagedSheet {
  static Future<void> show(BuildContext context, {required List<TvcSheetPage> pages}) {
    assert(pages.isNotEmpty);
    final index = ValueNotifier(0);
    final s = Theme.of(context).colorScheme;
    final k = context.tvc;
    final text = Theme.of(context).textTheme;
    SliverWoltModalSheetPage build(BuildContext sheetContext, int i) {
      final p = pages[i];
      final last = i == pages.length - 1;
      return WoltModalSheetPage(
        backgroundColor: s.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        hasTopBarLayer: true,
        isTopBarLayerAlwaysVisible: true,
        topBarTitle: Semantics(header: true, child: Text(p.title, style: text.titleMedium)),
        leadingNavBarWidget: i == 0
            ? null
            : IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  TvcHaptics.play(TvcHaptic.selection);
                  index.value = i - 1;
                },
              ),
        trailingNavBarWidget: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
        stickyActionBar: p.primaryLabel == null
            ? null
            : Padding(
                padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.gutter),
                child: TvcButton(
                  label: p.primaryLabel!,
                  expand: true,
                  onPressed: () async {
                    final ok = await (p.onPrimary?.call() ?? Future.value(true));
                    if (!ok) return;
                    if (last) {
                      TvcHaptics.play(TvcHaptic.success);
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    } else {
                      index.value = i + 1;
                    }
                  },
                ),
              ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, p.primaryLabel == null ? k.gutter : 96),
          child: p.child,
        ),
      );
    }

    return WoltModalSheet.show<void>(
      context: context,
      pageIndexNotifier: index,
      useSafeArea: true,
      modalBarrierColor: const Color(0x66000000),
      modalTypeBuilder: (c) => MediaQuery.sizeOf(c).width < 600 ? WoltModalType.bottomSheet() : WoltModalType.dialog(),
      pageListBuilder: (sheetContext) => [for (var i = 0; i < pages.length; i++) build(sheetContext, i)],
    ).whenComplete(index.dispose);
  }
}

/// One plan on a [TvcPaywall].
class TvcPlan {
  const TvcPlan({required this.id, required this.title, required this.price, this.perMonth, this.badge, this.note});

  final String id;

  /// "Yearly", "Monthly", "Lifetime".
  final String title;

  /// The store's localized price string ("₹999/year"). Never hard-code prices.
  final String price;

  /// Yearly price expressed per month ("₹83/month"), shown small under [price].
  final String? perMonth;

  /// Honest, short: "Best value", "Save 30%". No fake urgency.
  final String? badge;

  /// "7-day free trial, then ₹999/year".
  final String? note;
}

/// Store-agnostic paywall body (wire it to in_app_purchase in the app). The rules it enforces:
/// real benefits first, plans side by side with the per-month price, one primary button,
/// "Restore purchases" always visible, terms + privacy links, and a close button that is never
/// hidden or delayed.
class TvcPaywall extends StatefulWidget {
  const TvcPaywall({
    super.key,
    required this.title,
    required this.benefits,
    required this.plans,
    required this.onSubscribe,
    required this.onRestore,
    required this.onClose,
    this.initialPlan,
    this.ctaLabel = 'Continue',
    this.legal,
    this.loading = false,
  }) : assert(plans.length >= 1 && plans.length <= 3, '1-3 plans');

  final String title;
  final List<String> benefits;
  final List<TvcPlan> plans;
  final ValueChanged<TvcPlan> onSubscribe;
  final VoidCallback onRestore, onClose;
  final String? initialPlan;
  final String ctaLabel;

  /// Terms/privacy row (TextButtons). Required by both stores; pass it.
  final Widget? legal;
  final bool loading;

  @override
  State<TvcPaywall> createState() => _TvcPaywallState();
}

class _TvcPaywallState extends State<TvcPaywall> {
  late String _plan = widget.initialPlan ?? widget.plans.first.id;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final plan = widget.plans.firstWhere((p) => p.id == _plan);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: widget.onClose),
      ),
      Expanded(
        child: ListView(padding: EdgeInsets.symmetric(horizontal: k.gutter), children: [
          Semantics(header: true, child: Text(widget.title, style: text.headlineMedium)),
          SizedBox(height: k.xl),
          for (final b in widget.benefits)
            Padding(
              padding: EdgeInsets.only(bottom: k.md),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.check_circle, size: 24, color: s.primary),
                SizedBox(width: k.md),
                Expanded(child: Text(b, style: text.bodyLarge)),
              ]),
            ),
          SizedBox(height: k.lg),
          for (final p in widget.plans)
            Padding(
              padding: EdgeInsets.only(bottom: k.md),
              child: _PlanTile(
                plan: p,
                selected: p.id == _plan,
                onTap: () {
                  TvcHaptics.play(TvcHaptic.selection);
                  setState(() => _plan = p.id);
                },
              ),
            ),
          if (plan.note != null)
            Text(plan.note!, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
        ]),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(k.gutter, k.md, k.gutter, k.sm),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TvcButton(label: widget.ctaLabel, expand: true, loading: widget.loading, onPressed: () => widget.onSubscribe(plan)),
            SizedBox(height: k.xs),
            Wrap(alignment: WrapAlignment.center, children: [
              TvcButton(label: 'Restore purchases', kind: TvcButtonKind.ghost, compact: true, onPressed: widget.onRestore),
              ?widget.legal,
            ]),
          ]),
        ),
      ),
    ]);
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.plan, required this.selected, required this.onTap});

  final TvcPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: TvcPressable(
        onTap: onTap,
        child: Material(
          color: selected ? s.primaryContainer : s.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: k.borderLg,
            side: BorderSide(color: selected ? s.primary : s.outlineVariant, width: selected ? 2 : 1),
          ),
          child: InkWell(
            borderRadius: k.borderLg,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(k.lg),
              child: Row(children: [
                AnimatedSwitcher(
                  duration: TvcMotion.of(context, TvcMotion.micro),
                  child: Icon(
                    selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    key: ValueKey(selected),
                    color: selected ? s.primary : s.onSurfaceVariant,
                  ),
                ),
                SizedBox(width: k.md),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: k.sm, runSpacing: k.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Text(plan.title, style: text.titleMedium),
                      if (plan.badge != null)
                        DecoratedBox(
                          decoration: BoxDecoration(color: s.primary, borderRadius: BorderRadius.circular(k.radiusPill)),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: k.sm, vertical: 2),
                            child: Text(plan.badge!, style: text.labelMedium?.copyWith(color: s.onPrimary)),
                          ),
                        ),
                    ]),
                    if (plan.perMonth != null)
                      Text(plan.perMonth!, style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
                  ]),
                ),
                SizedBox(width: k.sm),
                Text(plan.price, style: text.titleMedium),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
