import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/ui/first_run.dart';
import 'package:openpace/ui/home_shell.dart';
import 'package:openpace/ui/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

import '../ui/record_screen_test.dart' show FakeRecorder, FakeRepo;
import 'shot.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // Real files have to load, then the animation runs to its end.
  Future<void> play(WidgetTester t) async {
    await t.pumpAndSettle();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pumpAndSettle();
  }

  for (var page = 0; page < openPacePages.length; page++) {
    testWidgets('onboarding page $page', (t) async {
      await shootAll(
        t,
        'welcome-${page + 1}',
        () => TvcOnboardingGate(key: UniqueKey(), pages: openPacePages, child: const SizedBox()),
        before: (t) async {
          await play(t);
          for (var i = 0; i < page; i++) {
            await t.tap(find.text('Next'));
            await play(t);
          }
        },
      );
    });
  }

  testWidgets('set-up', (t) async {
    await shootAll(t, 'setup', () => ProviderScope(child: SetupScreen(onDone: () {})), before: (t) async => t.pumpAndSettle());
  });

  testWidgets('empty log with the bottom bar', (t) async {
    await shootAll(
      t,
      'empty',
      () => ProviderScope(
        overrides: [
          historyProvider.overrideWith((ref) => Stream.value(const [])),
          recorderProvider.overrideWith((ref) => FakeRecorder()),
          repositoryProvider.overrideWithValue(FakeRepo()),
        ],
        child: const HomeShell(),
      ),
      before: play,
    );
  });
}
