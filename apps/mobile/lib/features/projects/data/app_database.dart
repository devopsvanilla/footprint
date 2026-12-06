import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('PropertyRow')
class Properties extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get address => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('RoomRow')
class Rooms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get propertyId =>
      integer().references(Properties, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get type => text()();

  /// Vértices CCW em metros: `[[x, y], ...]`.
  TextColumn get verticesJson => text()();
  TextColumn get method => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Banco local (SQLite). Nada sai do aparelho.
@DriftDatabase(tables: [Properties, Rooms])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'footprint'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
