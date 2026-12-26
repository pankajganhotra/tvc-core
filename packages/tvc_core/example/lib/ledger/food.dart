import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import 'common.dart';

const chanaPhoto = 'assets/photos/chana-masala.jpg';
const dalPhoto = 'assets/photos/dal-tadka.jpg';

Widget photo(String asset, {Alignment align = Alignment.center}) => Image.asset(asset, fit: BoxFit.cover, alignment: align, excludeFromSemantics: true);

const kcalGoal = 2000;

/// Food, entry: calories left today (hero), today's plan, one dish to cook tonight.
class FoodHome extends StatelessWidget {
  const FoodHome({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return LedgerPage(
      actionLabel: 'Plan the week',
      action: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MealPlan())),
      children: [
        TvcHeroHeader(
          kicker: 'Saturday, 26 December',
          figure: TvcInkAmount(value: 1420, from: 2000, format: (v) => '${_n(v)} kcal'),
          caption: 'left today, of ${_n(kcalGoal)}',
          delta: '580 kcal eaten so far',
        ),
        TvcCardStack(children: [
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Today', trailing: '3 of 4 planned'),
              const LedgerRow(title: 'Breakfast', sub: 'Vegetable poha', value: '310 kcal'),
              const LedgerRow(title: 'Tea time', sub: 'Masala chai and khakhra', value: '270 kcal'),
              LedgerRow(title: 'Lunch', sub: 'Chana masala with jeera rice', value: '640 kcal', onTap: () => _open(context, const RecipeDetail())),
              const LedgerRow(title: 'Dinner', sub: 'Dal palak and two rotis', value: '520 kcal'),
            ]),
          ),
          TvcFolioCard(
            media: photo(dalPhoto, align: const Alignment(0, .2)),
            mediaHeight: 190,
            bleed: 56,
            onTap: () => _open(context, const RecipeDetail()),
            semanticLabel: 'Dal palak, 35 minutes. Opens the recipe.',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Cook tonight', style: t.labelLarge?.copyWith(color: s.onSurfaceVariant)),
              const SizedBox(height: 4),
              Text('Dal palak', style: t.headlineMedium),
              const SizedBox(height: 4),
              Text('35 minutes, serves 4, 260 kcal a bowl', style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant)),
            ]),
          ),
        ]),
      ],
    );
  }

  static void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
}

String _n(num v) {
  final d = v.round().toString();
  return d.length > 3 ? '${d.substring(0, d.length - 3)},${d.substring(d.length - 3)}' : d;
}

/// Food, inner 1: a recipe. The photo bleeds into the card; ingredients sit under a receipt rule.
class RecipeDetail extends StatelessWidget {
  const RecipeDetail({super.key});

  static const ingredients = [
    ('Kabuli chana, boiled', '2 cups'),
    ('Onions, chopped', '2 medium'),
    ('Tomatoes, pureed', '3 medium'),
    ('Ginger-garlic paste', '1 tbsp'),
    ('Chana masala powder', '2 tsp'),
    ('Mustard oil', '2 tbsp'),
    ('Kasuri methi', '1 tsp'),
    ('Fresh coriander', 'a handful'),
  ];

  static const steps = [
    'Heat the oil, add the onions and cook until deep golden, about 10 minutes.',
    'Stir in the ginger-garlic paste and the masala powder for a minute, then add the tomato puree.',
    'Cook until the oil leaves the sides, add the chana and 1 cup of water, and simmer for 15 minutes.',
    'Crush the kasuri methi over the top, finish with coriander, and serve with rice or rotis.',
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return LedgerPage(
      canPop: true,
      actionLabel: 'Add to Saturday lunch',
      children: [
        TvcCardStack(children: [
          TvcFolioCard(
            media: photo(chanaPhoto, align: const Alignment(-.2, -.3)),
            mediaHeight: 260,
            bleed: 64,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Lunch', style: t.labelLarge?.copyWith(color: s.onSurfaceVariant)),
              const SizedBox(height: 4),
              Semantics(header: true, child: Text('Chana masala', style: t.displayLarge)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: const [_Fact(Icons.schedule, '40 min'), _Fact(Icons.people_outline, 'Serves 4'), _Fact(Icons.local_fire_department_outlined, '410 kcal')]),
            ]),
          ),
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Ingredients', trailing: '8 items'),
              for (final (name, qty) in ingredients) LedgerRow(title: name, value: qty),
            ]),
          ),
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Method'),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 32, child: Text('${i + 1}', style: t.titleLarge?.copyWith(color: s.secondary))),
                    Expanded(child: Text(steps[i], style: t.bodyLarge)),
                  ]),
                ),
            ]),
          ),
        ]),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: s.primaryContainer, borderRadius: BorderRadius.circular(context.tvcShape.m)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18, color: s.onPrimaryContainer),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: s.onPrimaryContainer)),
      ]),
    );
  }
}

