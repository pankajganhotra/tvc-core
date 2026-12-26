import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../data/activity_repository.dart';
import '../data/db.dart';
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
