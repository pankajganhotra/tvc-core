import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/testing.dart';
import 'package:tvc_core/tvc_core.dart';
import 'package:tvc_core_gallery/ledger/food.dart';
import 'package:tvc_core_gallery/ledger/money.dart';
import 'package:tvc_core_gallery/ledger/states.dart';

const _screens = <String, Widget>{
  'money_home': MoneyHome(),
  'money_category': BudgetDetail(category: Category('Eating out', 4860, 4000, Icons.ramen_dining_outlined)),
  'money_split': SplitUp(),
  'money_error': LedgerError(),
  'food_home': FoodHome(),
  'food_recipe': RecipeDetail(),
  'food_mealplan': MealPlan(),
  'food_empty': LedgerEmpty(),
};

Future<void> _pump(WidgetTester t, Widget w, Brightness b, {Size size = const Size(390, 844)}) async {
  await pumpThemed(t, w, brightness: b, direction: LedgerLarder.direction, size: size, scaffold: false, settle: false);
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 600));
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final b in [Brightness.light, Brightness.dark]) {
    for (final e in _screens.entries) {
      testWidgets('${e.key} ${b.name}', (t) async {
        await _pump(t, e.value, b);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${e.key}_${b.name}.png'));
        expect(t.takeException(), isNull);
      });
    }
    testWidgets('food_recipe full page ${b.name}', (t) async {
      await _pump(t, const RecipeDetail(), b, size: const Size(390, 1900));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/food_recipe_full_${b.name}.png'));
    });
  }

  testWidgets('tokens: 20 roles, folio corners, no shadows, fonts', (t) async {
    final l = LedgerLarder.direction.theme(Brightness.light);
    expect(l.colorScheme.primary, const Color(0xFF1F4A3A));
    expect(LedgerLarder.dark.surface, const Color(0xFF151412));
    final shape = l.extension<TvcShape>()!;
    expect(shape.cardRadius, const BorderRadius.vertical(top: Radius.circular(22), bottom: Radius.circular(8)));
    expect(shape.mediaRadius.bottomLeft, Radius.zero);
    expect(l.extension<TvcTokens>()!.cardShadow, isEmpty);
    expect(l.textTheme.displayLarge!.fontFamily, 'packages/tvc_core/Fraunces');
    expect(l.textTheme.bodyLarge!.fontFamily, 'packages/tvc_core/Inter');
    expect(TvcSignatureMotion.inkSettle.duration, const Duration(milliseconds: 480));
    expect(TvcSignatureMotion.inkSettle.curve, Curves.easeOutQuart);
    expect(TvcMoney.inr(124380), '₹1,24,380');
    expect(TvcMoney.inr(799), '₹799');
    expect(TvcMoney.inr(-1500.5, decimals: true), '−₹1,500.50');
  });

  testWidgets('ink settle counts up, and is skipped with reduced motion', (t) async {
    Future<void> show(bool reduce) => t.pumpWidget(MaterialApp(
          theme: LedgerLarder.direction.theme(Brightness.light),
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: reduce), child: w!),
          home: Scaffold(body: TvcInkAmount(value: 22860, format: TvcMoney.inr)),
        ));
    await show(false);
    await t.pump(const Duration(milliseconds: 100));
    final mid = (t.widget(find.byType(Text).first) as Text).data!;
    expect(mid, isNot('₹22,860'));
    await t.pumpAndSettle();
    expect((t.widget(find.byType(Text).first) as Text).data, '₹22,860');
    await show(true);
    expect((t.widget(find.byType(Text).first) as Text).data, '₹22,860');
  });

  testWidgets('every tappable row is at least 48 dp tall', (t) async {
    await _pump(t, const MoneyHome(), Brightness.light);
    for (final e in find.byType(InkWell).evaluate()) {
      final r = e.renderObject! as RenderBox;
      if (r.hasSize) expect(r.size.height, greaterThanOrEqualTo(48), reason: '${e.widget}');
    }
  });

  testWidgets('permission primer shows once, with a reason', (t) async {
    SharedPreferences.setMockInitialValues({});
    var allowed = 0;
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(theme: LedgerLarder.direction.theme(Brightness.light), home: Builder(builder: (c) {
      ctx = c;
      return const Scaffold();
    })));
    final first = TvcPermissionPrimer.askOnFirstOpen(ctx, key: 'notifications', icon: Icons.notifications_outlined, title: 'Bill reminders', reason: 'We tell you two days before a bill is due.', onAllow: () async => allowed++);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    expect(find.text('We tell you two days before a bill is due.'), findsOneWidget);
    await t.tap(find.text('Allow'));
    await t.pumpAndSettle();
    expect(allowed, 1);
    expect(await first, isTrue);
    expect(await TvcPermissionPrimer.askOnFirstOpen(ctx, key: 'notifications', icon: Icons.notifications_outlined, title: 'x', reason: 'x', onAllow: () async {}), isFalse);
  });
}
