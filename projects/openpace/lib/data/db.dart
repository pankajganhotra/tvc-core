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
  RealColumn get elevationGainMeters =>
      real().withDefault(const Constant(0))();
  RealColumn get avgSpeedMps => real().withDefault(const Constant(0))();
  RealColumn get maxSpeedMps => real().withDefault(const Constant(0))();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get syncState => text().withDefault(const Constant('local'))();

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

@DriftDatabase(tables: [Activities, Points])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'openpace'));
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
