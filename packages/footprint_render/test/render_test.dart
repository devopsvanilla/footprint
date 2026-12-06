import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:footprint_render/footprint_render.dart';

const rectangle = [Vec2(0, 0), Vec2(4, 0), Vec2(4, 3), Vec2(0, 3)];
const uShape = [
  Vec2(0, 0),
  Vec2(6, 0),
  Vec2(6, 5),
  Vec2(4, 5),
  Vec2(4, 2),
  Vec2(2, 2),
  Vec2(2, 5),
  Vec2(0, 5),
];

void main() {
  group('format pt-BR', () {
    test('decimal comma and thousands dot', () {
      expect(formatMeters(3.456), '3,46');
      expect(formatArea(18.4), '18,40 m²');
      expect(formatDecimalPtBr(1234567.891), '1.234.567,89');
      expect(formatDecimalPtBr(-0.001), '0,00');
      expect(formatDecimalPtBr(-12.5), '-12,50');
    });
  });

  group('buildRoomScene', () {
    test('rectangle: floor, walls, 4 dimensions, 1 label', () {
      final scene = buildRoomScene(rectangle, title: 'Sala');
      expect(scene.ofType<ScenePolygon>(), hasLength(2));
      final dims = scene.ofType<SceneDimension>().toList();
      expect(dims.map((d) => d.label), ['4,00', '3,00', '4,00', '3,00']);
      final label = scene.ofType<SceneText>().single;
      expect(label.lines, ['Sala', '12,00 m²']);
      expect(label.position.closeTo(const Vec2(2, 1.5), 0.02), isTrue);
    });

    test('dimensions sit outside the room (outward normal of CCW edge)', () {
      final scene = buildRoomScene(rectangle);
      final bottom = scene.ofType<SceneDimension>().first;
      expect(bottom.outward, const Vec2(0, -1));
      final right = scene.ofType<SceneDimension>().elementAt(1);
      expect(right.outward, const Vec2(1, 0));
    });

    test('short walls (< 30 cm) get no dimension', () {
      const notch = [
        Vec2(0, 0),
        Vec2(4, 0),
        Vec2(4, 3),
        Vec2(2.2, 3),
        Vec2(2.2, 3.2),
        Vec2(0, 3.2),
      ];
      final scene = buildRoomScene(notch);
      expect(scene.ofType<SceneDimension>(), hasLength(5));
    });

    test('label of a U-shaped room stays inside the room', () {
      final scene = buildRoomScene(uShape, title: 'Sala');
      final p = scene.ofType<SceneText>().single.position;
      expect(locatePoint(p, uShape), PointLocation.inside);
    });

    test('bounds include walls and dimensions', () {
      final scene = buildRoomScene(rectangle);
      expect(scene.bounds.minX, lessThan(-0.15 - 0.35));
      expect(scene.bounds.maxY, greaterThan(3 + 0.15 + 0.35));
    });
  });

  group('ViewportTransform', () {
    test('fit centers the bounds and inverts Y', () {
      final t = ViewportTransform.fit(
        const WorldBounds(0, 0, 4, 3),
        const Size(416, 316),
        paddingPx: 8,
      );
      expect(t.scale, 100);
      expect(t.toScreen(const Vec2(0, 0)), const Offset(8, 308));
      expect(t.toScreen(const Vec2(4, 3)), const Offset(408, 8));
    });

    test('toWorld is the inverse of toScreen', () {
      const t = ViewportTransform(scale: 37, origin: Offset(12, 400));
      const p = Vec2(1.25, -3.5);
      expect(t.toWorld(t.toScreen(p)).closeTo(p, 1e-9), isTrue);
    });

    test('zoom keeps the focal point fixed', () {
      const t = ViewportTransform(scale: 50, origin: Offset(100, 100));
      const focal = Offset(240, 180);
      final before = t.toWorld(focal);
      final after = t.zoomed(2.5, focal).toWorld(focal);
      expect(after.closeTo(before, 1e-9), isTrue);
    });
  });
}
