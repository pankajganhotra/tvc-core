import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Top of an entry screen: a small [kicker], the one big [figure] (usually a `TvcInkAmount` or a
/// dish title), a [caption] and an optional signed [delta] (never colour alone).
class TvcHeroHeader extends StatelessWidget {
  const TvcHeroHeader({super.key, required this.kicker, required this.figure, this.caption, this.delta, this.deltaPositive, this.trailing});

  final String kicker;
  final Widget figure;
  final String? caption, delta;
  final bool? deltaPositive;

  /// A 48 dp action at the top right (avatar, settings).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final deltaColour = switch (deltaPositive) { true => k.positive, false => s.secondary, null => s.onSurfaceVariant };
    return Padding(
      padding: EdgeInsets.fromLTRB(k.gutter, k.lg, k.gutter, k.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Semantics(header: true, child: Text(kicker, style: t.labelLarge?.copyWith(color: s.onSurfaceVariant)))),
          ?trailing,
        ]),
        SizedBox(height: k.sm),
        figure,
        if (caption != null) ...[SizedBox(height: k.xs), Text(caption!, style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant))],
        if (delta != null) ...[SizedBox(height: k.sm), Text(delta!, style: t.labelLarge?.copyWith(color: deltaColour))],
      ]),
    );
  }
}

/// Cards of one screen in a column: gutter padding, [gap] between cards. The only layout rule.
class TvcCardStack extends StatelessWidget {
  const TvcCardStack({super.key, required this.children, this.gap = 16});
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: context.tvc.gutter),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: children),
      );
}
