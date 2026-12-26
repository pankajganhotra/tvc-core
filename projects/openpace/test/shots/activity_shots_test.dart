import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/data/db.dart';
import 'package:openpace/domain/gpx.dart';
import 'package:openpace/domain/series.dart';
import 'package:openpace/domain/track_filter.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/activity_screen.dart';
import 'package:openpace/ui/providers.dart';
import 'package:openpace/ui/routes_screen.dart';
import 'package:openpace/ui/share_screen.dart';
import 'package:openpace/ui/shoes_screen.dart';

import 'shot.dart';

/// A 6.4 km loop: an out-and-back around a lake with a hill, so the route, charts and splits
/// all have something real to draw.
Future<String> seedLoop(ActivityRepository repo) async {
  final id = await repo.start(Sport.run, DateTime.utc(2026, 10, 20, 1, 10));
  var t = DateTime.utc(2026, 10, 20, 1, 10).millisecondsSinceEpoch;
  const n = 420;
  for (var i = 0; i < n; i++) {
    final a = i / n * 2 * 3.14159265;
    final lat = 12.9 + 0.011 * _sin(a);
    final lng = 77.6 + 0.014 * (1 - _cos(a)) + 0.002 * _sin(a * 3);
    final alt = 900 + 18 * _sin(a * 1.5) + 6 * _sin(a * 5);
    await repo.appendPoint(
      id,
      TrackPoint(timeMs: t, lat: lat, lng: lng, altitude: alt, accuracy: 4),
    );
    t += (4200 + 900 * _sin(a * 2)).round();
  }
  await repo.finish(id, title: 'Lake loop');
  await repo.update(id, notes: 'Easy pace, strong finish up the hill.');
  return id;
}

double _sin(double x) => _s(x);
double _cos(double x) => _s(x + 1.5707963);
double _s(double x) {
  // Taylor series on a reduced angle; avoids importing dart:math twice in this file.
  const twoPi = 6.283185307179586;
  var v = x % twoPi;
  if (v > 3.14159265) v -= twoPi;
  var term = v, sum = v;
  for (var k = 1; k < 9; k++) {
    term *= -v * v / ((2 * k) * (2 * k + 1));
    sum += term;
  }
  return sum;
}

void main() {
  testWidgets('activity page pictures', (t) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ActivityRepository(db);
    final id = (await t.runAsync(() => seedLoop(repo)))!;
    await shootAll(
      t,
      'activity',
      () => ProviderScope(
        overrides: [repositoryProvider.overrideWithValue(repo)],
        child: ActivityScreen(id: id),
      ),
      height: 2300,
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await t.pumpAndSettle();
      },
    );
  });

  testWidgets('third time on the same loop: medals and the route compared', (t) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ActivityRepository(db);
    final id = (await t.runAsync(() async {
      final id = await seedLoop(repo);
      final a = (await repo.byId(id))!, pts = await repo.points(id);
      for (final (n, slow) in [1.06, 0.98].indexed) {
        final t0 = pts.first.timeMs - (n + 1) * 7 * 86400000;
        await repo.importTrack(GpxTrack('Lake loop', a.sport, [
          for (final p in pts) TrackPoint(timeMs: t0 + ((p.timeMs - pts.first.timeMs) * slow).round(), lat: p.lat, lng: p.lng, altitude: p.altitude, accuracy: 4),
        ]));
      }
      // Before any page is open: a list the page also watches would wait for the test's fake time.
      await repo.addShoe('Blue road pair', 700000);
      await repo.addShoe('Old trail pair', 15000);
      final old = (await repo.watchShoes().first).firstWhere((s) => s.name.startsWith('Old')).id;
      for (final a in await repo.watchHistory().first) {
        await repo.setShoe(a.id, old);
      }
      return id;
    }))!;
    Future<void> load(WidgetTester t) async {
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
        await t.pumpAndSettle();
      }
    }

    Widget app(Widget home) => ProviderScope(key: UniqueKey(), overrides: [repositoryProvider.overrideWithValue(repo)], child: home);
    await shootAll(t, 'again', () => app(ActivityScreen(id: id)), height: 2900, before: (t) async {
      await load(t);
      expect(find.text('This route'), findsOneWidget);
      expect(find.textContaining('2nd fastest'), findsWidgets);
    });
    await shootAll(t, 'routes', () => app(const RoutesScreen()), before: load);
    await shootAll(t, 'shoes', () => app(const ShoesScreen()), before: load);
    final detail = ActivityDetail((await t.runAsync(() async => (await repo.byId(id))!))!, buildSeries(filterTrack((await t.runAsync(() => repo.points(id)))!, Sport.run)), const []);
    await shootAll(t, 'share', () => app(ShareScreen(detail: detail)), before: (t) async => t.pumpAndSettle());
  });
}
