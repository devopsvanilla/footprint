import 'dart:async';

// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:footprint/app/app.dart';
import 'package:footprint/features/projects/domain/entities.dart';
import 'package:footprint/features/projects/domain/property_repository.dart';
import 'package:footprint/features/projects/presentation/providers.dart';
import 'package:footprint_geometry/footprint_geometry.dart';

/// Repositório em memória para testes de widget.
final class FakeRepository implements PropertyRepository {
  final _properties = <Property>[];
  final _rooms = <Room>[];
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  @override
  Stream<List<Property>> watchProperties() =>
      _watch(() => List.of(_properties.reversed));

  @override
  Stream<Property?> watchProperty(int id) =>
      _watch(() => _properties.where((p) => p.id == id).firstOrNull);

  @override
  Stream<List<Room>> watchRooms(int propertyId) =>
      _watch(() => _rooms.where((r) => r.propertyId == propertyId).toList());

  @override
  Stream<Room?> watchRoom(int id) =>
      _watch(() => _rooms.where((r) => r.id == id).firstOrNull);

  @override
  Future<int> createProperty({required String name, String? address}) async {
    final id = _nextId++;
    _properties.add(
      Property(
        id: id,
        name: name,
        address: address,
        createdAt: DateTime(2026, 12, 5),
      ),
    );
    _changes.add(null);
    return id;
  }

  @override
  Future<void> deleteProperty(int id) async {
    _properties.removeWhere((p) => p.id == id);
    _changes.add(null);
  }

  @override
  Future<int> addRoom(NewRoom room) async {
    final id = _nextId++;
    _rooms.add(
      Room(
        id: id,
        propertyId: room.propertyId,
        name: room.name,
        type: room.type,
        vertices: room.polygon.vertices,
        method: room.method,
        createdAt: DateTime(2026, 12, 5),
      ),
    );
    _changes.add(null);
    return id;
  }

  @override
  Future<void> deleteRoom(int id) async {
    _rooms.removeWhere((r) => r.id == id);
    _changes.add(null);
  }
}

Widget app(FakeRepository repo) => ProviderScope(
  overrides: [propertyRepositoryProvider.overrideWithValue(repo)],
  child: const FootPrintApp(),
);

void main() {
  testWidgets('empty state, create a property, open it', (tester) async {
    final repo = FakeRepository();
    await tester.pumpWidget(app(repo));
    await tester.pumpAndSettle();

    expect(find.text('FootPrint'), findsOneWidget);
    expect(find.textContaining('Nenhum imóvel ainda'), findsOneWidget);

    await tester.tap(find.text('Novo imóvel'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Casa da praia');
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    // Abre o imóvel recém-criado, ainda sem cômodos.
    expect(find.text('Casa da praia'), findsOneWidget);
    expect(find.textContaining('Nenhum cômodo ainda'), findsOneWidget);
    expect(find.text('0,00 m²'), findsOneWidget);
  });

  testWidgets('property with a room shows total area and disclaimer', (
    tester,
  ) async {
    final repo = FakeRepository();
    final pid = await repo.createProperty(name: 'Apto 302');
    final polygon = switch (Polygon.fromVertices(const [
      Vec2(0, 0),
      Vec2(4, 0),
      Vec2(4, 3),
      Vec2(0, 3),
    ])) {
      Ok(:final value) => value,
      Err(:final error) => fail('$error'),
    };
    await repo.addRoom(
      NewRoom(
        propertyId: pid,
        name: 'Sala',
        type: RoomType.livingRoom,
        polygon: polygon,
        method: CaptureMethod.tape,
      ),
    );

    await tester.pumpWidget(app(repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apto 302'));
    await tester.pumpAndSettle();

    expect(find.text('12,00 m²'), findsOneWidget);
    expect(find.text('1 cômodo'), findsOneWidget);
    expect(find.textContaining('Medição aproximada'), findsOneWidget);
    expect(find.textContaining('Sala · 12,00 m²'), findsOneWidget);
  });

  testWidgets('tape capture of a 4 × 3 room reaches review and saves', (
    tester,
  ) async {
    // Tela de celular típica (393 × 851 dp).
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final repo = FakeRepository();
    final pid = await repo.createProperty(name: 'Apto 302');
    await tester.pumpWidget(app(repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apto 302'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novo cômodo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Medir com trena'));
    await tester.pumpAndSettle();

    for (final (i, v) in ['4', '3', '4', '3'].indexed) {
      final field = find.widgetWithText(TextField, 'Parede ${i + 1} (m)');
      await tester.scrollUntilVisible(
        field,
        80,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.enterText(field, v);
    }
    await tester.pump();
    expect(
      find.textContaining('Distância do fim ao início: 0,00 m'),
      findsOneWidget,
    );

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();
    expect(find.text('Revisar cômodo'), findsOneWidget);
    expect(find.text('12,00 m²'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Salvar'),
      80,
      scrollable: find
          .ancestor(
            of: find.byType(SwitchListTile),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    final rooms = await repo.watchRooms(pid).first;
    expect(rooms, hasLength(1));
    expect(rooms.single.areaM2, closeTo(12, 1e-6));
  });
}
