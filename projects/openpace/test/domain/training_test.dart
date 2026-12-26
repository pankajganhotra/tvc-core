import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/matched.dart';
import 'package:openpace/domain/records.dart';
import 'package:openpace/domain/series.dart';
import 'package:openpace/domain/stats.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/domain/workout.dart';
import 'package:openpace/ui/routes_screen.dart';

/// [n] samples 50 m apart going north, moved [east] degrees.
List<SeriesPoint> north(int n, {double east = 0, bool back = false}) => [
  for (var i = 0; i < n; i++)
    SeriesPoint(distance: i * 50, seconds: i * 15, speedMps: 3.3, altitude: null, lat: 12.9 + (back ? n - 1 - i : i) * 0.00045, lng: 77.6 + east),
];

void main() {
  test('medals: ranked against others, none when nobody else went that far', () {
    final m = medalsOf({400: 90, 1000: 240, 5000: 1500}, [
      {400: 80, 1000: 250},
      {400: 85, 1000: 260},
      {400: 88},
    ]);
    expect(m.map((x) => (x.distance, x.rank)), [(1000, 1)]);
    expect(medalsOf({400: 86}, [{400: 80.0}, {400: 85.0}]).single.rank, 3);
    expect(medalsOf({400: 90}, const []), isEmpty);
  });

  test('same route: near is the same; elsewhere, or the other way round, is not', () {
    expect(sameRoute(north(40), north(41, east: 0.0003)), isTrue);
    expect(sameRoute(north(40), north(40, east: 0.002)), isFalse);
    expect(sameRoute(north(40), north(40, back: true)), isFalse);
    expect(sameRoute(north(40), const []), isFalse);
  });

  test('hidden ends lose 200 m each, short tracks a quarter', () {
    final long = hideEnds(north(41));
    expect((long.first.distance, long.last.distance), (200, 1800));
    final short = hideEnds(north(9));
    expect((short.first.distance, short.last.distance), (100, 300));
  });

  test('areas: near starts together, the biggest first', () {
    final a = areasOf([north(5, east: 3), north(5), north(5, east: 0.01), const []]);
    expect(a.map((g) => g.length), [2, 1]);
  });

  test('month days use local time and only that month', () {
    ActivitySummary on(int m, int d) => ActivitySummary(id: '$m-$d', sport: Sport.run, startedAt: DateTime(2026, m, d, 23, 30).toUtc());
    final x = monthDays([on(2, 28), on(2, 28), on(3, 1)], 2026, 2);
    expect(x.keys, [28]);
    expect(x[28], hasLength(2));
  });

  group('intervals', () {
    const w = Workout(warmUp: 60, rounds: 2, fast: 30, easy: 20);
    test('steps by the clock', () {
      String at(int s) {
        final x = stepAt(w, s);
        return '${x.kind.name} ${x.round} ${x.left}';
      }

      expect([0, 59, 60, 89, 90, 110, 159, 160].map(at), [
        'warmUp 0 60', 'warmUp 0 1', 'fast 1 30', 'fast 1 1', 'easy 1 20', 'fast 2 30', 'easy 2 1', 'done 2 0', //
      ]);
    });
    test('one cue for each step, at its first second', () {
      final said = [for (var s = 0; s <= w.total + 5; s++) if (cue(w, s) case final c?) (s, c.split('.').first)];
      expect(said, [(0, 'Warm up'), (60, 'Fast'), (90, 'Easy'), (110, 'Fast'), (140, 'Easy'), (160, 'Intervals done')]);
      expect(cue(const Workout(warmUp: 0), 0), startsWith('Fast. Round 1 of 6'));
    });
    test('kept and read back; broken text is refused', () {
      expect(Workout.read(w.save)!.save, w.save);
      for (final bad in [null, '', '1,2,3', '60,0,30,20', '60,2,x,20', '-1,2,30,20']) {
        expect(Workout.read(bad), isNull, reason: '$bad');
      }
    });
  });
}
