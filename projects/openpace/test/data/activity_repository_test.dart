import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/data/db.dart';
import 'package:openpace/domain/gpx.dart';
import 'package:openpace/domain/track_point.dart';

TrackPoint pt(int i) => TrackPoint(
  timeMs: 1000000 + i * 5000,
  lat: 12.9 + i * 0.0003,
  lng: 77.6,
  altitude: 900,
  accuracy: 5,
  speed: 3,
);

void main() {
  late AppDatabase db;
  late ActivityRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ActivityRepository(db);
  });
  tearDown(() => db.close());

  test('start, append 3 points, points returned in order', () async {
    final id = await repo.start(Sport.run, DateTime.utc(2026, 1, 1, 1));
    for (var i = 0; i < 3; i++) {
      await repo.appendPoint(id, pt(i));
    }
    expect(await repo.points(id), [pt(0), pt(1), pt(2)]);
  });

  test('unfinished before finish, null after', () async {
    final id = await repo.start(Sport.run, DateTime.utc(2026, 1, 1, 1));
    final u = await repo.unfinished();
    expect(u?.id, id);
    expect(u?.endedAt, isNull);
    expect(u?.syncState, SyncState.local);
    await repo.finish(id);
    expect(await repo.unfinished(), isNull);
  });

  test('finish stores distance from computeStats', () async {
    final id = await repo.start(Sport.run, DateTime.utc(2026, 1, 1, 1));
    for (var i = 0; i < 10; i++) {
      await repo.appendPoint(id, pt(i));
    }
    final s = await repo.finish(id);
    expect(s.distanceMeters, greaterThan(200));
    expect(s.endedAt, isNotNull);
    expect(s.endedAt!.isUtc, isTrue);
    expect(s.startedAt.isUtc, isTrue);
  });

  test('default title uses local hour; override works', () async {
    final id = await repo.start(Sport.run, DateTime(2026, 1, 1, 7).toUtc());
    expect((await repo.finish(id)).title, 'Morning Run');
    final id2 = await repo.start(Sport.ride, DateTime(2026, 1, 1, 18).toUtc());
    expect((await repo.finish(id2)).title, 'Evening Ride');
    final id3 = await repo.start(Sport.walk, DateTime(2026, 1, 1, 13).toUtc());
    expect((await repo.finish(id3)).title, 'Afternoon Walk');
    final id4 = await repo.start(Sport.hike, DateTime(2026, 1, 1, 23).toUtc());
    expect((await repo.finish(id4, title: 'x')).title, 'x');
  });

  test('watchHistory newest first, finished only', () async {
    final a = await repo.start(Sport.run, DateTime.utc(2026, 1, 1));
    final b = await repo.start(Sport.run, DateTime.utc(2026, 1, 3));
    await repo.start(Sport.run, DateTime.utc(2026, 1, 5)); // unfinished
    await repo.finish(a);
    await repo.finish(b);
    final h = await repo.watchHistory().first;
    expect(h.map((e) => e.id), [b, a]);
  });

  test('delete removes points too', () async {
    final id = await repo.start(Sport.run, DateTime.utc(2026, 1, 1));
    await repo.appendPoint(id, pt(0));
    await repo.delete(id);
    expect(await repo.points(id), isEmpty);
    expect(await repo.unfinished(), isNull);
  });

  test('setSyncState and pendingSync', () async {
    final id = await repo.start(Sport.run, DateTime.utc(2026, 1, 1));
    await repo.finish(id);
    expect((await repo.pendingSync()).map((e) => e.id), [id]);
    await repo.setSyncState(id, SyncState.synced);
    expect(await repo.pendingSync(), isEmpty);
    await repo.setSyncState(id, SyncState.failed);
    expect((await repo.pendingSync()).map((e) => e.id), [id]);
  });

  test('appendPoint seq 0,1,2 per activity when interleaved', () async {
    final a = await repo.start(Sport.run, DateTime.utc(2026, 1, 1));
    final b = await repo.start(Sport.run, DateTime.utc(2026, 1, 2));
    for (var i = 0; i < 3; i++) {
      await repo.appendPoint(a, pt(i));
      await repo.appendPoint(b, pt(i + 10));
    }
    for (final id in [a, b]) {
      final rows =
          await (db.select(db.points)
                ..where((p) => p.activityId.equals(id))
                ..orderBy([(p) => OrderingTerm.asc(p.seq)]))
              .get();
      expect(rows.map((r) => r.seq), [0, 1, 2]);
    }
    expect((await repo.points(b)).first, pt(10));
  });

  test(
    'pendingSync includes uploading, excludes unfinished and synced',
    () async {
      final up = await repo.start(Sport.run, DateTime.utc(2026, 1, 1));
      final sy = await repo.start(Sport.run, DateTime.utc(2026, 1, 2));
      await repo.start(Sport.run, DateTime.utc(2026, 1, 3)); // unfinished
      await repo.finish(up);
      await repo.finish(sy);
      await repo.setSyncState(up, SyncState.uploading);
      await repo.setSyncState(sy, SyncState.synced);
      expect((await repo.pendingSync()).map((e) => e.id), [up]);
    },
  );

  test('update changes title, notes and sport only; restore brings a deleted run back', () async {
    final id = await repo.start(Sport.run, DateTime.utc(2026, 1, 1, 1));
    for (var i = 0; i < 4; i++) {
      await repo.appendPoint(id, pt(i));
    }
    final done = await repo.finish(id);
    await repo.update(
      id,
      title: 'Park loop',
      notes: 'Felt good',
      sport: Sport.walk,
    );
    final edited = (await repo.byId(id))!;
    expect(edited.title, 'Park loop');
    expect(edited.notes, 'Felt good');
    expect(edited.sport, Sport.walk);
    expect(edited.distanceMeters, done.distanceMeters);

    final pts = await repo.points(id);
    await repo.delete(id);
    expect(await repo.byId(id), isNull);
    await repo.restore(edited, pts);
    expect((await repo.byId(id))!.title, 'Park loop');
    expect(await repo.points(id), pts);
  });

  test('import saves a finished activity once, skips a repeat', () async {
    final t = GpxTrack('Loop', Sport.walk, [for (var i = 0; i < 20; i++) pt(i)]);
    final id = await repo.importTrack(t);
    expect(id, isNotNull);
    final a = (await repo.byId(id!))!;
    expect(a.title, 'Loop');
    expect(a.sport, Sport.walk);
    expect(a.distanceMeters, greaterThan(500));
    expect(a.endedAt, isNotNull);
    expect(await repo.points(id), hasLength(20));
    expect(await repo.importTrack(t), isNull);
  });
}
