import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:openpace/recording/announce.dart';
import 'package:openpace/ui/palette.dart';
import 'package:tvc_core/tvc_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/domain/track_stats.dart';
import 'package:openpace/recording/location_source.dart';
import 'package:openpace/recording/permissions.dart';
import 'package:openpace/recording/recorder.dart';
import 'package:openpace/ui/providers.dart';
import 'package:openpace/ui/record_screen.dart';

class FakeRecorder extends ChangeNotifier implements Recorder {
  RecorderState _state = RecorderState.idle;
  TrackStats _live = computeStats(const []);
  Sport? started;
  int pauses = 0, resumes = 0, resumeUnfinishedCalls = 0, stops = 0;
  bool stopThrows = false;
  Sport resumedSport = Sport.run;
  @override
  int failedWrites = 0;
  @override
  String? activityId = 'a1';
  @override
  LocationProblem? problem;
  @override
  Sport? sport;
  int discards = 0;

  @override
  RecorderState get state => _state;
  @override
  TrackStats get live => _live;
  @override
  List<TrackPoint> get livePoints => points;
  List<TrackPoint> points = const [];

  void set(RecorderState s, {TrackStats? live}) {
    _state = s;
    if (live != null) _live = live;
    notifyListeners();
  }

  @override
  Future<void> start(Sport sport) async {
    started = sport;
    this.sport = sport;
    set(RecorderState.recording);
  }

  @override
  Future<void> discard() async {
    discards++;
    sport = null;
    set(RecorderState.idle);
  }

  @override
  Future<void> resumeUnfinished() async {
    resumeUnfinishedCalls++;
    sport = resumedSport;
    set(RecorderState.recording);
  }

  @override
  void pause() {
    pauses++;
    set(RecorderState.paused);
  }

  @override
  void resume() {
    resumes++;
    set(RecorderState.recording);
  }

  @override
  Future<ActivitySummary> stop({String? title}) async {
    stops++;
    if (stopThrows) throw StateError('pending');
    set(RecorderState.idle);
    return ActivitySummary(
      id: 'a1',
      sport: Sport.run,
      startedAt: DateTime.utc(2026),
    );
  }

  @override
  Future<void> get settled => Future.value();

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeRepo implements ActivityRepository {
  ActivitySummary? unfinishedActivity;
  final deleted = <String>[];
  @override
  Future<ActivitySummary?> unfinished() async => unfinishedActivity;
  @override
  Future<void> delete(String id) async => deleted.add(id);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeApi implements PermissionHandlerApi {
  PermissionOutcome loc = PermissionOutcome.granted;
  int asks = 0;
  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<PermissionOutcome> requestFineLocation() async {
    asks++;
    return loc;
  }

  @override
  Future<PermissionOutcome> requestNotification() async =>
      PermissionOutcome.granted;
}

const stats = TrackStats(
  distanceMeters: 2500,
  movingSeconds: 750,
  elapsedSeconds: 765,
  elevationGainMeters: 0,
  avgSpeedMps: 2500 / 750,
  maxSpeedMps: 4,
);

class FakeAnnouncer implements Announcer {
  final said = <String>[];
  @override
  Future<void> speak(String text) async => said.add(text);
  @override
  Future<void> stop() async {}
}

class FakeAwake implements ScreenAwake {
  final calls = <bool>[];
  @override
  Future<void> set(bool on) async => calls.add(on);
}

/// Press and hold Finish until the fill completes.
Future<void> holdFinish(WidgetTester tester) async {
  final g = await tester.startGesture(tester.getCenter(find.text('Finish')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1300));
  await g.up();
  await tester.pump();
}

void main() {
  late FakeRecorder rec;
  late FakeRepo repo;
  late FakeApi api;
  late FakeAnnouncer ann;
  late FakeAwake awake;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recorderProvider.overrideWith((ref) => rec),
          repositoryProvider.overrideWithValue(repo),
          permissionGateProvider.overrideWithValue(LocationPermissionGate(api)),
          countdownProvider.overrideWithValue(0),
          announcerProvider.overrideWithValue(ann),
          screenAwakeProvider.overrideWithValue(awake),
        ],
        child: MaterialApp(
          theme: tvcTheme(openPaceLight),
          onGenerateRoute: (r) => MaterialPageRoute<void>(
            builder: (_) => Text('PAGE ${r.name}'),
          ),
          home: const RecordScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    rec = FakeRecorder();
    repo = FakeRepo();
    api = FakeApi();
    ann = FakeAnnouncer();
    awake = FakeAwake();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows sport chips and Start calls start(Sport.run)', (
    tester,
  ) async {
    await pump(tester);
    for (final s in ['Run', 'Ride', 'Walk', 'Hike']) {
      expect(find.text(s), findsOneWidget);
    }
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(rec.started, Sport.run);
  });

