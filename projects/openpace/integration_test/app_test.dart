import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/main.dart';
import 'package:openpace/ui/data_io.dart';
import 'package:openpace/ui/providers.dart';

/// The share sheet and the file picker belong to Android, so they are the only stand-ins here.
/// GPS, permissions, database, voice and settings are the real ones. tool/e2e.sh moves the phone.
class Files implements DataIo {
  String? shared;
  Uint8List? picture;
  @override
  Future<void> sharePicture(String fileName, Uint8List png) async => picture = png;
  @override
  Future<void> shareGpx(String fileName, String gpx) async => shared = gpx;
  @override
  Future<List<String>> pickGpx() async => [shared!];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('from the first launch to a saved run and back in from a file', (t) async {
    final files = Files();
    Future<void> launch() async {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(ProviderScope(overrides: [dataIoProvider.overrideWithValue(files)], child: const OpenPaceApp()));
    }

    Future<void> see(Finder f, {int seconds = 20}) async {
      final end = DateTime.now().add(Duration(seconds: seconds));
      while (f.evaluate().isEmpty) {
        if (DateTime.now().isAfter(end)) {
          final words = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toList();
          fail('Not on the screen after $seconds s: $f. On the screen: $words');
        }
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.pump(const Duration(milliseconds: 600)); // page changes finish
    }

    Future<void> tap(Finder f) async {
      await see(f);
      await t.tap(f.first);
      await t.pump(const Duration(milliseconds: 600));
    }

    // First launch.
    await launch();
    await see(find.text('See every route you take'));
    await tap(find.text('Next'));
    await tap(find.text('Next'));
    await tap(find.text('Get started'));
    await tap(find.text('20 km'));
    await t.ensureVisible(find.text('Allow location'));
    await tap(find.text('Allow location'));
    await see(find.text('Location is allowed'));
    await tap(find.text('Open my log'));
    await see(find.text('No activities yet'));

    // Shoes, so the run has a pair to count on.
    await tap(find.byTooltip('Settings'));
    await tap(find.text('Your shoes'));
    await tap(find.text('Add shoes'));
    await see(find.byType(TextField));
    await t.enterText(find.byType(TextField).first, 'Blue pair');
    await tap(find.text('Save shoes'));
    await see(find.text('Blue pair'));
    await tap(find.byType(BackButton));
    await tap(find.byType(BackButton));

    // Record while the phone really moves, with intervals.
    await tap(find.byTooltip('Record'));
    await tap(find.text('Intervals'));
    await tap(find.text('Use these intervals'));
    await see(find.text('6 × 1:00 fast, 1:00 easy'));
    await t.ensureVisible(find.text('Start'));
    await tap(find.text('Start'));
    await see(find.text('Warm up'));
    await see(find.text('Finish'));
    double metres() {
      for (final e in find.byType(Text).evaluate()) {
        final m = RegExp(r'^([\d.]+) (k?m)$').firstMatch((e.widget as Text).data ?? '');
        if (m != null) return double.parse(m[1]!) * (m[2] == 'km' ? 1000 : 1);
      }
      return 0;
    }

    final end = DateTime.now().add(const Duration(seconds: 120));
    while (metres() < 100) {
      if (DateTime.now().isAfter(end)) fail('The phone moved, but only ${metres()} m were counted');
      await t.pump(const Duration(milliseconds: 500));
    }

    // Leave and come back by the strip, pause, go on.
    await tap(find.byType(BackButton));
    await tap(find.text('Open'));
    await tap(find.text('Pause'));
    final held = metres();
    await t.pump(const Duration(seconds: 5));
    expect(metres(), held, reason: 'nothing is counted while paused');
    await tap(find.text('Resume'));
    await see(find.text('Pause'));

    // Finish leads to the page of this run.
    final g = await t.startGesture(t.getCenter(find.text('Finish')));
    for (var i = 0; i < 16; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await tap(find.text('Save'));
    await see(find.byTooltip('Share'));
    expect(find.text('No route was recorded for this activity.'), findsNothing);
    await tap(find.text('See it on a street map'));
    await tap(find.text('Load map'));
    final loaded = DateTime.now().add(const Duration(seconds: 90));
    while (find.byType(LinearProgressIndicator).evaluate().isNotEmpty && DateTime.now().isBefore(loaded)) {
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(find.textContaining('did not load'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing, reason: 'the map never finished drawing');
    await t.pump(const Duration(seconds: 10)); // time for a photo of it
    await tap(find.byType(BackButton));
    await tap(find.byTooltip('Share'));
    await t.ensureVisible(find.text('Share picture'));
    await tap(find.text('Share picture'));
    await see(find.text('Picture ready'));
    expect(files.picture!.length, greaterThan(10000));
    await tap(find.byType(BackButton));
    await tap(find.byType(BackButton));
    await see(find.text('This week'));
    await tap(find.text('Progress'));
    await see(find.text('Personal bests'));
    await tap(find.text('See all your routes'));
    await see(find.text('1 route'));
    await tap(find.byType(BackButton));
    await tap(find.text('Log'));

    // Take the data out, delete the run, bring it back from the file.
    await tap(find.byTooltip('Settings'));
    await tap(find.text('Your shoes'));
    await see(find.textContaining(RegExp(r'^[1-9]\d* m of 700')));
    await tap(find.byType(BackButton));
    await tap(find.text('Export all activities'));
    expect(RegExp('<trkpt').allMatches(files.shared ?? '').length, greaterThan(10));
    await tap(find.byType(BackButton));
    await tap(find.textContaining(RegExp(r'^(Morning|Afternoon|Evening|Night|Lunch)', caseSensitive: false)));
    await tap(find.byTooltip('More'));
    await tap(find.text('Delete'));
    await see(find.text('No activities yet'));
    await tap(find.byTooltip('Settings'));
    await tap(find.text('Import GPX files'));
    await see(find.text('Added 1 activity.'));
    await tap(find.text('Miles'));
    await tap(find.byType(BackButton));
    await see(find.text('This week'));

    // A new launch goes straight to the log, in miles, with the run still there.
    await launch();
    await see(find.text('This week'));
    expect(find.text('See every route you take'), findsNothing);
    await see(find.textContaining(' mi'));
    await see(find.textContaining(RegExp(r'^\d+%$'))); // the goal chosen at set-up
  }, timeout: const Timeout(Duration(minutes: 8)));
}
