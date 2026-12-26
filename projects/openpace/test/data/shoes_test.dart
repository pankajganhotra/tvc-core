import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/data/activity_repository.dart';
import 'package:openpace/data/db.dart';
import 'package:openpace/domain/track_point.dart';

void main() {
  test('new runs get the pair in use, rides none; deleting a pair keeps the run', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = ActivityRepository(db);
    Future<ActivitySummary> done(Sport s, int h) async => repo.finish(await repo.start(s, DateTime.utc(2026, 1, 1, h)));
    expect((await done(Sport.run, 1)).shoeId, isNull);
    await repo.addShoe('Old', 500000);
    await repo.addShoe('New', 700000);
    final shoes = await repo.watchShoes().first;
    expect(shoes.map((s) => (s.name, s.inUse)), [('New', true), ('Old', false)]);
    final run = await done(Sport.run, 2);
    expect(run.shoeId, shoes.first.id);
    expect((await done(Sport.ride, 3)).shoeId, isNull);
    await repo.delete(run.id);
    await repo.restore(run, const []);
    expect((await repo.byId(run.id))!.shoeId, shoes.first.id, reason: 'Undo keeps the shoes');
    await repo.deleteShoe(shoes.first.id);
    expect((await repo.byId(run.id))!.shoeId, isNull);
    expect(await repo.watchShoes().first, hasLength(1));
  });

  test('a phone with the first version keeps its activities', () async {
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            "CREATE TABLE activities (id TEXT NOT NULL, sport TEXT NOT NULL, started_at INTEGER NOT NULL, ended_at INTEGER NULL, moving_seconds INTEGER NOT NULL DEFAULT 0, elapsed_seconds INTEGER NOT NULL DEFAULT 0, distance_meters REAL NOT NULL DEFAULT 0.0, elevation_gain_meters REAL NOT NULL DEFAULT 0.0, avg_speed_mps REAL NOT NULL DEFAULT 0.0, max_speed_mps REAL NOT NULL DEFAULT 0.0, title TEXT NOT NULL DEFAULT '', notes TEXT NOT NULL DEFAULT '', sync_state TEXT NOT NULL DEFAULT 'local', PRIMARY KEY (id))",
          );
          raw.execute(
            'CREATE TABLE points (activity_id TEXT NOT NULL REFERENCES activities (id), seq INTEGER NOT NULL, time_ms INTEGER NOT NULL, lat REAL NOT NULL, lng REAL NOT NULL, altitude REAL NULL, accuracy REAL NOT NULL, speed REAL NULL, PRIMARY KEY (activity_id, seq))',
          );
          raw.execute("INSERT INTO activities (id, sport, started_at, ended_at, distance_meters, title) VALUES ('a', 'run', 1000, 2000, 5000, 'Before')");
          raw.execute("INSERT INTO points VALUES ('a', 0, 1000, 12.9, 77.6, NULL, 4, NULL)");
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(db.close);
    final repo = ActivityRepository(db);
    final a = (await repo.watchHistory().first).single;
    expect((a.title, a.distanceMeters, a.shoeId), ('Before', 5000, null));
    expect(await repo.points('a'), hasLength(1));
    await repo.addShoe('First', 700000);
    await repo.setShoe('a', (await repo.watchShoes().first).single.id);
    expect((await repo.byId('a'))!.shoeId, isNotNull);
  });
}