  testWidgets('selected sport is passed to start', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Hike'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(rec.started, Sport.hike);
  });

  testWidgets('denied permission blocks start with a message', (tester) async {
    api.loc = PermissionOutcome.denied;
    await pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(rec.started, isNull);
    expect(find.textContaining('permission is needed'), findsOneWidget);
  });

  testWidgets('permanently denied offers Open settings', (tester) async {
    api.loc = PermissionOutcome.permanentlyDenied;
    await pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(rec.started, isNull);
    expect(find.text('Open settings'), findsOneWidget);
  });

  testWidgets('service off shows message', (tester) async {
    api.loc = PermissionOutcome.serviceOff;
    await pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(rec.started, isNull);
    expect(find.textContaining('Location is turned off'), findsOneWidget);
  });

  testWidgets('recording shows time, distance, pace and split', (tester) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    expect(find.text('12:45'), findsOneWidget); // elapsed 765s
    expect(find.text('2.50 km'), findsOneWidget);
    expect(find.text('Pace'), findsOneWidget);
    expect(find.text('5:00 /km'), findsOneWidget);
    expect(find.text('Current km: 500 m · 2:30'), findsOneWidget);
  });

  testWidgets('ride shows speed instead of pace', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Ride'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    expect(find.text('Speed'), findsOneWidget);
    expect(find.text('12.0 km/h'), findsOneWidget);
    expect(find.text('Pace'), findsNothing);
  });

  testWidgets('Pause / Resume toggle', (tester) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(rec.pauses, 1);
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(rec.resumes, 1);
    expect(find.text('Pause'), findsOneWidget);
  });

  testWidgets('idle says why location is needed before asking', (tester) async {
    await pump(tester);
    expect(find.textContaining('uses your location'), findsOneWidget);
    expect(api.asks, 0);
  });

  testWidgets('tapping Finish does nothing, holding it does', (tester) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('Save activity?'), findsNothing);
    await holdFinish(tester);
    await tester.pumpAndSettle();
    expect(find.text('Save activity?'), findsOneWidget);
  });

  testWidgets('lock hides the controls until held to unlock', (tester) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    await tester.tap(find.byTooltip('Lock screen'));
    await tester.pump();
    expect(find.text('Finish'), findsNothing);
    expect(find.text('Pause'), findsNothing);
    final g = await tester.startGesture(
      tester.getCenter(find.text('Hold to unlock')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));
    await g.up();
    await tester.pump();
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('speaks at each km and stays quiet when turned off', (
    tester,
  ) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: _statsAt(0, 0));
    await tester.pump();
    rec.set(RecorderState.recording, live: _statsAt(1010, 330));
    await tester.pump();
    expect(ann.said, hasLength(1));
    expect(ann.said.single, startsWith('1 kilometre.'));
    rec.set(RecorderState.recording, live: _statsAt(1500, 500));
    await tester.pump();
    expect(ann.said, hasLength(1));
    // Voice off: the 2 km mark stays silent.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(RecordScreen)),
    );
    container.read(voiceProvider.notifier).set(false);
    rec.set(RecorderState.recording, live: _statsAt(2010, 660));
    await tester.pump();
    expect(ann.said, hasLength(1));
  });

  testWidgets('keeps the screen on while recording', (tester) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    expect(awake.calls.last, isTrue);
    rec.set(RecorderState.idle);
    await tester.pump();
    expect(awake.calls.last, isFalse);
  });

  testWidgets('Finish asks Save activity? and Save stops', (tester) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    await holdFinish(tester);
    await tester.pumpAndSettle();
    expect(find.text('Save activity?'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(rec.stops, 1);
    expect(repo.deleted, isEmpty);
    expect(find.text('PAGE /activity/a1'), findsOneWidget);
  });

  testWidgets('Finish then Discard discards and returns to idle', (
    tester,
  ) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    await holdFinish(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(rec.discards, 1);
    expect(rec.state, RecorderState.idle);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('stop failure shows snackbar and stays recording', (
    tester,
  ) async {
    await pump(tester);
    rec.set(RecorderState.recording, live: stats);
    rec.stopThrows = true;
    await tester.pump();
    await holdFinish(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text("Couldn't save all points yet — try again"),
      findsOneWidget,
    );
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('serviceDisabled banner, no pause button, finish available', (
    tester,
  ) async {
    await pump(tester);
    rec.problem = LocationProblem.serviceDisabled;
    rec.set(RecorderState.problem, live: stats);
    await tester.pump();
    expect(find.text('Location is off — recording paused'), findsOneWidget);
    expect(find.text('Open settings'), findsNothing);
    expect(find.text('Pause'), findsNothing);
    expect(find.text('Resume'), findsNothing);
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('permissionRevoked banner offers Open settings', (tester) async {
    await pump(tester);
    rec.problem = LocationProblem.permissionRevoked;
    rec.set(RecorderState.problem, live: stats);
    await tester.pump();
    expect(
      find.text('Location permission was turned off — recording paused'),
      findsOneWidget,
    );
    expect(find.text('Open settings'), findsOneWidget);
    expect(find.text('Pause'), findsNothing);
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('re-entering /record during a Ride shows km/h', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recorderProvider.overrideWith((ref) => rec),
          repositoryProvider.overrideWithValue(repo),
          permissionGateProvider.overrideWithValue(LocationPermissionGate(api)),
          countdownProvider.overrideWithValue(0),
          announcerProvider.overrideWithValue(ann),
          screenAwakeProvider.overrideWithValue(awake),
        ],
        child: MaterialApp(
          theme: tvcTheme(openPaceLight),
          routes: {'/record': (_) => const RecordScreen()},
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () => Navigator.pushNamed(c, '/record'),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ride'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Speed'), findsOneWidget);
    expect(find.text('12.0 km/h'), findsOneWidget);
  });

  testWidgets('resumed Ride shows km/h', (tester) async {
    repo.unfinishedActivity = ActivitySummary(
      id: 'u1',
      sport: Sport.ride,
      startedAt: DateTime.utc(2026),
    );
    rec.resumedSport = Sport.ride;
    await pump(tester);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    expect(find.text('12.0 km/h'), findsOneWidget);
  });

  testWidgets('failed writes warning', (tester) async {
    await pump(tester);
    rec.failedWrites = 3;
    rec.set(RecorderState.recording, live: stats);
    await tester.pump();
    expect(find.text('3 points waiting to save'), findsOneWidget);
  });

  group('unfinished activity prompt', () {
    final started = DateTime(2026, 10, 20, 7, 2).toUtc();
    setUp(() {
      repo.unfinishedActivity = ActivitySummary(
        id: 'u1',
        sport: Sport.run,
        startedAt: started,
      );
    });

    testWidgets('shows prompt; Resume resumes', (tester) async {
      await pump(tester);
      expect(find.text('Resume your Run from 07:02?'), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(rec.resumeUnfinishedCalls, 1);
    });

    testWidgets('Save resumes then stops', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(rec.resumeUnfinishedCalls, 1);
      expect(rec.stops, 1);
    });

    testWidgets('Discard deletes', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(repo.deleted, ['u1']);
      expect(rec.resumeUnfinishedCalls, 0);
    });
  });

  testWidgets('no prompt when nothing unfinished', (tester) async {
    await pump(tester);
    expect(find.textContaining('Resume your'), findsNothing);
  });
}

TrackStats _statsAt(double m, int secs) => TrackStats(
  distanceMeters: m,
  movingSeconds: secs,
  elapsedSeconds: secs,
  elevationGainMeters: 0,
  avgSpeedMps: secs == 0 ? 0 : m / secs,
  maxSpeedMps: 4,
);
