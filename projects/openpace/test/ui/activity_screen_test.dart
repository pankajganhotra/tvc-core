import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/data/db.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/activity_screen.dart';
import 'package:openpace/ui/palette.dart';
import 'package:openpace/ui/providers.dart';
import 'package:tvc_core/tvc_core.dart';

// 2.2 km north at about 4 m/s, getting faster on the second km.
Future<String> seed(ActivityRepository repo) async {
  final id = await repo.start(Sport.run, DateTime.utc(2026, 10, 20, 1));
  var lat = 12.9;
  var t = 1000000;
  for (var i = 0; i < 120; i++) {
    await repo.appendPoint(
      id,
      TrackPoint(
        timeMs: t,
        lat: lat,
        lng: 77.6,
        altitude: 900 + i * 0.5,
        accuracy: 5,
      ),
    );
    final fast = lat > 12.9 + 0.009;
    lat += 0.00018;
    t += fast ? 4000 : 5000;
  }
  await repo.finish(id, title: 'Lake loop');
  return id;
}

void main() {
  late AppDatabase db;
  late ActivityRepository repo;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ActivityRepository(db);
  });
  tearDown(() => db.close());

  Widget host(String id) => ProviderScope(
    overrides: [repositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(
      theme: tvcTheme(openPaceLight),
      home: Navigator(
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push(
                  ctx,
                  MaterialPageRoute<void>(
                    builder: (_) => ActivityScreen(id: id),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> open(WidgetTester t, String id) async {
    t.view.physicalSize = const Size(400, 2600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(id));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  testWidgets('shows title, stats, splits with the fastest marked', (t) async {
    final id = (await t.runAsync(() => seed(repo)))!;
    await open(t, id);
    expect(find.text('Lake loop'), findsOneWidget);
    expect(find.text('Splits'), findsOneWidget);
    expect(find.text('Fastest'), findsOneWidget);
    expect(find.text('Pace'), findsOneWidget);
    expect(find.text('Elevation'), findsOneWidget);
  });

  testWidgets('dragging the pace chart shows the point', (t) async {
    final id = (await t.runAsync(() => seed(repo)))!;
    await open(t, id);
    expect(find.text('Drag to explore'), findsNWidgets(2));
    final g = await t.startGesture(
      t.getCenter(find.bySemanticsLabel(RegExp('Pace chart'))),
    );
    await t.pump();
    await g.moveBy(const Offset(40, 0));
    await t.pump();
    expect(find.text('Drag to explore'), findsNothing);
    await g.up();
    await t.pump();
    expect(find.text('Drag to explore'), findsNWidgets(2));
  });

  testWidgets('edit saves, delete can be undone', (t) async {
    final id = (await t.runAsync(() => seed(repo)))!;
    await open(t, id);
    await t.tap(find.byTooltip('Edit'));
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextField, 'Lake loop'),
      'Sunday long',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Sunday long'), findsOneWidget);

    await t.tap(find.byTooltip('More'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.text('Activity deleted'), findsOneWidget);
    expect(await t.runAsync(() => repo.byId(id)), isNull);
    await t.tap(find.text('Undo'));
    await t.pump();
    expect((await t.runAsync(() => repo.byId(id)))?.title, 'Sunday long');
    await t.pumpAndSettle(const Duration(seconds: 7));
  });
}
