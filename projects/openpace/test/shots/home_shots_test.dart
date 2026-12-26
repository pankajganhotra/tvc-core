import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/data/db.dart';
import 'package:openpace/domain/series.dart';
import 'package:openpace/domain/track_filter.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/history_screen.dart';
import 'package:openpace/ui/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shot.dart';

Future<void> seed(ActivityRepository repo, DateTime now) async {
  // 30 runs over 12 weeks, some days back to back so the streak shows.
  const titles = ['Morning run', 'Easy loop', 'Tempo', 'Long run', 'Park run'];
  for (var n = 0; n < 30; n++) {
    final day = n < 3 ? n : 3 + (n - 3) * 3;
    final started = DateTime(now.year, now.month, now.day - day, 7).toUtc();
    final id = await repo.start(Sport.run, started);
    var t = started.millisecondsSinceEpoch;
    final len = 40 + (n * 7) % 60;
    for (var i = 0; i < len; i++) {
      final a = i / len * 6.283;
      await repo.appendPoint(
        id,
        TrackPoint(
          timeMs: t,
          lat: 12.9 + 0.004 * (n % 4 + 1) * _s(a),
          lng: 77.6 + 0.005 * (1 - _s(a + 1.57)),
          accuracy: 4,
        ),
      );
      t += 30000;
    }
    await repo.finish(id, title: titles[n % titles.length]);
  }
}

double _s(double x) {
  var v = x % 6.283185307179586;
  if (v > 3.14159265) v -= 6.283185307179586;
  var term = v, sum = v;
  for (var k = 1; k < 9; k++) {
    term *= -v * v / ((2 * k) * (2 * k + 1));
    sum += term;
  }
  return sum;
}

void main() {
  testWidgets('home pictures', (t) async {
    SharedPreferences.setMockInitialValues({'weekly_goal_m': 25000.0});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ActivityRepository(db);
    final now = DateTime.now();
    final items = (await t.runAsync(() async {
      await seed(repo, now);
      return repo.watchHistory().first;
    }))!;
    final thumbs = <String, List<SeriesPoint>>{
      for (final a in items)
        a.id: buildSeries(
          filterTrack((await t.runAsync(() => repo.points(a.id)))!, a.sport),
          maxPoints: 48,
        ),
    };
    await shootAll(
      t,
      'home',
      () => ProviderScope(
        overrides: [
          historyProvider.overrideWith((ref) => Stream.value(items)),
          thumbProvider.overrideWith((ref, id) async => thumbs[id] ?? const []),
        ],
        child: HistoryScreen(clock: () => now),
      ),
      height: 1500,
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pumpAndSettle();
      },
    );
  });
}
