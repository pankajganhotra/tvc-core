import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../domain/track_point.dart';

/// serviceRestored is an event, not a problem: location services came back
/// on, so the consumer must re-subscribe to positions().
enum LocationProblem { permissionRevoked, serviceDisabled, serviceRestored }

abstract class LocationSource {
  Stream<TrackPoint> positions();
  Stream<LocationProblem> problems();
}

class GeolocatorLocationSource implements LocationSource {
  final _problems = StreamController<LocationProblem>.broadcast();

  static final AndroidSettings settings = AndroidSettings(
    accuracy: LocationAccuracy.best,
    distanceFilter: 0,
    intervalDuration: const Duration(seconds: 1),
    foregroundNotificationConfig: const ForegroundNotificationConfig(
      notificationTitle: 'Recording activity',
      notificationText: 'OpenPace is tracking your workout',
      enableWakeLock: true,
    ),
  );

  @override
  Stream<TrackPoint> positions() {
    return Geolocator.getPositionStream(locationSettings: settings)
        .transform(
          StreamTransformer<Position, Position>.fromHandlers(
            handleError: (e, st, sink) {
              if (e is PermissionDeniedException) {
                _problems.add(LocationProblem.permissionRevoked);
              } else if (e is LocationServiceDisabledException) {
                _problems.add(LocationProblem.serviceDisabled);
              } else {
                sink.addError(e, st);
              }
            },
          ),
        )
        .map(
          (p) => TrackPoint(
            timeMs: p.timestamp.toUtc().millisecondsSinceEpoch,
            lat: p.latitude,
            lng: p.longitude,
            altitude: p.altitude,
            accuracy: p.accuracy,
            speed: p.speed >= 0 ? p.speed : null,
          ),
        );
  }

  @override
  Stream<LocationProblem> problems() {
    final status = Geolocator.getServiceStatusStream().map(
      (s) => s == ServiceStatus.disabled
          ? LocationProblem.serviceDisabled
          : LocationProblem.serviceRestored,
    );
    return _merge(status, _problems.stream);
  }

  Stream<T> _merge<T>(Stream<T> a, Stream<T> b) {
    late StreamController<T> c;
    StreamSubscription<T>? sa, sb;
    c = StreamController<T>(
      onListen: () {
        sa = a.listen(c.add, onError: c.addError);
        sb = b.listen(c.add, onError: c.addError);
      },
      onCancel: () async {
        await sa?.cancel();
        await sb?.cancel();
      },
    );
    return c.stream;
  }
}
