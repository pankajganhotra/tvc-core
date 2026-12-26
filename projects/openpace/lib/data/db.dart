import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'db.g.dart';

/// Activity row. Times are UTC epoch ms. `sport` / `syncState` store enum names.
class Activities extends Table {
  TextColumn get id => text()();
  TextColumn get sport => text()();
  Int64Column get startedAt => int64()();
  Int64Column get endedAt => int64().nullable()();
  IntColumn get movingSeconds => integer().withDefault(const Constant(0))();
  IntColumn get elapsedSeconds => integer().withDefault(const Constant(0))();
  RealColumn get distanceMeters => real().withDefault(const Constant(0))();
  RealColumn get elevationGainMeters => real().withDefault(const Constant(0))();
  RealColumn get avgSpeedMps => real().withDefault(const Constant(0))();
  RealColumn get maxSpeedMps => real().withDefault(const Constant(0))();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get syncState => text().withDefault(const Constant('local'))();
  TextColumn get shoeId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Points extends Table {
  TextColumn get activityId => text().references(Activities, #id)();
  IntColumn get seq => integer()();
  Int64Column get timeMs => int64()();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  RealColumn get altitude => real().nullable()();
  RealColumn get accuracy => real()();
  RealColumn get speed => real().nullable()();

  @override
  Set<Column> get primaryKey => {activityId, seq};
}

/// A pair of shoes. Its distance is the sum of its activities. New runs, walks and hikes get the
/// pair that is [inUse].
class Shoes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  RealColumn get limitMeters => real().withDefault(const Constant(700000))();
  BoolColumn get inUse => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Activities, Points, Shoes])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'openpace'));
  /// Streams end at once here: the short wait drift normally adds never passes in a widget test's fake time.
  AppDatabase.forTesting(QueryExecutor e) : super(DatabaseConnection(e, closeStreamsSynchronously: true));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(shoes);
        await m.addColumn(activities, activities.shoeId);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
