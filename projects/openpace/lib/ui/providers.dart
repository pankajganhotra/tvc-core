import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/activity_repository.dart';
import '../data/db.dart';
import '../domain/format.dart' as fmt;
import '../domain/matched.dart';
import '../domain/records.dart';
import '../domain/series.dart';
import '../domain/splits.dart';
import '../domain/track_filter.dart';
import '../recording/announce.dart';
import 'data_io.dart';
import '../recording/location_source.dart';
import '../recording/permissions.dart';
import '../recording/recorder.dart';

final repositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(AppDatabase()),
);

final historyProvider = StreamProvider<List<ActivitySummary>>(
  (ref) => ref.watch(repositoryProvider).watchHistory(),
);

final locationSourceProvider = Provider<LocationSource>(
  (ref) => GeolocatorLocationSource(),
);

/// A recording the phone cut short, so the home screen can offer to go on with it.
final unfinishedProvider = FutureProvider.autoDispose<ActivitySummary?>((ref) {
  ref.watch(historyProvider); // speaks up on every change to the activities
  return ref.watch(repositoryProvider).unfinished();
}, retry: (_, _) => null);

final permissionGateProvider = Provider<LocationPermissionGate>(
  (ref) => LocationPermissionGate(),
);

final recorderProvider = ChangeNotifierProvider<Recorder>(
  (ref) => Recorder(
    ref.watch(repositoryProvider),
    ref.watch(locationSourceProvider),
  ),
);

/// Everything the activity page draws, built once from the saved track.
class ActivityDetail {
  const ActivityDetail(this.summary, this.series, this.splits);
  final ActivitySummary summary;
  final List<SeriesPoint> series;
  final List<Split> splits;
}

final activityDetailProvider = FutureProvider.autoDispose
    .family<ActivityDetail?, String>((ref, id) async {
      final repo = ref.watch(repositoryProvider);
      ref.watch(unitsProvider);
      final a = await repo.byId(id);
      if (a == null) return null;
      final pts = filterTrack(await repo.points(id), a.sport);
      return ActivityDetail(
        a,
        buildSeries(pts),
        computeSplits(pts, splitMeters: fmt.unitMeters),
      );
    });

/// Weekly distance goal in metres; 0 = not set. Kept on the phone.
class GoalNotifier extends Notifier<double> {
  static const _key = 'weekly_goal_m';

  @override
  double build() {
    SharedPreferences.getInstance().then((p) {
      final v = p.getDouble(_key);
      if (v != null && v != state) state = v;
    });
    return 0;
  }

  Future<void> set(double metres) async {
    state = metres;
    final p = await SharedPreferences.getInstance();
    if (metres <= 0) {
      await p.remove(_key);
    } else {
      await p.setDouble(_key, metres);
    }
  }
}

final goalProvider = NotifierProvider<GoalNotifier, double>(GoalNotifier.new);

/// A short route for the small picture on a list row.
final thumbProvider = FutureProvider.autoDispose
    .family<List<SeriesPoint>, String>((ref, id) async {
      final repo = ref.watch(repositoryProvider);
      final a = await repo.byId(id);
      if (a == null) return const [];
      return buildSeries(
        filterTrack(await repo.points(id), a.sport),
        maxPoints: 48,
      );
    });

/// A true/false choice saved on the phone.
class BoolPref extends Notifier<bool> {
  BoolPref(this.key, this.initial);
  final String key;
  final bool initial;

  @override
  bool build() {
    SharedPreferences.getInstance().then((p) {
      final v = p.getBool(key);
      if (v != null && v != state) state = v;
    });
    return initial;
  }

  void set(bool v) {
    state = v;
    SharedPreferences.getInstance().then((p) => p.setBool(key, v));
  }
}

final voiceProvider = NotifierProvider<BoolPref, bool>(
  () => BoolPref('voice_updates', true),
);
final keepAwakeProvider = NotifierProvider<BoolPref, bool>(
  () => BoolPref('keep_awake', true),
);

final announcerProvider = Provider<Announcer>((ref) => TtsAnnouncer());
final screenAwakeProvider = Provider<ScreenAwake>((ref) => WakelockAwake());

/// Seconds of countdown before a recording starts (tests set 0).
final countdownProvider = Provider<int>((ref) => 3);

/// Personal bests per sport, worked out from every saved track.
final recordsProvider = FutureProvider.autoDispose<Map<Sport, SportRecords>>((
  ref,
) async {
  final items = await ref.watch(historyProvider.future);
  final efforts = await ref.watch(effortsProvider.future);
  final out = <Sport, SportRecords>{};
  for (final a in items) {
    out[a.sport] = foldRecords(out[a.sport], a, efforts[a.id] ?? const {});
  }
  return out;
});

/// Best times inside every activity, by its id. Worked out once per activity and sport.
final _effortCache = Provider<Map<(String, Sport), Map<double, double>>>((_) => {});
final effortsProvider = FutureProvider.autoDispose<Map<String, Map<double, double>>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  final cache = ref.watch(_effortCache);
  final items = await ref.watch(historyProvider.future);
  return {
    for (final a in items)
      a.id: cache[(a.id, a.sport)] ??= effortsOf(filterTrack(await repo.points(a.id), a.sport)),
  };
});

final medalsProvider = FutureProvider.autoDispose.family<List<Medal>, String>((ref, id) async {
  final items = await ref.watch(historyProvider.future);
  final efforts = await ref.watch(effortsProvider.future);
  final sport = items.where((a) => a.id == id).firstOrNull?.sport;
  return medalsOf(efforts[id] ?? const {}, [
    for (final a in items)
      if (a.id != id && a.sport == sport) efforts[a.id] ?? const {},
  ]);
});

/// Every time this route was done in the same sport, this one included, fastest first.
final sameRouteProvider = FutureProvider.autoDispose.family<List<ActivitySummary>, String>((ref, id) async {
  final items = await ref.watch(historyProvider.future);
  final me = items.where((a) => a.id == id).firstOrNull;
  if (me == null) return const [];
  final mine = await ref.watch(thumbProvider(id).future);
  final out = [me];
  for (final a in items) {
    if (a.id == id || a.sport != me.sport || (a.distanceMeters - me.distanceMeters).abs() > me.distanceMeters * 0.1) continue;
    if (sameRoute(mine, await ref.watch(thumbProvider(a.id).future))) out.add(a);
  }
  return out..sort((a, b) => a.movingSeconds.compareTo(b.movingSeconds));
});

final shoesProvider = StreamProvider<List<Shoe>>((ref) => ref.watch(repositoryProvider).watchShoes());

/// Kilometres or miles, across the whole app. Format helpers read `units`.
class UnitsNotifier extends Notifier<fmt.Units> {
  static const _key = 'units';

  @override
  fmt.Units build() {
    SharedPreferences.getInstance()
        .then((p) {
          final v = p.getString(_key);
          final u = v == 'mi' ? fmt.Units.mi : fmt.Units.km;
          if (u != state) set(u, save: false);
        })
        .catchError((_) {});
    return fmt.units;
  }

  Future<void> set(fmt.Units u, {bool save = true}) async {
    fmt.units = u;
    state = u;
    if (save) (await SharedPreferences.getInstance()).setString(_key, u.name);
  }
}

final unitsProvider = NotifierProvider<UnitsNotifier, fmt.Units>(
  UnitsNotifier.new,
);

final dataIoProvider = Provider<DataIo>((ref) => PlatformDataIo());
