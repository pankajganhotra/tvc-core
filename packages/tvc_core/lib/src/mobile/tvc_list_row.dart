import 'package:flutter/semantics.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'mobile.dart';

/// A swipe action on a [TvcListRow]. Every swipe action must also be reachable another way
/// (the row's detail screen or a long-press menu) for TalkBack/VoiceOver users.
class TvcRowAction {
  const TvcRowAction({required this.label, required this.icon, required this.onPressed, this.destructive = false});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool destructive;
}

/// One row of a list: leading (avatar/icon, 40), title, optional subtitle, trailing (amount,
/// chevron, switch). 56 high for one line, 72 for two; grows with text scale. Read by screen
/// readers as one item. [swipeActions] slide in from the end edge; crossing into an action plays
/// a medium haptic.
class TvcListRow extends StatelessWidget {
  const TvcListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.swipeActions = const [],
    this.semanticsLabel,
  });

  final String title;
  final String? subtitle;
  final Widget? leading, trailing;
  final VoidCallback? onTap, onLongPress;
  final List<TvcRowAction> swipeActions;

  /// Overrides what the screen reader says (default: title, subtitle and trailing text).
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // At large text sizes (about 150% and up) a wide trailing widget (status chip, amount)
    // moves under the title instead of squeezing it: the row reflows rather than clipping.
    final stacked = trailing != null && MediaQuery.textScalerOf(context).scale(16) >= 24 && trailing is! Icon;
    Widget row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: subtitle == null ? TvcMobile.rowHeight : TvcMobile.rowHeightTwoLine),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: k.gutter, vertical: k.md),
        child: Row(children: [
          if (leading != null) ...[
            SizedBox.square(dimension: TvcMobile.rowLeading, child: Center(child: leading)),
            SizedBox(width: k.lg),
          ],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
              ],
              if (stacked) ...[SizedBox(height: k.sm), trailing!],
            ]),
          ),
          if (trailing != null && !stacked) ...[SizedBox(width: k.md), trailing!],
        ]),
      ),
    );
    if (onTap != null || onLongPress != null) {
      row = InkWell(
        onTap: onTap == null
            ? null
            : () {
                TvcHaptics.play(TvcHaptic.selection);
                onTap!();
              },
        onLongPress: onLongPress == null
            ? null
            : () {
                TvcHaptics.play(TvcHaptic.medium);
                onLongPress!();
              },
        child: row,
      );
    }
    row = MergeSemantics(
      child: Semantics(
        button: onTap != null,
        label: semanticsLabel,
        excludeSemantics: semanticsLabel != null,
        customSemanticsActions: {
          for (final a in swipeActions) CustomSemanticsAction(label: a.label): a.onPressed,
        },
        child: row,
      ),
    );
    if (swipeActions.isEmpty) return row;
    return Slidable(
      key: key,
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: (0.22 * swipeActions.length).clamp(0.22, 0.66),
        children: [
          for (final a in swipeActions)
            SlidableAction(
              onPressed: (_) {
                TvcHaptics.play(a.destructive ? TvcHaptic.heavy : TvcHaptic.medium);
                a.onPressed();
              },
              backgroundColor: a.destructive ? s.error : s.primaryContainer,
              foregroundColor: a.destructive ? s.onError : s.onPrimaryContainer,
              icon: a.icon,
              label: a.label,
            ),
        ],
      ),
      child: row,
    );
  }
}

/// A run of rows on a card surface with hairline dividers inset to the text, iOS-settings style.
class TvcRowGroup extends StatelessWidget {
  const TvcRowGroup({super.key, required this.children, this.title});

  final List<Widget> children;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (title != null)
        Padding(
          padding: EdgeInsets.fromLTRB(k.gutter + k.xs, k.lg, k.gutter, k.sm),
          child: Semantics(
            header: true,
            child: Text(title!, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: s.onSurfaceVariant)),
          ),
        ),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: k.lg),
        child: Material(
          color: s.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: k.borderLg, side: BorderSide(color: s.outlineVariant)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, indent: k.gutter, color: s.outlineVariant),
              children[i],
            ],
          ]),
        ),
      ),
    ]);
  }
}
