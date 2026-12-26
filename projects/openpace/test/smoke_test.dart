import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/domain/format.dart';
import 'package:openpace/main.dart';
import 'package:openpace/recording/permissions.dart';
import 'package:openpace/recording/recorder.dart';
import 'package:openpace/ui/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui/record_screen_test.dart' show FakeApi, FakeRecorder, FakeRepo, stats;

void main() {
  late FakeRecorder rec;
  late FakeRepo repo;
  late FakeApi api;

  Future<void> launch(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    rec = FakeRecorder(); // the app closes the one it had
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          historyProvider.overrideWith((ref) => Stream.value(const [])),
          recorderProvider.overrideWith((ref) => rec),
          repositoryProvider.overrideWithValue(repo),
          permissionGateProvider.overrideWithValue(LocationPermissionGate(api)),
        ],
        child: const OpenPaceApp(),
      ),
    );
    await t.pumpAndSettle();
  }

  setUp(() {
    repo = FakeRepo();
    api = FakeApi();
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => units = Units.km);

  testWidgets('first launch: pages, set-up, log; the next launch opens the log', (t) async {
    await launch(t);
    expect(find.text('See every route you take'), findsOneWidget);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Get started'));
    await t.pumpAndSettle();
    expect(find.text('Make it yours'), findsOneWidget);

    await t.tap(find.text('20 km'));
    await t.pumpAndSettle();
    await t.tap(find.text('Miles'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Allow location'));
    await t.tap(find.text('Allow location'));
    await t.pumpAndSettle();
    expect(api.asks, 1);
    expect(find.text('Location is allowed'), findsOneWidget);
    await t.tap(find.text('Open my log'));
    await t.pumpAndSettle();
    expect(find.text('No activities yet'), findsOneWidget);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('units'), 'mi');
    expect(p.getDouble('weekly_goal_m'), closeTo(20 * metersPerMile, 1));

    await launch(t);
    expect(find.text('Make it yours'), findsNothing);
    expect(find.text('No activities yet'), findsOneWidget);
  });

  testWidgets('saying no to location still opens the log', (t) async {
    SharedPreferences.setMockInitialValues({'tvc_onboarding_seen_v1': true});
    api.loc = PermissionOutcome.denied;
    await launch(t);
    await t.ensureVisible(find.text('Allow location'));
    await t.tap(find.text('Allow location'));
    await t.pumpAndSettle();
    expect(find.textContaining('Without it there is no route'), findsOneWidget);
    await t.tap(find.text('Open my log'));
    await t.pumpAndSettle();
    expect(find.text('No activities yet'), findsOneWidget);
  });

  testWidgets('bottom bar changes tabs and a strip leads back to a running recording', (t) async {
    SharedPreferences.setMockInitialValues({'tvc_onboarding_seen_v1': true, 'setup_done': true});
    await launch(t);
    await t.tap(find.text('Progress'));
    await t.pumpAndSettle();
    expect(find.text('Your bests will appear here'), findsOneWidget);
    expect(find.text('Open'), findsNothing);
    rec.set(RecorderState.recording, live: stats);
    await t.pumpAndSettle();
    expect(find.text('2.50 km in 12:45'), findsOneWidget);
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    expect(find.text('Finish'), findsOneWidget);
  });

  test('every animation reads without warnings', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final n in ['route', 'splits', 'yours']) {
      final c = await AssetLottie('assets/lottie/$n.json').load();
      expect(c.warnings, isEmpty, reason: n);
      expect(c.duration, const Duration(seconds: 3), reason: n);
    }
  });
}
