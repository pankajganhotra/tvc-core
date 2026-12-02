import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'tvc_pill_button.dart';

/// Empty list or screen: an [illustration] widget (tvc_core ships no art), title, body and one CTA.
class TvcEmptyState extends StatelessWidget {
  const TvcEmptyState({
    super.key,
    required this.illustration,
    required this.title,
    required this.body,
    this.ctaLabel,
    this.onCta,
  }) : assert((ctaLabel == null) == (onCta == null), 'ctaLabel and onCta go together');

  final Widget illustration;
  final String title, body;
  final String? ctaLabel;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(k.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ExcludeSemantics(child: illustration),
          SizedBox(height: k.xl),
          Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: text.titleLarge)),
          SizedBox(height: k.sm),
          Text(body, textAlign: TextAlign.center, style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
          if (ctaLabel != null) ...[SizedBox(height: k.xl), TvcPillButton(label: ctaLabel!, onPressed: onCta)],
        ]),
      ),
    );
  }
}
