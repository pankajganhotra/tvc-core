import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/history_screen.dart';
import 'package:openpace/ui/palette.dart';
import 'package:openpace/ui/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

Widget host(List<ActivitySummary> items) => ProviderScope(
  overrides: [
    historyProvider.overrideWith((ref) => Stream.value(items)),
    thumbProvider.overrideWith((ref, id) async => const []),
  ],
  child: MaterialApp(
    theme: tvcTheme(openPaceLight),
    home: HistoryScreen(clock: () => DateTime(2026, 10, 20, 12)),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('empty state', (tester) async {
    await tester.pumpWidget(host([]));
    await tester.pump();
    expect(find.text('No activities yet'), findsOneWidget);
  });

  testWidgets('row shows title, date, distance, time, pace', (tester) async {
    final run = ActivitySummary(
      id: 'r1',
      sport: Sport.run,
      startedAt: DateTime(2026, 10, 20, 7).toUtc(),
      distanceMeters: 5000,
      movingSeconds: 1500,
      avgSpeedMps: 5000 / 1500,
      title: 'Morning run',
    );
    final ride = ActivitySummary(
      id: 'r2',
      sport: Sport.ride,
      startedAt: DateTime(2026, 10, 19, 7).toUtc(),
      distanceMeters: 20000,
      movingSeconds: 3600,
      avgSpeedMps: 20000 / 3600,
      title: 'Evening ride',
    );
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host([run, ride]));
    await tester.pump();
    expect(find.text('Morning run'), findsOneWidget);
    expect(find.textContaining('Tue 20 Oct'), findsOneWidget);
    expect(find.textContaining('5.00 km'), findsWidgets);
    expect(find.textContaining('25:00'), findsWidgets);
    expect(find.textContaining('5:00 /km'), findsOneWidget);
    expect(find.textContaining('20.0 km/h'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.textContaining('25.00 km'), findsWidgets);
    expect(find.textContaining('2 activities'), findsOneWidget);
  });

  testWidgets(
    'goal: set from the card, ring and percent appear, saved on the phone',
    (tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final run = ActivitySummary(
        id: 'r1',
        sport: Sport.run,
        startedAt: DateTime(2026, 10, 20, 7).toUtc(),
        distanceMeters: 5000,
        movingSeconds: 1500,
        avgSpeedMps: 5000 / 1500,
        title: 'Morning run',
      );
      await tester.pumpWidget(host([run]));
      await tester.pump();
      expect(find.text('Set goal'), findsOneWidget);
      expect(find.text('Last 12 weeks'), findsOneWidget);
      await tester.tap(find.text('Set goal'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '20');
      await tester.tap(find.text('Save goal'));
      await tester.pumpAndSettle();
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('Set goal'), findsNothing);
      expect(
        (await SharedPreferences.getInstance()).getDouble('weekly_goal_m'),
        20000,
      );
    },
  );

  testWidgets('empty state starts the first recording', (tester) async {
    await tester.pumpWidget(host([]));
    await tester.pump();
    expect(find.text('Start your first activity'), findsOneWidget);
  });
}
