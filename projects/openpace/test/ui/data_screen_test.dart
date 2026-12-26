import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/data/db.dart';
import 'package:openpace/domain/format.dart';
import 'package:openpace/domain/gpx.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/data_io.dart';
import 'package:openpace/ui/data_screen.dart';
import 'package:openpace/ui/palette.dart';
import 'package:openpace/ui/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

class FakeIo implements DataIo {
  String? name, body;
  List<String> files = [];
  @override
  Future<void> shareGpx(String n, String g) async {
    name = n;
    body = g;
  }

  @override
  Future<List<String>> pickGpx() async => files;
}

void main() {
  tearDown(() => units = Units.km);

  Future<void> real(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('units switch, import and export', (t) async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ActivityRepository(db);
    final io = FakeIo();
    final track = GpxTrack('Park', Sport.run, [
      for (var i = 0; i < 12; i++)
        TrackPoint(
          timeMs: 1760000000000 + i * 5000,
          lat: 12.9 + i * 0.0003,
          lng: 77.6,
          accuracy: 4,
        ),
    ]);
    io.files = [toGpx([track])];
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          dataIoProvider.overrideWithValue(io),
        ],
        child: MaterialApp(
          theme: tvcTheme(openPaceLight),
          home: const DataScreen(),
        ),
      ),
    );
    await t.tap(find.text('Miles'));
    await t.pump();
    expect(units, Units.mi);

    await t.tap(find.text('Import GPX files'));
    await real(t);
    expect(find.text('Added 1 activity.'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.tap(find.text('Import GPX files'));
    await real(t);
    expect(find.textContaining('Already on this phone'), findsOneWidget);

    await t.pump(const Duration(seconds: 5));
    await t.tap(find.text('Export all activities'));
    await real(t);
    expect(io.name, 'openpace-all.gpx');
    expect(io.body, contains('<name>Park</name>'));
  });
}
