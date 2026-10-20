import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/recording/permissions.dart';

class FakeHandler implements PermissionHandlerApi {
  bool serviceOn;
  PermissionOutcome location;
  PermissionOutcome notification;
  final calls = <String>[];
  FakeHandler({
    this.serviceOn = true,
    this.location = PermissionOutcome.granted,
    this.notification = PermissionOutcome.granted,
  });
  @override
  Future<bool> isLocationServiceEnabled() async => serviceOn;
  @override
  Future<PermissionOutcome> requestFineLocation() async {
    calls.add('location');
    return location;
  }

  @override
  Future<PermissionOutcome> requestNotification() async {
    calls.add('notification');
    return notification;
  }
}

void main() {
  test('permanentlyDenied location', () async {
    final h = FakeHandler(location: PermissionOutcome.permanentlyDenied);
    expect(
      await LocationPermissionGate(h).ensure(),
      PermissionOutcome.permanentlyDenied,
    );
    expect(h.calls, ['location']);
  });

  test('service off', () async {
    final h = FakeHandler(serviceOn: false);
    expect(
      await LocationPermissionGate(h).ensure(),
      PermissionOutcome.serviceOff,
    );
  });

  test('granted requests location then notification', () async {
    final h = FakeHandler();
    expect(await LocationPermissionGate(h).ensure(), PermissionOutcome.granted);
    expect(h.calls, ['location', 'notification']);
  });

  test('denied location short-circuits', () async {
    final h = FakeHandler(location: PermissionOutcome.denied);
    expect(await LocationPermissionGate(h).ensure(), PermissionOutcome.denied);
    expect(h.calls, ['location']);
  });

  test('notification denial does not block recording', () async {
    final h = FakeHandler(notification: PermissionOutcome.denied);
    expect(await LocationPermissionGate(h).ensure(), PermissionOutcome.granted);
  });
}
