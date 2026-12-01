import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'tvc_card.dart';

/// Small card with a label, a big tabular value and an optional unit and icon.
class TvcStatTile extends StatelessWidget {
  const TvcStatTile({super.key, required this.label, required this.value, this.unit, this.icon});

  final String label, value;
  final String? unit;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final k = context.tvc;
    return TvcCard(
      child: Semantics(
        label: '$label ${unit == null ? value : '$value $unit'}',
        excludeSemantics: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            if (icon != null) ...[Icon(icon, size: 18, color: scheme.onSurfaceVariant), SizedBox(width: k.sm)],
            Flexible(child: Text(label, style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant))),
          ]),
          SizedBox(height: k.xs),
          Text.rich(TextSpan(children: [
            TextSpan(text: value, style: text.titleLarge),
            if (unit != null)
              TextSpan(text: ' $unit', style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ])),
        ]),
      ),
    );
  }
}
