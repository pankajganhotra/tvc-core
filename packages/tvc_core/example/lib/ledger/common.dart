import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

/// Scaffold of every Ledger & Larder screen: scrolling page, optional back button, pinned action.
class LedgerPage extends StatelessWidget {
  const LedgerPage({super.key, required this.children, this.title, this.action, this.actionLabel, this.canPop = false});

  final List<Widget> children;
  final String? title;
  final VoidCallback? action;
  final String? actionLabel;
  final bool canPop;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: action == null ? k.xxl : 112),
          children: [
            if (canPop || title != null)
              SizedBox(
                height: 56,
                child: Row(children: [
                  if (canPop)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: IconButton(
                        tooltip: 'Back',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    )
                  else
                    SizedBox(width: k.gutter),
                  if (title != null) Text(title!, style: Theme.of(context).textTheme.titleMedium),
                ]),
              ),
            ...children,
          ],
        ),
      ),
      bottomNavigationBar: actionLabel == null
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.lg),
                child: TvcPillButton(label: actionLabel!, onPressed: action ?? () {}),
              ),
            ),
    );
  }
}

/// A card header: a display-size title, an optional trailing line, then the receipt divider.
class FolioHeader extends StatelessWidget {
  const FolioHeader(this.title, {super.key, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Expanded(child: Semantics(header: true, child: Text(title, style: t.headlineSmall))),
        if (trailing != null) Text(trailing!, style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant)),
      ]),
      const TvcReceiptDivider(),
    ]);
  }
}

/// A row of a folio card: 56 dp minimum, [title] with an optional [sub] line and a right-hand [value].
class LedgerRow extends StatelessWidget {
  const LedgerRow({super.key, required this.title, this.sub, required this.value, this.valueColor, this.subColor, this.onTap, this.leading, this.progress, this.progressColor});

  final String title, value;
  final String? sub;
  final Color? valueColor, subColor, progressColor;
  final VoidCallback? onTap;
  final Widget? leading;

  /// 0..1 bar under the row (budget used).
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
              if (sub != null) Text(sub!, style: t.bodyMedium?.copyWith(color: subColor ?? s.onSurfaceVariant)),
              if (progress != null) ...[
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress!.clamp(0, 1),
                      minHeight: 6,
                      backgroundColor: s.surfaceContainerHigh,
                      valueColor: AlwaysStoppedAnimation(progressColor ?? s.primary),
                    ),
                  ),
                ),
              ],
            ]),
          ),
          const SizedBox(width: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 84),
            child: Text(value, textAlign: TextAlign.end, style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: valueColor)),
          ),
        ]),
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}
