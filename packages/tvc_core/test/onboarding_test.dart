import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

const _pages = [
  TvcOnboardingPage(icon: Icons.restaurant, title: 'One', body: 'First page'),
  TvcOnboardingPage(
    icon: Icons.photo_camera,
    title: 'Two',
    body: 'Second page',
  ),
  TvcOnboardingPage(icon: Icons.lock, title: 'Three', body: 'Third page'),
];

Widget _app() => const MaterialApp(
  home: TvcOnboardingGate(
    pages: _pages,
    child: Scaffold(body: Text('HOME')),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'first launch shows onboarding, Get started persists the flag, next launch skips it',
    (t) async {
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
      expect(
        t.widget<Visibility>(find.byType(Visibility)).visible,
        isFalse,
      ); // Skip hidden on the last page

      await t.tap(find.text('Get started'));
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'tvc_onboarding_seen_v1',
        ),
        isTrue,
      );

      // "Relaunch": a fresh widget tree reads the saved flag.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app());
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('One'), findsNothing);
    },
  );

  testWidgets('Skip goes to the app and persists the flag', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool('tvc_onboarding_seen_v1'),
      isTrue,
    );
  });

  testWidgets('already seen: no onboarding', (t) async {
    SharedPreferences.setMockInitialValues({'tvc_onboarding_seen_v1': true});
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('page indicator is labelled and large text does not overflow', (
    t,
  ) async {
    final h = t.ensureSemantics();
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(2.5),
        ),
        child: _app(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);
    expect(t.takeException(), isNull);
    h.dispose();
  });

  testWidgets('reduced motion: Next jumps without animating', (t) async {
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _app(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pump();
    expect(find.text('Two'), findsOneWidget);
  });
}
