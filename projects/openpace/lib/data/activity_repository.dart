import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/gpx.dart';
import '../domain/track_filter.dart';
import '../domain/track_point.dart';
import '../domain/track_stats.dart';
import 'db.dart';

enum SyncState { local, uploading, synced, failed }

class ActivitySummary {
  final String id;
  final Sport sport;
  final DateTime startedAt; // UTC
  final DateTime? endedAt; // UTC
  final int movingSeconds;
  final int elapsedSeconds;
  final double distanceMeters;
  final double elevationGainMeters;
  final double avgSpeedMps;
  final double maxSpeedMps;
  final String title;
  final String notes;
  final SyncState syncState;
  final String? shoeId;

  const ActivitySummary({
    required this.id,
    required this.sport,
    required this.startedAt,
    this.endedAt,
    this.movingSeconds = 0,
    this.elapsedSeconds = 0,
    this.distanceMeters = 0,
    this.elevationGainMeters = 0,
    this.avgSpeedMps = 0,
    this.maxSpeedMps = 0,
    this.title = '',
    this.notes = '',
    this.syncState = SyncState.local,
    this.shoeId,
  });
}

class ActivityRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  ActivityRepository(this._db);

  Future<String> start(Sport sport, DateTime startedAt) async {
    final id = _uuid.v4();
    await _db
        .into(_db.activities)
        .insert(
          ActivitiesCompanion.insert(
            id: id,
            sport: sport.name,
            startedAt: BigInt.from(startedAt.toUtc().millisecondsSinceEpoch),
          ),
        );
    return id;
  }

  /// Single INSERT ... SELECT: seq is computed atomically per activity.
  Future<void> appendPoint(String id, TrackPoint p) {
    return _db.customInsert(
      'INSERT INTO points (activity_id, seq, time_ms, lat, lng, altitude, '
      'accuracy, speed) '
      'SELECT ?1, COALESCE(MAX(seq), -1) + 1, ?2, ?3, ?4, ?5, ?6, ?7 '
      'FROM points WHERE activity_id = ?1',
      variables: [
        Variable<String>(id),
        Variable<int>(p.timeMs),
        Variable<double>(p.lat),
        Variable<double>(p.lng),
        Variable<double>(p.altitude),
        Variable<double>(p.accuracy),
        Variable<double>(p.speed),
      ],
      updates: {_db.points},
    );
  }

  Future<ActivitySummary> finish(String id, {String? title}) async {
    final row = await (_db.select(
      _db.activities,
    )..where((a) => a.id.equals(id))).getSingle();
    final sport = Sport.values.byName(row.sport);
    final filtered = filterTrack(await points(id), sport);
    final stats = computeStats(filtered);
    final started = DateTime.fromMillisecondsSinceEpoch(
      row.startedAt.toInt(),
      isUtc: true,
    );
    final endMs = filtered.isNotEmpty
        ? filtered.last.timeMs
        : DateTime.now().toUtc().millisecondsSinceEpoch;
    await (_db.update(_db.activities)..where((a) => a.id.equals(id))).write(
      ActivitiesCompanion(
        endedAt: Value(BigInt.from(endMs)),
        movingSeconds: Value(stats.movingSeconds),
        elapsedSeconds: Value(stats.elapsedSeconds),
        distanceMeters: Value(stats.distanceMeters),
        elevationGainMeters: Value(stats.elevationGainMeters),
        avgSpeedMps: Value(stats.avgSpeedMps),
        maxSpeedMps: Value(stats.maxSpeedMps),
        title: Value(title ?? _defaultTitle(sport, started)),
        shoeId: Value(sport == Sport.ride ? null : (await _inUse())?.id),
      ),
    );
    return _byId(id);
  }

  Future<ActivitySummary?> unfinished() async {
    final rows =
        await (_db.select(_db.activities)
              ..where((a) => a.endedAt.isNull())
              ..orderBy([(a) => OrderingTerm.desc(a.startedAt)])
              ..limit(1))
            .get();
    return rows.isEmpty ? null : _map(rows.first);
  }

  Stream<List<ActivitySummary>> watchHistory() {
    return (_db.select(_db.activities)
          ..where((a) => a.endedAt.isNotNull())
          ..orderBy([(a) => OrderingTerm.desc(a.startedAt)]))
        .watch()
        .map((rows) => rows.map(_map).toList());
  }

  Future<List<TrackPoint>> points(String id) async {
    final rows =
        await (_db.select(_db.points)
              ..where((p) => p.activityId.equals(id))
              ..orderBy([(p) => OrderingTerm.asc(p.seq)]))
            .get();
    return [
      for (final r in rows)
        TrackPoint(
          timeMs: r.timeMs.toInt(),
          lat: r.lat,
          lng: r.lng,
          altitude: r.altitude,
          accuracy: r.accuracy,
          speed: r.speed,
        ),
    ];
  }

  Future<ActivitySummary?> byId(String id) async {
    final r = await (_db.select(
      _db.activities,
    )..where((a) => a.id.equals(id))).getSingleOrNull();
    return r == null ? null : _map(r);
  }

  /// Changes what the person can edit. Stats are not touched.
  Future<void> update(String id, {String? title, String? notes, Sport? sport}) {
    return (_db.update(_db.activities)..where((a) => a.id.equals(id))).write(
      ActivitiesCompanion(
        title: title == null ? const Value.absent() : Value(title),
        notes: notes == null ? const Value.absent() : Value(notes),
        sport: sport == null ? const Value.absent() : Value(sport.name),
      ),
    );
  }

  /// Puts a deleted activity back (Undo). Points keep their order.
  Future<void> restore(ActivitySummary a, List<TrackPoint> pts) {
    return _db.transaction(() async {
      await _db
          .into(_db.activities)
          .insertOnConflictUpdate(
            ActivitiesCompanion.insert(
              id: a.id,
              sport: a.sport.name,
              startedAt: BigInt.from(a.startedAt.millisecondsSinceEpoch),
              endedAt: Value(
                a.endedAt == null
                    ? null
                    : BigInt.from(a.endedAt!.millisecondsSinceEpoch),
              ),
              movingSeconds: Value(a.movingSeconds),
              elapsedSeconds: Value(a.elapsedSeconds),
              distanceMeters: Value(a.distanceMeters),
              elevationGainMeters: Value(a.elevationGainMeters),
              avgSpeedMps: Value(a.avgSpeedMps),
              maxSpeedMps: Value(a.maxSpeedMps),
              title: Value(a.title),
              notes: Value(a.notes),
              syncState: Value(a.syncState.name),
              shoeId: Value(a.shoeId),
            ),
          );
      for (var i = 0; i < pts.length; i++) {
        final p = pts[i];
        await _db
            .into(_db.points)
            .insertOnConflictUpdate(
              PointsCompanion.insert(
                activityId: a.id,
                seq: i,
                timeMs: BigInt.from(p.timeMs),
                lat: p.lat,
                lng: p.lng,
                altitude: Value(p.altitude),
                accuracy: p.accuracy,
                speed: Value(p.speed),
              ),
            );
      }
    });
  }

  /// Saves a track read from a GPX file as a finished activity. Returns the new
  /// id, or null if an activity that started at the same moment already exists.
  Future<String?> importTrack(GpxTrack t) async {
    final first = t.points.first.timeMs;
    final dup =
        await (_db.select(_db.activities)
              ..where((a) => a.startedAt.equals(BigInt.from(first))))
            .get();
    if (dup.isNotEmpty) return null;
    final started = DateTime.fromMillisecondsSinceEpoch(first, isUtc: true);
    final stats = computeStats(filterTrack(t.points, t.sport));
    final id = _uuid.v4();
    await restore(
      ActivitySummary(
        id: id,
        sport: t.sport,
        startedAt: started,
        endedAt: DateTime.fromMillisecondsSinceEpoch(
          t.points.last.timeMs,
          isUtc: true,
        ),
        movingSeconds: stats.movingSeconds,
        elapsedSeconds: stats.elapsedSeconds,
        distanceMeters: stats.distanceMeters,
        elevationGainMeters: stats.elevationGainMeters,
        avgSpeedMps: stats.avgSpeedMps,
        maxSpeedMps: stats.maxSpeedMps,
        title: t.name.isEmpty ? _defaultTitle(t.sport, started) : t.name,
      ),
      t.points,
    );
    return id;
  }

  Future<void> delete(String id) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.points,
      )..where((p) => p.activityId.equals(id))).go();
      await (_db.delete(_db.activities)..where((a) => a.id.equals(id))).go();
    });
  }

  Stream<List<Shoe>> watchShoes() =>
      (_db.select(_db.shoes)..orderBy([
            (s) => OrderingTerm.desc(s.inUse),
            (s) => OrderingTerm.asc(s.name),
          ]))
          .watch();

  Future<Shoe?> _inUse() => (_db.select(_db.shoes)
        ..where((s) => s.inUse)
        ..limit(1))
      .getSingleOrNull();

  /// Adds a pair and puts it in use.
  Future<void> addShoe(String name, double limitMeters) async {
    final id = _uuid.v4();
    await _db.into(_db.shoes).insert(ShoesCompanion.insert(id: id, name: name, limitMeters: Value(limitMeters)));
    await wearShoe(id);
  }

  /// Only one pair is in use; null puts all of them away.
  Future<void> wearShoe(String? id) => _db.transaction(() async {
    await _db.update(_db.shoes).write(const ShoesCompanion(inUse: Value(false)));
    if (id != null) {
      await (_db.update(_db.shoes)..where((s) => s.id.equals(id))).write(const ShoesCompanion(inUse: Value(true)));
    }
  });

  /// The activities stay; they just have no shoes any more.
  Future<void> deleteShoe(String id) => _db.transaction(() async {
    await (_db.update(_db.activities)..where((a) => a.shoeId.equals(id))).write(const ActivitiesCompanion(shoeId: Value(null)));
    await (_db.delete(_db.shoes)..where((s) => s.id.equals(id))).go();
  });

  Future<void> setShoe(String activityId, String? shoeId) =>
      (_db.update(_db.activities)..where((a) => a.id.equals(activityId))).write(ActivitiesCompanion(shoeId: Value(shoeId)));

  Future<void> setSyncState(String id, SyncState s) async {
    await (_db.update(_db.activities)..where((a) => a.id.equals(id))).write(
      ActivitiesCompanion(syncState: Value(s.name)),
    );
  }

  /// Finished activities still needing upload: local, failed, or uploading.
  /// `uploading` is included so a row orphaned by a crash mid-upload retries;
  /// uploads are idempotent per activity id, so a retry cannot duplicate.
  Future<List<ActivitySummary>> pendingSync() async {
    final rows =
        await (_db.select(_db.activities)
              ..where(
                (a) =>
                    a.endedAt.isNotNull() &
                    a.syncState.isIn([
                      SyncState.local.name,
                      SyncState.failed.name,
                      SyncState.uploading.name,
                    ]),
              )
              ..orderBy([(a) => OrderingTerm.asc(a.startedAt)]))
            .get();
    return rows.map(_map).toList();
  }

  Future<ActivitySummary> _byId(String id) async => _map(
    await (_db.select(
      _db.activities,
    )..where((a) => a.id.equals(id))).getSingle(),
  );

  ActivitySummary _map(Activity r) => ActivitySummary(
    id: r.id,
    sport: Sport.values.byName(r.sport),
    startedAt: DateTime.fromMillisecondsSinceEpoch(
      r.startedAt.toInt(),
      isUtc: true,
    ),
    endedAt: r.endedAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(r.endedAt!.toInt(), isUtc: true),
    movingSeconds: r.movingSeconds,
    elapsedSeconds: r.elapsedSeconds,
    distanceMeters: r.distanceMeters,
    elevationGainMeters: r.elevationGainMeters,
    avgSpeedMps: r.avgSpeedMps,
    maxSpeedMps: r.maxSpeedMps,
    title: r.title,
    notes: r.notes,
    syncState: SyncState.values.byName(r.syncState),
    shoeId: r.shoeId,
  );
}

String _defaultTitle(Sport sport, DateTime startedAtUtc) {
  final h = startedAtUtc.toLocal().hour;
  final part = h >= 5 && h <= 11
      ? 'Morning'
      : h >= 12 && h <= 16
      ? 'Afternoon'
      : h >= 17 && h <= 20
      ? 'Evening'
      : 'Night';
  final noun = switch (sport) {
    Sport.run => 'Run',
    Sport.ride => 'Ride',
    Sport.walk => 'Walk',
    Sport.hike => 'Hike',
  };
  return '$part $noun';
}
