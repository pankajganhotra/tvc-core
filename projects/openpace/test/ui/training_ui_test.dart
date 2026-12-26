import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/domain/workout.dart';
import 'package:openpace/recording/recorder.dart';
import 'package:openpace/ui/palette.dart';
import 'package:openpace/ui/providers.dart';
import 'package:openpace/ui/training_calendar.dart';
import 'package:openpace/ui/workout.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

import 'record_screen_test.dart' show FakeAnnouncer, FakeRecorder;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('calendar: a day opens its activity, months go back to the first and not past today', (t) async {
    final items = [
      ActivitySummary(id: 'now', sport: Sport.run, startedAt: DateTime(2026, 3, 5, 7).toUtc(), distanceMeters: 5000),
      ActivitySummary(id: 'feb', sport: Sport.run, startedAt: DateTime(2026, 2, 9, 7).toUtc(), distanceMeters: 3000),
    ];
    await t.pumpWidget(
      MaterialApp(
        theme: tvcTheme(openPaceLight),
        onGenerateRoute: (r) => MaterialPageRoute<void>(builder: (_) => Text('PAGE ${r.name}')),
        home: Scaffold(body: TrainingCalendar(items: items, now: DateTime(2026, 3, 20))),
      ),
    );
    IconButton button(String tip) => t.widget(find.ancestor(of: find.byTooltip(tip), matching: find.byType(IconButton)).first);
    expect(find.text('March 2026'), findsOneWidget);
    expect(find.text('5.00 km on 1 day'), findsOneWidget);
    expect(button('Month after').onPressed, isNull);
    await t.tap(find.byTooltip('Month before'));
    await t.pump();
    expect(find.text('February 2026'), findsOneWidget);
    expect(button('Month before').onPressed, isNull);
    await t.tap(find.text('9'));
    await t.pumpAndSettle();
    expect(find.text('PAGE /activity/feb'), findsOneWidget);
  });

  testWidgets('intervals: speak each step, wait while paused, end with the recording', (t) async {
    final rec = FakeRecorder(), voice = FakeAnnouncer();
    final box = ProviderContainer(
      overrides: [recorderProvider.overrideWith((ref) => rec), announcerProvider.overrideWithValue(voice)],
    );
    rec.set(RecorderState.recording);
    var now = DateTime(2026);
    Future<void> pass(int s) async {
      for (var i = 0; i < s; i++) {
        now = now.add(const Duration(seconds: 1));
        await t.pump(const Duration(seconds: 1));
      }
    }

    box.read(workoutClockProvider.notifier).start(const Workout(warmUp: 2, rounds: 1, fast: 3, easy: 2), clock: () => now);
    await pass(2);
    expect(voice.said.last, startsWith('Fast'));
    rec.set(RecorderState.paused);
    await pass(10);
    expect(box.read(workoutClockProvider), 2);
    rec.set(RecorderState.recording);
    await pass(5);
    expect(voice.said.map((s) => s.split('.').first), ['Warm up', 'Fast', 'Easy', 'Intervals done']);
    box.read(workoutClockProvider.notifier).start(const Workout(), clock: () => now);
    rec.set(RecorderState.idle);
    await pass(1);
    expect(box.read(workoutClockProvider), isNull);
    box.dispose();
  });
}
