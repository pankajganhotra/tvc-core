import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/data/db.dart';
import 'package:openpace/domain/track_point.dart';
import 'package:openpace/recording/location_source.dart';
import 'package:openpace/recording/recorder.dart';

class FlakyRepo extends ActivityRepository {
  FlakyRepo(super.db);
  int failuresLeft = 0;
  @override
  Future<void> appendPoint(String id, TrackPoint p) {
    if (failuresLeft > 0) {
      failuresLeft--;
      return Future.error(StateError('disk'));
    }
    return super.appendPoint(id, p);
  }
}

class FakeLocationSource implements LocationSource {
  final pos = StreamController<TrackPoint>.broadcast();
  final prob = StreamController<LocationProblem>.broadcast();
  int listens = 0;
  @override
  Stream<TrackPoint> positions() {
    listens++;
    return pos.stream;
  }

  @override
  Stream<LocationProblem> problems() => prob.stream;
}

TrackPoint pt(int i, {double? speed = 3}) => TrackPoint(
  timeMs: 1000000 + i * 5000,
  lat: 12.9 + i * 0.0003,
  lng: 77.6,
  altitude: 900,
  accuracy: 5,
  speed: speed,
);

Future<void> flush(Recorder r) async {
  await Future<void>.delayed(Duration.zero);
  await r.settled;
  await Future<void>.delayed(Duration.zero);
  await r.settled;
}

