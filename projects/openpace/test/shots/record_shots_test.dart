import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/domain/track_stats.dart';
import 'package:openpace/recording/recorder.dart';
import 'package:openpace/ui/providers.dart';
import 'package:openpace/ui/record_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ui/record_screen_test.dart'
    show FakeAnnouncer, FakeAwake, FakeRecorder, FakeRepo;
import 'shot.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> shoot(
    WidgetTester t,
    String name,
    void Function(FakeRecorder) setup,
  ) async {
    final rec = FakeRecorder();
    setup(rec);
    await shootAll(
      t,
      name,
      () => ProviderScope(
        overrides: [
          recorderProvider.overrideWith((ref) => rec),
          repositoryProvider.overrideWithValue(FakeRepo()),
          countdownProvider.overrideWithValue(0),
          announcerProvider.overrideWithValue(FakeAnnouncer()),
          screenAwakeProvider.overrideWithValue(FakeAwake()),
        ],
        child: const RecordScreen(),
      ),
      before: (t) async => t.pump(const Duration(milliseconds: 300)),
    );
  }

  testWidgets('record idle pictures', (t) async {
    await shoot(t, 'record-idle', (_) {});
  });

  testWidgets('record running pictures', (t) async {
    await shoot(t, 'record-running', (rec) {
      rec.points = [
        for (var i = 0; i < 90; i++)
          TrackPoint(
            timeMs: i * 4000,
            lat: 12.9 + 0.004 * math.sin(i / 90 * 5.2),
            lng: 77.6 + 0.005 * (1 - math.cos(i / 90 * 5.2)),
            accuracy: 4,
          ),
      ];
      rec.sport = Sport.run;
      rec.set(
        RecorderState.recording,
        live: const TrackStats(
          distanceMeters: 5320,
          movingSeconds: 1710,
          elapsedSeconds: 1735,
          elevationGainMeters: 22,
          avgSpeedMps: 5320 / 1710,
          maxSpeedMps: 4.2,
        ),
      );
    });
  });
}
