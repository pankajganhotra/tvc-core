import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/format.dart';
import 'package:openpace/domain/gpx.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/data_io.dart';
import 'package:openpace/ui/data_screen.dart';
import 'package:openpace/ui/palette.dart';
import 'package:openpace/ui/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

class FakeRepo implements ActivityRepository {
  final seen = <int>{};
  @override
  Future<String?> importTrack(GpxTrack t) async =>
      seen.add(t.points.first.timeMs) ? 'id' : null;

  @override
  Future<List<TrackPoint>> points(String id) async => [
    for (var i = 0; i < 12; i++)
      TrackPoint(
        timeMs: 1760000000000 + i * 5000,
        lat: 12.9 + i * 0.0003,
        lng: 77.6,
        accuracy: 4,
      ),
  ];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeIo implements DataIo {
  Uint8List? picture;
  @override
  Future<void> sharePicture(String n, Uint8List png) async => picture = png;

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

  testWidgets('units switch, import and export', (t) async {
    SharedPreferences.setMockInitialValues({});
    final repo = FakeRepo();
    final saved = ActivitySummary(
      id: 'x',
      sport: Sport.run,
      startedAt: DateTime.utc(2026, 1, 1),
      title: 'Park',
      distanceMeters: 800,
    );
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
          historyProvider.overrideWith((ref) => Stream.value([saved])),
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
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Added 1 activity.'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.tap(find.text('Import GPX files'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Already on this phone'), findsOneWidget);

    await t.pump(const Duration(seconds: 5));
    await t.tap(find.text('Export all activities'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(
      io.name,
      'openpace-all.gpx',
      reason: t.widgetList<Text>(find.byType(Text)).map((e) => e.data).join(' | '),
    );
    expect(io.body, contains('<name>Park</name>'));
  });
}
