import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import 'common.dart';

/// Sample budget for December (INR). Sample data, not a real account.
class Category {
  const Category(this.name, this.spent, this.limit, this.icon);
  final String name;
  final int spent, limit;
  final IconData icon;
  int get left => limit - spent;
  bool get over => spent > limit;
}

const categories = [
  Category('Rent', 18000, 18000, Icons.home_outlined),
  Category('Groceries', 8420, 10000, Icons.shopping_basket_outlined),
  Category('Eating out', 4860, 4000, Icons.ramen_dining_outlined),
  Category('Transport', 2310, 3000, Icons.directions_bus_outlined),
  Category('Bills and recharge', 2150, 2500, Icons.bolt_outlined),
  Category('Fun', 1400, 3000, Icons.local_activity_outlined),
];

const budget = 60000;
int get totalSpent => categories.fold(0, (a, c) => a + c.spent);

/// Money, entry: hero "left to spend", this month's categories, what is coming up.
class MoneyHome extends StatelessWidget {
  const MoneyHome({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final left = budget - totalSpent;
    return LedgerPage(
      actionLabel: 'Add expense',
      children: [
        TvcHeroHeader(
          kicker: 'December budget',
          figure: TvcInkAmount(value: left.toDouble(), format: TvcMoney.inr),
          caption: 'left to spend, of ${TvcMoney.inr(budget)}',
          delta: '5 days to go, about ${TvcMoney.inr(left / 5)} a day',
        ),
        TvcCardStack(children: [
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FolioHeader('This month', trailing: '${TvcMoney.inr(totalSpent)} spent'),
              for (final c in categories)
                LedgerRow(
                  title: c.name,
                  sub: c.over ? '${TvcMoney.inr(c.spent - c.limit)} over' : '${TvcMoney.inr(c.left)} left',
                  subColor: c.over ? s.secondary : null,
                  value: TvcMoney.inr(c.spent),
                  progress: c.spent / c.limit,
                  progressColor: c.over ? s.secondary : s.primary,
                  onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BudgetDetail(category: c))),
                ),
            ]),
          ),
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Coming up'),
              const LedgerRow(title: 'Electricity', sub: 'Due 28 Dec', value: '₹1,860'),
              const LedgerRow(title: 'Broadband', sub: 'Due 30 Dec', value: '₹799'),
              LedgerRow(
                title: 'Goa trip',
                sub: 'You are owed',
                value: TvcMoney.inr(5000),
                valueColor: context.tvc.positive,
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SplitUp())),
              ),
            ]),
          ),
        ]),
      ],
    );
  }
}

/// Money, inner 1: one category with its transactions.
class BudgetDetail extends StatelessWidget {
  const BudgetDetail({super.key, required this.category});
  final Category category;

  static const _tx = [
    ('Toit, Indiranagar', '24 Dec', 1480),
    ('Swiggy', '22 Dec', 640),
    ('Third Wave Coffee', '21 Dec', 420),
    ('Truffles', '18 Dec', 1120),
    ('Swiggy', '15 Dec', 580),
    ('Chai Point', '12 Dec', 620),
  ];

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return LedgerPage(
      canPop: true,
      actionLabel: 'Raise this budget',
      children: [
        TvcHeroHeader(
          kicker: category.name,
          figure: TvcInkAmount(value: category.spent.toDouble(), format: TvcMoney.inr),
          caption: 'spent, of ${TvcMoney.inr(category.limit)}',
          delta: category.over ? '${TvcMoney.inr(category.spent - category.limit)} over budget' : '${TvcMoney.inr(category.left)} left',
          deltaPositive: category.over ? false : true,
        ),
        TvcCardStack(children: [
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Transactions', trailing: 'December'),
              for (final (name, date, amt) in _tx) LedgerRow(title: name, sub: date, value: TvcMoney.inr(amt)),
            ]),
          ),
          TvcFolioCard(
            child: Row(children: [
              Icon(Icons.lightbulb_outline, color: s.secondary),
              const SizedBox(width: 12),
              Expanded(child: Text('${category.name} is ${category.over ? 'already over' : 'on track'} with 5 days to go.', style: Theme.of(context).textTheme.bodyLarge)),
            ]),
          ),
        ]),
      ],
    );
  }
}

/// Money, inner 2: splitting a trip.
class SplitUp extends StatelessWidget {
  const SplitUp({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    return LedgerPage(
      canPop: true,
      actionLabel: 'Settle up',
      children: [
        TvcHeroHeader(
          kicker: 'Goa trip, 4 friends',
          figure: TvcInkAmount(value: 5000, format: TvcMoney.inr),
          caption: 'you are owed, after ${TvcMoney.inr(18400)} of shared costs',
          delta: '+${TvcMoney.inr(5000)} to collect',
          deltaPositive: true,
        ),
        TvcCardStack(children: [
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Who owes what'),
              LedgerRow(title: 'Aarav', sub: 'owes you', value: TvcMoney.inr(1600), valueColor: k.positive, leading: const _Avatar('A')),
              LedgerRow(title: 'Meera', sub: 'owes you', value: TvcMoney.inr(1000), valueColor: k.positive, leading: const _Avatar('M')),
              LedgerRow(title: 'Kabir', sub: 'owes you', value: TvcMoney.inr(2400), valueColor: k.positive, leading: const _Avatar('K')),
            ]),
          ),
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Shared costs'),
              LedgerRow(title: 'Villa, 3 nights', sub: 'You paid', value: TvcMoney.inr(9600)),
              LedgerRow(title: 'Scooter hire', sub: 'Aarav paid', value: TvcMoney.inr(3200)),
              LedgerRow(title: 'Dinner at Gunpowder', sub: 'Meera paid', value: TvcMoney.inr(5600)),
            ]),
          ),
        ]),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.letter);
  final String letter;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: s.primaryContainer, shape: BoxShape.circle),
        child: Text(letter, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: s.onPrimaryContainer)),
      ),
    );
  }
}
