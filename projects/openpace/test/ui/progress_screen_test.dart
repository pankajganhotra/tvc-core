import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/records.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/palette.dart';
import 'package:openpace/ui/progress_screen.dart';
import 'package:openpace/ui/providers.dart';
import 'package:tvc_core/tvc_core.dart';

Widget host(List<ActivitySummary> items, Map<Sport, SportRecords> rec) =>
    ProviderScope(
      overrides: [
        historyProvider.overrideWith((ref) => Stream.value(items)),
        recordsProvider.overrideWith((ref) async => rec),
      ],
      child: MaterialApp(
        theme: tvcTheme(openPaceLight),
        home: ProgressScreen(clock: () => DateTime(2026, 10, 20, 12)),
      ),
    );

void main() {
  testWidgets('empty state starts a recording', (t) async {
    await t.pumpWidget(host([], {}));
    await t.pump();
    expect(find.text('Your bests will appear here'), findsOneWidget);
  });

  testWidgets('shows bests, month bars and year totals', (t) async {
    final run = ActivitySummary(
      id: 'a',
      sport: Sport.run,
      startedAt: DateTime(2026, 10, 5, 7).toUtc(),
      distanceMeters: 5200,
      movingSeconds: 1500,
    );
    await t.pumpWidget(
      host([run], {
        Sport.run: SportRecords({400: 95, 5000: 1480}, 5200, 42),
      }),
    );
    await t.pumpAndSettle();
    expect(find.text('400 m'), findsOneWidget);
    expect(find.text('1:35'), findsOneWidget);
    expect(find.text('5 km'), findsOneWidget);
    expect(find.text('24:40'), findsOneWidget);
    expect(find.text('1 mile'), findsNothing);
    expect(find.text('42 m'), findsOneWidget);
    for (final further in ['2026 by month', 'Year totals']) {
      await t.scrollUntilVisible(find.text(further), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(further), findsOneWidget);
    }
  });
}
