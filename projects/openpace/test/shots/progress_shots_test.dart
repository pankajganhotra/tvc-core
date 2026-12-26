import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/records.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/ui/progress_screen.dart';
import 'package:openpace/ui/providers.dart';

import 'shot.dart';

void main() {
  testWidgets('progress pictures', (t) async {
    final now = DateTime(2026, 10, 20, 12);
    final items = [
      for (var i = 0; i < 40; i++)
        ActivitySummary(
          id: 'a$i',
          sport: Sport.run,
          startedAt: DateTime(2026, 1 + i % 10, 3 + i % 20, 7).toUtc(),
          distanceMeters: 4000 + (i * 370) % 9000,
          movingSeconds: 1500 + i * 40,
        ),
      ActivitySummary(
        id: 'old',
        sport: Sport.run,
        startedAt: DateTime(2025, 5, 3, 7).toUtc(),
        distanceMeters: 21000,
        movingSeconds: 7600,
      ),
    ];
    await shootAll(
      t,
      'progress',
      () => ProviderScope(
        overrides: [
          historyProvider.overrideWith((ref) => Stream.value(items)),
          recordsProvider.overrideWith(
            (ref) async => {
              Sport.run: const SportRecords({
                400: 88,
                1000: 236,
                1609.344: 391,
                5000: 1262,
                10000: 2650,
                21097.5: 6050,
              }, 21000, 312),
            },
          ),
        ],
        child: ProgressScreen(clock: () => now),
      ),
      height: 1400,
      before: (t) async => t.pumpAndSettle(),
    );
  });
}
