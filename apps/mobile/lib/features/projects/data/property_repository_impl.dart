import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:footprint_geometry/footprint_geometry.dart';

import '../domain/entities.dart';
import '../domain/property_repository.dart';
import 'app_database.dart';

final class PropertyRepositoryImpl implements PropertyRepository {
  PropertyRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Property>> watchProperties() =>
      (_db.select(_db.properties)..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
          .watch()
          .map((rows) => rows.map(_toProperty).toList());

  @override
  Stream<Property?> watchProperty(int id) =>
      (_db.select(_db.properties)..where((t) => t.id.equals(id)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : _toProperty(row));

  @override
  Stream<List<Room>> watchRooms(int propertyId) =>
      (_db.select(_db.rooms)
            ..where((t) => t.propertyId.equals(propertyId))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .watch()
          .map((rows) => rows.map(_toRoom).toList());

  @override
  Stream<Room?> watchRoom(int id) =>
      (_db.select(_db.rooms)..where((t) => t.id.equals(id)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : _toRoom(row));

  @override
  Future<int> createProperty({required String name, String? address}) => _db
      .into(_db.properties)
      .insert(
        PropertiesCompanion.insert(
          name: name.trim(),
          address: Value(
            address == null || address.trim().isEmpty ? null : address.trim(),
          ),
          createdAt: DateTime.now(),
        ),
      );

  @override
  Future<void> deleteProperty(int id) async {
    await _db.transaction(() async {
      await (_db.delete(_db.rooms)..where((t) => t.propertyId.equals(id))).go();
      await (_db.delete(_db.properties)..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Future<int> addRoom(NewRoom room) => _db
      .into(_db.rooms)
      .insert(
        RoomsCompanion.insert(
          propertyId: room.propertyId,
          name: room.name.trim(),
          type: room.type.name,
          verticesJson: encodeVertices(room.polygon.vertices),
          method: room.method.name,
          createdAt: DateTime.now(),
        ),
      );

  @override
  Future<void> deleteRoom(int id) =>
      (_db.delete(_db.rooms)..where((t) => t.id.equals(id))).go();

  Property _toProperty(PropertyRow r) => Property(
    id: r.id,
    name: r.name,
    address: r.address,
    createdAt: r.createdAt,
  );

  Room _toRoom(RoomRow r) => Room(
    id: r.id,
    propertyId: r.propertyId,
    name: r.name,
    type: RoomType.values.firstWhere(
      (t) => t.name == r.type,
      orElse: () => RoomType.other,
    ),
    vertices: decodeVertices(r.verticesJson),
    method: CaptureMethod.values.firstWhere(
      (m) => m.name == r.method,
      orElse: () => CaptureMethod.manual,
    ),
    createdAt: r.createdAt,
  );
}

/// `[[x, y], ...]` com precisão de milímetro.
String encodeVertices(List<Vec2> vertices) => jsonEncode([
  for (final v in vertices)
    [
      double.parse(v.x.toStringAsFixed(4)),
      double.parse(v.y.toStringAsFixed(4)),
    ],
]);

/// Inverso de [encodeVertices]. Entradas malformadas viram lista vazia.
List<Vec2> decodeVertices(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return const [];
  }
  if (decoded is! List<Object?>) return const [];
  final out = <Vec2>[];
  for (final item in decoded) {
    if (item is List<Object?> && item.length == 2) {
      final x = item[0];
      final y = item[1];
      if (x is num && y is num) out.add(Vec2(x.toDouble(), y.toDouble()));
    }
  }
  return out;
}
