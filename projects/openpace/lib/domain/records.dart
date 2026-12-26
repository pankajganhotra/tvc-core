import 'dart:math' as math;

import '../data/activity_repository.dart';
import 'geo.dart';
import 'track_point.dart';

/// Distances we keep a best time for, in metres.
const recordDistances = <double>[
  400,
  1000,
  1609.344,
  5000,
  10000,
  21097.5,
  42195,
];

String recordLabel(double m) => switch (m) {
  400 => '400 m',
  1000 => '1 km',
  1609.344 => '1 mile',
  5000 => '5 km',
  10000 => '10 km',
  21097.5 => 'Half marathon',
  _ => 'Marathon',
};

/// Fastest time in seconds to cover [target] metres inside one track, or null
/// if the track is shorter. A sliding window runs over moving distance and
/// moving time; gaps over [gapSeconds] (pauses) add neither, as in `computeStats`.
double? bestEffort(
  List<TrackPoint> pts,
  double target, {
  int gapSeconds = 30,
}) {
  if (pts.length < 2) return null;
  final dist = <double>[0], time = <double>[0];
  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final dt = b.timeMs - a.timeMs;
    var d = 0.0, t = 0.0;
    if (dt > 0 && dt <= gapSeconds * 1000) {
      d = haversineMeters(a.lat, a.lng, b.lat, b.lng);
      t = dt / 1000;
    }
    dist.add(dist.last + d);
    time.add(time.last + t);
  }
  if (dist.last < target) return null;
  double? best;
  var lo = 0; // window start sits in segment lo..lo+1
  for (var j = 1; j < dist.length; j++) {
    final from = dist[j] - target;
    if (from < 0) continue;
    while (lo + 1 < j && dist[lo + 1] <= from) {
      lo++;
    }
    final span = dist[lo + 1] - dist[lo];
    final f = span <= 0 ? 0.0 : (from - dist[lo]) / span;
    final tStart = time[lo] + f * (time[lo + 1] - time[lo]);
    final secs = time[j] - tStart;
    if (best == null || secs < best) best = secs;
  }
  return best;
}

class SportRecords {
  /// Best time in seconds per entry of [recordDistances].
  final Map<double, double> best;
  final double longestMeters;
  final double highestClimbMeters;
  const SportRecords(this.best, this.longestMeters, this.highestClimbMeters);
}

/// Best time in seconds for each of [recordDistances] this track is long enough for.
Map<double, double> effortsOf(List<TrackPoint> filtered) => {
  for (final d in recordDistances) d: ?bestEffort(filtered, d),
};

class Medal {
  final double distance;
  final double seconds;

  /// 1, 2 or 3 among every activity of the same sport.
  final int rank;
  const Medal(this.distance, this.seconds, this.rank);
}

/// Where this activity stands among [others] of its sport. A distance nobody else has covered
/// gives no medal: being first of one says nothing.
List<Medal> medalsOf(
  Map<double, double> mine,
  Iterable<Map<double, double>> others,
) {
  final out = <Medal>[];
  for (final MapEntry(key: d, value: t) in mine.entries) {
    final times = [for (final o in others) ?o[d]];
    final rank = 1 + times.where((x) => x < t).length;
    if (times.isNotEmpty && rank <= 3) out.add(Medal(d, t, rank));
  }
  return out;
}

/// Folds one finished activity into the running records for its sport.
SportRecords foldRecords(
  SportRecords? prev,
  ActivitySummary a,
  Map<double, double> efforts,
) {
  final best = {...?prev?.best};
  for (final MapEntry(key: d, value: t) in efforts.entries) {
    if (best[d] == null || t < best[d]!) best[d] = t;
  }
  return SportRecords(
    best,
    math.max(a.distanceMeters, prev?.longestMeters ?? 0),
    math.max(a.elevationGainMeters, prev?.highestClimbMeters ?? 0),
  );
}

class PeriodTotals {
  final double distanceMeters;
  final int movingSeconds;
  final int count;
  const PeriodTotals(this.distanceMeters, this.movingSeconds, this.count);
}

/// Totals per calendar month of [year] (index 0 = January), local time.
List<PeriodTotals> monthTotals(List<ActivitySummary> items, int year) {
  final d = List.filled(12, 0.0), s = List.filled(12, 0), n = List.filled(12, 0);
  for (final a in items) {
    final t = a.startedAt.toLocal();
    if (t.year != year) continue;
    d[t.month - 1] += a.distanceMeters;
    s[t.month - 1] += a.movingSeconds;
    n[t.month - 1]++;
  }
  return [for (var i = 0; i < 12; i++) PeriodTotals(d[i], s[i], n[i])];
}

/// Totals per calendar year, newest first.
Map<int, PeriodTotals> yearTotals(List<ActivitySummary> items) {
  final out = <int, PeriodTotals>{};
  for (final a in items) {
    final y = a.startedAt.toLocal().year;
    final p = out[y] ?? const PeriodTotals(0, 0, 0);
    out[y] = PeriodTotals(
      p.distanceMeters + a.distanceMeters,
      p.movingSeconds + a.movingSeconds,
      p.count + 1,
    );
  }
  final years = out.keys.toList()..sort((a, b) => b.compareTo(a));
  return {for (final y in years) y: out[y]!};
}
