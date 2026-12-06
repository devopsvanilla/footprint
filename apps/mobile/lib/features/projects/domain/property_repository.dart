import 'entities.dart';

/// Persistência de imóveis e cômodos (implementação em `data/`).
abstract interface class PropertyRepository {
  Stream<List<Property>> watchProperties();

  Stream<Property?> watchProperty(int id);

  Stream<List<Room>> watchRooms(int propertyId);

  Stream<Room?> watchRoom(int id);

  Future<int> createProperty({required String name, String? address});

  Future<void> deleteProperty(int id);

  Future<int> addRoom(NewRoom room);

  Future<void> deleteRoom(int id);
}
