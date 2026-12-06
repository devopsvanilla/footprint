import 'package:footprint_geometry/footprint_geometry.dart';

/// Tipo do cômodo (AGENTS.md, 1.3).
enum RoomType {
  livingRoom,
  bedroom,
  suite,
  kitchen,
  bathroom,
  powderRoom,
  laundry,
  balcony,
  garage,
  office,
  hallway,
  other,
}

/// Como o cômodo foi capturado.
enum CaptureMethod { manual, tape, simulatedWalk, arWalk }

/// Imóvel: raiz do agregado.
final class Property {
  const Property({
    required this.id,
    required this.name,
    required this.createdAt,
    this.address,
  });

  final int id;
  final String name;
  final String? address;
  final DateTime createdAt;
}

/// Cômodo salvo: polígono CCW em metros, referencial local do pavimento.
final class Room {
  const Room({
    required this.id,
    required this.propertyId,
    required this.name,
    required this.type,
    required this.vertices,
    required this.method,
    required this.createdAt,
  });

  final int id;
  final int propertyId;
  final String name;
  final RoomType type;
  final List<Vec2> vertices;
  final CaptureMethod method;
  final DateTime createdAt;

  double get areaM2 => signedArea(vertices).abs();

  double get perimeterM => perimeter(vertices);
}

/// Dados para criar um cômodo.
final class NewRoom {
  const NewRoom({
    required this.propertyId,
    required this.name,
    required this.type,
    required this.polygon,
    required this.method,
  });

  final int propertyId;
  final String name;
  final RoomType type;

  /// Já validado pelo motor geométrico.
  final Polygon polygon;
  final CaptureMethod method;
}

/// Soma das áreas internas ("úteis") dos cômodos.
double totalInternalAreaM2(Iterable<Room> rooms) =>
    rooms.fold(0, (sum, r) => sum + r.areaM2);
