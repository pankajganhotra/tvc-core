import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import 'common.dart';

/// Empty state in Ledger & Larder: a folio card with a line of copy and one action.
class LedgerEmpty extends StatelessWidget {
  const LedgerEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return LedgerPage(
      title: 'Meal plan',
      children: [
        SizedBox(
          height: 560,
          child: TvcEmptyState(
            illustration: Icon(Icons.menu_book_outlined, size: 64, color: s.primary),
            title: 'No meals on the page yet',
            body: 'Pick a dish for tonight and it lands here, with the shopping list written for you.',
            ctaLabel: 'Choose a recipe',
            onCta: () {},
          ),
        ),
      ],
    );
  }
}

/// Error state in Ledger & Larder.
class LedgerError extends StatelessWidget {
  const LedgerError({super.key});

  @override
  Widget build(BuildContext context) => LedgerPage(
        title: 'Budget',
        children: [
          SizedBox(
            height: 560,
            child: TvcErrorState(
              title: 'Could not load your budget',
              body: 'Your numbers are safe. Check the connection and try again.',
              onRetry: () {},
            ),
          ),
        ],
      );
}