/// Food, inner 2: the week's meal plan with a day picker and a shopping total.
class MealPlan extends StatefulWidget {
  const MealPlan({super.key, this.day = 5});
  final int day;

  @override
  State<MealPlan> createState() => _MealPlanState();
}

class _MealPlanState extends State<MealPlan> {
  late int day = widget.day;
  static const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const plan = <List<(String, String, String)>>[
    [('Breakfast', 'Besan chilla', '290 kcal'), ('Lunch', 'Rajma chawal', '620 kcal'), ('Dinner', 'Palak paneer, roti', '540 kcal')],
    [('Breakfast', 'Idli and sambar', '320 kcal'), ('Lunch', 'Lemon rice, curd', '480 kcal'), ('Dinner', 'Mixed veg khichdi', '460 kcal')],
    [('Breakfast', 'Upma', '300 kcal'), ('Lunch', 'Chole, two rotis', '610 kcal'), ('Dinner', 'Lauki sabzi, dal', '430 kcal')],
    [('Breakfast', 'Moong dal cheela', '280 kcal'), ('Lunch', 'Kadhi chawal', '590 kcal'), ('Dinner', 'Baingan bharta, roti', '470 kcal')],
    [('Breakfast', 'Aloo paratha, curd', '420 kcal'), ('Lunch', 'Veg pulao, raita', '540 kcal'), ('Dinner', 'Dal tadka, rice', '500 kcal')],
    [('Breakfast', 'Vegetable poha', '310 kcal'), ('Lunch', 'Chana masala, jeera rice', '640 kcal'), ('Dinner', 'Dal palak, two rotis', '520 kcal')],
    [('Breakfast', 'Masala dosa', '380 kcal'), ('Lunch', 'Veg biryani, raita', '650 kcal'), ('Dinner', 'Soup and khakhra', '320 kcal')],
  ];

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return LedgerPage(
      canPop: true,
      actionLabel: 'Make the shopping list',
      children: [
        TvcHeroHeader(
          kicker: 'This week',
          figure: Text('Meal plan', style: t.displayLarge),
          caption: '21 meals planned, 14 groceries to buy',
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.tvc.gutter),
          child: Row(children: [
            for (var i = 0; i < days.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == day,
                  label: days[i],
                  child: InkWell(
                    borderRadius: BorderRadius.circular(context.tvcShape.m),
                    onTap: () => setState(() => day = i),
                    child: Container(
                      height: 56,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == day ? s.primary : s.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(context.tvcShape.m),
                      ),
                      child: ExcludeSemantics(child: Text(days[i], style: t.titleMedium?.copyWith(color: i == day ? s.onPrimary : s.onSurface))),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        TvcCardStack(children: [
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FolioHeader(const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][day]),
              for (final (meal, dish, kcal) in plan[day]) LedgerRow(title: meal, sub: dish, value: kcal),
            ]),
          ),
          TvcFolioCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const FolioHeader('Shopping, estimated'),
              LedgerRow(title: 'Vegetables and fruit', value: TvcMoney.inr(640)),
              LedgerRow(title: 'Dal, rice and flour', value: TvcMoney.inr(420)),
              LedgerRow(title: 'Dairy', value: TvcMoney.inr(310)),
              LedgerRow(title: 'Total', value: TvcMoney.inr(1370), valueColor: s.secondary),
            ]),
          ),
        ]),
      ],
    );
  }
}
