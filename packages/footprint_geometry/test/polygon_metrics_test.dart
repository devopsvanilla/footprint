import 'dart:math' as math;

import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('signedArea', () {
    test('rectangle 4x3 = 12 m², positive when CCW', () {
      expect(signedArea(rectangle4x3), closeTo(12, 1e-12));
    });

    test('negative when CW, same magnitude', () {
      expect(signedArea(rectangle4x3.reversed.toList()), closeTo(-12, 1e-12));
    });

    test('triangle 3-4-5 = 6 m²', () {
      expect(signedArea(triangle345), closeTo(6, 1e-12));
    });

    test('concave L = 18 m²', () {
      expect(signedArea(lShape), closeTo(18, 1e-12));
    });

    test('concave U = 24 m²', () {
      expect(signedArea(uShape), closeTo(24, 1e-12));
    });

    test('starting vertex does not matter', () {
      final rotated = [...lShape.skip(3), ...lShape.take(3)];
      expect(signedArea(rotated), closeTo(18, 1e-12));
    });

    test('fewer than 3 vertices = 0', () {
      expect(signedArea(const []), 0);
      expect(signedArea(const [Vec2(0, 0), Vec2(1, 1)]), 0);
    });

    test('stable for large (UTM-like) coordinates', () {
      const offset = Vec2(500000.123, 7500000.456);
      final far = lShape.map((p) => p + offset).toList();
      expect(signedArea(far), closeTo(18, 1e-6));
    });
  });

  group('perimeter', () {
    test('rectangle 14 m, triangle 12 m, L 20 m, U 28 m', () {
      expect(perimeter(rectangle4x3), closeTo(14, 1e-12));
      expect(perimeter(triangle345), closeTo(12, 1e-12));
      expect(perimeter(lShape), closeTo(20, 1e-12));
      expect(perimeter(uShape), closeTo(28, 1e-12));
    });

    test('fewer than 2 vertices = 0', () {
      expect(perimeter(const []), 0);
      expect(perimeter(const [Vec2(1, 1)]), 0);
    });
  });

  group('orientation helpers', () {
    test('isCounterClockwise', () {
      expect(isCounterClockwise(lShape), isTrue);
      expect(isCounterClockwise(lShape.reversed.toList()), isFalse);
    });

    test('toCounterClockwise keeps first vertex and fixes CW input', () {
      final cw = lShape.reversed.toList();
      final ccw = toCounterClockwise(cw);
      expect(ccw.first, cw.first);
      expect(signedArea(ccw), closeTo(18, 1e-12));
    });

    test('toCounterClockwise is a no-op copy for CCW input', () {
      final out = toCounterClockwise(lShape);
      expect(out, lShape);
      expect(identical(out, lShape), isFalse);
    });
  });

  group('invariants (property-based, fixed seed)', () {
    final random = math.Random(42);

    for (var run = 0; run < 50; run++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final shift = Vec2(
        (random.nextDouble() - 0.5) * 2000,
        (random.nextDouble() - 0.5) * 2000,
      );

      test('rigid motion #$run preserves area and perimeter', () {
        for (final (shape, area, per) in [
          (rectangle4x3, 12.0, 14.0),
          (lShape, 18.0, 20.0),
          (uShape, 24.0, 28.0),
        ]) {
          final moved = shape.map((p) => p.rotate(angle) + shift).toList();
          expect(signedArea(moved), closeTo(area, 1e-6));
          expect(perimeter(moved), closeTo(per, 1e-6));
        }
      });
    }
  });
}
