import 'package:material_ui/material_ui.dart';

/// Section title (titleLarge) with an optional [trailing] widget, e.g. a "See all" button.
class TvcSectionHeader extends StatelessWidget {
  const TvcSectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge))),
        ?trailing,
      ]);
}
