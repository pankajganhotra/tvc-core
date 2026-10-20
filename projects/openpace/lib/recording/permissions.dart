import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

enum PermissionOutcome { granted, denied, permanentlyDenied, serviceOff }

/// Seam over permission_handler/geolocator so the gate is testable.
abstract class PermissionHandlerApi {
  Future<bool> isLocationServiceEnabled();
  Future<PermissionOutcome> requestFineLocation();
  Future<PermissionOutcome> requestNotification();
}

class PermissionHandlerPlugin implements PermissionHandlerApi {
  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<PermissionOutcome> requestFineLocation() async =>
      _map(await Permission.location.request());

  /// No-op grant below API 33 (permission_handler reports granted there).
  @override
  Future<PermissionOutcome> requestNotification() async =>
      _map(await Permission.notification.request());

  PermissionOutcome _map(PermissionStatus s) {
    if (s.isGranted || s.isLimited) return PermissionOutcome.granted;
    if (s.isPermanentlyDenied) return PermissionOutcome.permanentlyDenied;
    return PermissionOutcome.denied;
  }
}

class LocationPermissionGate {
  final PermissionHandlerApi _api;
  LocationPermissionGate([PermissionHandlerApi? api])
      : _api = api ?? PermissionHandlerPlugin();

  Future<PermissionOutcome> ensure() async {
    final loc = await _api.requestFineLocation();
    if (loc != PermissionOutcome.granted) return loc;
    if (!await _api.isLocationServiceEnabled()) {
      return PermissionOutcome.serviceOff;
    }
    // Notification is needed for the foreground-service notification to be
    // visible (API 33+); the service still runs if it is denied.
    await _api.requestNotification();
    return PermissionOutcome.granted;
  }
}
