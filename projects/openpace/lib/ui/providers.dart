import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../data/activity_repository.dart';
import '../data/db.dart';
import '../domain/series.dart';
import '../domain/splits.dart';
import '../domain/track_filter.dart';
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
      final a = await repo.byId(id);
      if (a == null) return null;
      final pts = filterTrack(await repo.points(id), a.sport);
      return ActivityDetail(a, buildSeries(pts), computeSplits(pts));
    });
