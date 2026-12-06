import 'dart:math' as math;

import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('closeTraverse', () {
    test('distributes the closure error along the path (Bowditch)', () {
      // Retângulo 4 × 3 caminhado com chegada em (0,2; 0,1).
      // e = (0,2; 0,1), |e| = √0,05 ≈ 0,2236 m < 0,30 m → fecha.
      // L = 0, 4, 7, 11 e, até a chegada, 11 + |(0,2; −2,9)| = 11 + √8,45.
      const path = [
        Vec2(0, 0),
        Vec2(4, 0),
        Vec2(4, 3),
        Vec2(0, 3),
        Vec2(0.2, 0.1),
      ];
      final closed = expectOkOf(closeTraverse(path));
      final total = 11 + math.sqrt(8.45);
      const e = Vec2(0.2, 0.1);

      expect(closed, hasLength(4));
      expect(closed[0], const Vec2(0, 0)); // primeiro ponto não se move
      expect(
        closed[1].closeTo(const Vec2(4, 0) - e * (4 / total), 1e-12),
        isTrue,
      );
      expect(
        closed[2].closeTo(const Vec2(4, 3) - e * (7 / total), 1e-12),
        isTrue,
      );
      expect(
        closed[3].closeTo(const Vec2(0, 3) - e * (11 / total), 1e-12),
        isTrue,
      );
    });

    test('closes just below closureSnap', () {
      final path = [...rectangle4x3, const Vec2(0, 0.29)];
      expect(expectOkOf(closeTraverse(path)), hasLength(4));
    });

    test('refuses just above closureSnap with typed NotClosed', () {
      final path = [...rectangle4x3, const Vec2(0, 0.31)];
      final error = expectErrOf(closeTraverse(path));
      expect(error, isA<NotClosed>());
      expect((error as NotClosed).gapM, closeTo(0.31, 1e-12));
    });

    test('closes a larger gap only when the caller explicitly allows it', () {
      final path = [...rectangle4x3, const Vec2(0, 0.5)];
      expect(expectOkOf(closeTraverse(path, maxGapM: 1)), hasLength(4));
    });

    test('exact return closes without moving anything', () {
      final path = [...rectangle4x3, const Vec2(0, 0)];
      final closed = expectOkOf(closeTraverse(path));
      expect(closed, rectangle4x3);
    });

    test('needs 3 corners plus the arrival', () {
      const path = [Vec2(0, 0), Vec2(1, 0), Vec2(0, 0)];
      expect(expectErrOf(closeTraverse(path)), isA<TooFewVertices>());
    });

    test('rejects NaN', () {
      const path = [Vec2(0, 0), Vec2(1, 0), Vec2(double.nan, 1), Vec2(0, 0)];
      expect(expectErrOf(closeTraverse(path)), isA<NonFiniteCoordinate>());
    });

    test('closed result becomes a valid polygon', () {
      final path = [...lShape, const Vec2(0.1, -0.1)];
      final closed = expectOkOf(closeTraverse(path));
      final polygon = expectOk(Polygon.fromVertices(closed));
      // e = (0,1; −0,1): cada canto anda no máximo |e| ≈ 0,14 m.
      // Variação de área fica abaixo de 2% (0,36 m²).
      expect(polygon.areaM2, closeTo(18, 0.36));
    });
  });

  group('traverse', () {
    test('rectangle from tape measurements returns to the start', () {
      const left = math.pi / 2;
      final pts = traverse(const [
        Leg(4, turnAfterRad: left),
        Leg(3, turnAfterRad: left),
        Leg(4, turnAfterRad: left),
        Leg(3),
      ]);
      expect(pts, hasLength(5));
      expect(pts[2].closeTo(const Vec2(4, 3), 1e-12), isTrue);
      expect(pts.last.closeTo(Vec2.zero, 1e-12), isTrue);
    });

    test('right turns walk clockwise; polygon is normalized to CCW', () {
      const right = -math.pi / 2;
      final pts = traverse(const [
        Leg(4, turnAfterRad: right),
        Leg(3, turnAfterRad: right),
        Leg(4, turnAfterRad: right),
        Leg(3),
      ]);
      final closed = expectOkOf(closeTraverse(pts));
      final polygon = expectOk(Polygon.fromVertices(closed));
      expect(polygon.areaM2, closeTo(12, 1e-9));
      expect(polygon.perimeterM, closeTo(14, 1e-9));
    });

    test('rejects non-positive length', () {
      expect(() => traverse(const [Leg(0)]), throwsArgumentError);
      expect(() => traverse(const [Leg(double.nan)]), throwsArgumentError);
    });
  });
}