void main() {
  late AppDatabase db;
  late ActivityRepository repo;
  late FakeLocationSource src;
  late Recorder rec;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ActivityRepository(db);
    src = FakeLocationSource();
    rec = Recorder(repo, src);
  });
  tearDown(() async {
    await db.close();
  });

  test('points are persisted before stop', () async {
    await rec.start(Sport.run);
    expect(rec.state, RecorderState.recording);
    for (var i = 0; i < 5; i++) {
      src.pos.add(pt(i));
    }
    await flush(rec);
    final un = await repo.unfinished();
    expect(un, isNotNull);
    final saved = await repo.points(un!.id);
    expect(saved.length, 5);
    expect(saved.map((p) => p.timeMs).toList(), [
      for (var i = 0; i < 5; i++) pt(i).timeMs,
    ]);
    final s = await rec.stop();
    expect(s.endedAt, isNotNull);
    expect(rec.state, RecorderState.idle);
  });

  test('resumeUnfinished continues same activity', () async {
    final src2 = FakeLocationSource();
    final r1 = Recorder(repo, src2);
    await r1.start(Sport.ride);
    src2.pos.add(pt(0));
    await flush(r1);
    final id = (await repo.unfinished())!.id;
    // simulate crash: r1 never stopped; new recorder resumes.
    final src3 = FakeLocationSource();
    final r2 = Recorder(repo, src3);
    await r2.resumeUnfinished();
    expect(r2.state, RecorderState.recording);
    src3.pos.add(pt(1));
    await flush(r2);
    expect((await repo.unfinished())!.id, id);
    expect((await repo.points(id)).length, 2);
    expect(r2.live.distanceMeters, greaterThan(0));
    await r2.stop();
  });

  test('resumeUnfinished is no-op when none', () async {
    await rec.resumeUnfinished();
    expect(rec.state, RecorderState.idle);
  });

  test('permissionRevoked -> problem, points kept, recovers', () async {
    await rec.start(Sport.run);
    src.pos.add(pt(0));
    await flush(rec);
    src.prob.add(LocationProblem.permissionRevoked);
    await flush(rec);
    expect(rec.state, RecorderState.problem);
    expect(rec.problem, LocationProblem.permissionRevoked);
    final id = (await repo.unfinished())!.id;
    expect((await repo.points(id)).length, 1);
    src.pos.add(pt(1));
    await flush(rec);
    expect(rec.state, RecorderState.recording);
    expect(rec.problem, isNull);
    expect((await repo.points(id)).length, 2);
    await rec.stop();
  });

  test('manual pause ignores points; resume accepts', () async {
    await rec.start(Sport.run);
    src.pos.add(pt(0));
    await flush(rec);
    rec.pause();
    expect(rec.state, RecorderState.paused);
    src.pos.add(pt(1));
    await flush(rec);
    final id = (await repo.unfinished())!.id;
    expect((await repo.points(id)).length, 1);
    rec.resume();
    expect(rec.state, RecorderState.recording);
    src.pos.add(pt(2));
    await flush(rec);
    expect((await repo.points(id)).length, 2);
    await rec.stop();
  });

  test('autopause transitions and still stores points', () async {
    await rec.start(Sport.run);
    for (var i = 0; i < 4; i++) {
      src.pos.add(
        TrackPoint(
          timeMs: 1000000 + i * 5000,
          lat: 12.9,
          lng: 77.6,
          accuracy: 5,
          speed: 0,
        ),
      );
    }
    await flush(rec);
    expect(rec.state, RecorderState.autoPaused);
    src.pos.add(
      TrackPoint(
        timeMs: 1000000 + 4 * 5000,
        lat: 12.9003,
        lng: 77.6,
        accuracy: 5,
        speed: 3,
      ),
    );
    await flush(rec);
    expect(rec.state, RecorderState.recording);
    final id = (await repo.unfinished())!.id;
    expect((await repo.points(id)).length, 5);
    await rec.stop();
  });

  test('double start creates one activity, points stored once', () async {
    final a = rec.start(Sport.run);
    final b = rec.start(Sport.run);
    await Future.wait([a, b]);
    expect(src.listens, 1);
    for (var i = 0; i < 3; i++) {
      src.pos.add(pt(i));
    }
    await flush(rec);
    final all = await db.select(db.activities).get();
    expect(all.length, 1);
    expect((await repo.points(all.single.id)).length, 3);
    await rec.stop();
  });

  test('failed appendPoint is retried and flushed on stop', () async {
    final frepo = FlakyRepo(db);
    final r = Recorder(frepo, src);
    await r.start(Sport.run);
    src.pos.add(pt(0));
    await flush(r);
    frepo.failuresLeft = 1;
    src.pos.add(pt(1));
    await flush(r);
    expect(r.failedWrites, 1);
    src.pos.add(pt(2));
    await flush(r);
    expect(r.failedWrites, 0);
    src.pos.add(pt(3));
    await flush(r);
    final id = (await frepo.unfinished())!.id;
    await r.stop();
    final saved = await frepo.points(id);
    expect(saved.map((p) => p.timeMs).toList(), [
      for (var i = 0; i < 4; i++) pt(i).timeMs,
    ]);
    expect(r.failedWrites, 0);
  });

  test('sport is exposed while active and cleared on stop', () async {
    expect(rec.sport, isNull);
    await rec.start(Sport.ride);
    expect(rec.sport, Sport.ride);
    await rec.stop();
    expect(rec.sport, isNull);
  });

  test('discard with failing write deletes activity and goes idle', () async {
    final frepo = FlakyRepo(db);
    final r = Recorder(frepo, src);
    await r.start(Sport.run);
    frepo.failuresLeft = 5;
    src.pos.add(pt(0));
    await flush(r);
    expect(r.failedWrites, 1);
    final id = r.activityId!;
    await r.discard();
    expect(r.state, RecorderState.idle);
    expect(r.activityId, isNull);
    expect(r.sport, isNull);
    expect(r.failedWrites, 0);
    expect(await frepo.unfinished(), isNull);
    frepo.failuresLeft = 0;
    src.pos.add(pt(1));
    await flush(r);
    expect(await frepo.points(id), isEmpty);
    expect(await frepo.unfinished(), isNull);
  });

  test('stop throws and keeps state if flush still fails', () async {
    final frepo = FlakyRepo(db);
    final r = Recorder(frepo, src);
    await r.start(Sport.run);
    frepo.failuresLeft = 2;
    src.pos.add(pt(0));
    await flush(r);
    expect(r.failedWrites, 1);
    await expectLater(r.stop(), throwsStateError);
    expect(r.state, RecorderState.recording);
    final s = await r.stop();
    expect(s.endedAt, isNotNull);
    expect((await frepo.points(s.id)).length, 1);
  });

  test('serviceDisabled then serviceRestored re-listens', () async {
    await rec.start(Sport.run);
    expect(src.listens, 1);
    src.prob.add(LocationProblem.serviceDisabled);
    await flush(rec);
    expect(rec.state, RecorderState.problem);
    src.prob.add(LocationProblem.serviceRestored);
    await flush(rec);
    expect(src.listens, 2);
    expect(rec.state, RecorderState.recording);
    expect(rec.problem, isNull);
    src.pos.add(pt(0));
    await flush(rec);
    final id = (await repo.unfinished())!.id;
    expect((await repo.points(id)).length, 1);
    await rec.stop();
  });
}
