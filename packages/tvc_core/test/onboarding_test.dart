import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

const _pages = [
  TvcOnboardingPage(icon: Icons.restaurant, title: 'One', body: 'First page'),
  TvcOnboardingPage(icon: Icons.photo_camera, title: 'Two', body: 'Second page'),
  TvcOnboardingPage(icon: Icons.lock, title: 'Three', body: 'Third page'),
];

Widget _app() => const MaterialApp(home: TvcOnboardingGate(pages: _pages, child: Scaffold(body: Text('HOME'))));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('first launch shows onboarding, Get started persists the flag, next launch skips it', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
    expect(find.text('Skip'), findsOneWidget);

    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Two'), findsOneWidget);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Three'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(t.widget<Visibility>(find.byType(Visibility)).visible, isFalse); // Skip hidden on the last page

    await t.tap(find.text('Get started'));
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('tvc_onboarding_seen_v1'), isTrue);

    // "Relaunch": a fresh widget tree reads the saved flag.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('One'), findsNothing);
  });

  testWidgets('Skip goes to the app and persists the flag', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('tvc_onboarding_seen_v1'), isTrue);
  });

  testWidgets('already seen: no onboarding', (t) async {
    SharedPreferences.setMockInitialValues({'tvc_onboarding_seen_v1': true});
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('page indicator is labelled and large text does not overflow', (t) async {
    final h = t.ensureSemantics();
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MediaQuery(
      data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(2.5)),
      child: _app(),
    ));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);
    expect(t.takeException(), isNull);
    h.dispose();
  });

  testWidgets('reduced motion: Next jumps without animating', (t) async {
    await t.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: _app(),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pump();
    expect(find.text('Two'), findsOneWidget);
  });

  const long = TvcOnboardingPage(
    icon: Icons.group,
    title: 'Split every bill fairly',
    body: 'Add friends, log what you spent and see who owes whom. Settle up in one tap when everyone is ready to pay.',
  );

  Future<void> pumpAt(WidgetTester t, Size size, double textScale) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      builder: (c, child) =>
          MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(textScale)), child: child!),
      home: TvcOnboarding(pages: const [long, long], onDone: () {}),
    ));
    await t.pumpAndSettle();
  }

  void expectClear(WidgetTester t) {
    final body = t.getRect(find.text(long.body).first);
    final dots = t.getRect(find.byType(AnimatedContainer).first);
    expect(body.overlaps(dots), isFalse, reason: 'body $body vs dots $dots');
    expect(t.takeException(), isNull);
    for (final b in [find.text('Next')]) {
      final r = t.getRect(find.ancestor(of: b, matching: find.byType(FilledButton)));
      expect(r.height, greaterThanOrEqualTo(48));
    }
  }

  testWidgets('landscape 844x390: body does not sit under the dots', (t) async {
    await pumpAt(t, const Size(844, 390), 1);
    expectClear(t);
  });

  testWidgets('narrow 195x422 at 200% text: body does not sit under the dots', (t) async {
    await pumpAt(t, const Size(195, 422), 2);
    expectClear(t);
  });

  testWidgets('195x422 at 200% text: artwork hidden so the body gets room (TVCA-482)', (t) async {
    await pumpAt(t, const Size(195, 422), 2);
    expect(find.byIcon(Icons.group), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('195x422 at 100% text: artwork hidden, body clear of the dots (TVCA-623)', (t) async {
    await pumpAt(t, const Size(195, 422), 1);
    expect(find.byIcon(Icons.group), findsNothing);
    // The body scrolls inside its own pane; the pane (not the full text) must end above the dots.
    final pane = t.getRect(find.ancestor(of: find.text(long.body).first, matching: find.byType(SingleChildScrollView)).first);
    final dots = t.getRect(find.byType(AnimatedContainer).first);
    expect(pane.bottom, lessThanOrEqualTo(dots.top), reason: 'pane $pane vs dots $dots');
    expect(t.takeException(), isNull);
  });

  testWidgets('195x422 at 100% text: Next and dots sit inside the fold (TVCA-827)', (t) async {
    await pumpAt(t, const Size(195, 422), 1);
    final next = t.getRect(find.text('Next'));
    final dots = t.getRect(find.byType(AnimatedContainer).first);
    expect(next.bottom, lessThanOrEqualTo(422), reason: 'Next $next');
    expect(dots.bottom, lessThanOrEqualTo(422), reason: 'dots $dots');
  });

  testWidgets('phone 390x844 keeps the large illustration', (t) async {
    await pumpAt(t, const Size(390, 844), 1);
    expectClear(t);
    expect(t.widget<Icon>(find.byIcon(Icons.group)).size, 80);
  });
}
