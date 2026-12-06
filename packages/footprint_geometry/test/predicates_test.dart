import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

void main() {
  group('orientation', () {
    test('CCW, CW and collinear', () {
      const a = Vec2(0, 0);
      const b = Vec2(1, 0);
      expect(orientation(a, b, const Vec2(1, 1)), 1);
      expect(orientation(a, b, const Vec2(1, -1)), -1);
      expect(orientation(a, b, const Vec2(2, 0)), 0);
    });
  });

  group('segmentsIntersect', () {
    test('proper crossing (X)', () {
      expect(
        segmentsIntersect(
          const Vec2(0, 0),
          const Vec2(2, 2),
          const Vec2(0, 2),
          const Vec2(2, 0),
        ),
        isTrue,
      );
    });

    test('parallel, disjoint', () {
      expect(
        segmentsIntersect(
          const Vec2(0, 0),
          const Vec2(2, 0),
          const Vec2(0, 1),
          const Vec2(2, 1),
        ),
        isFalse,
      );
    });

    test('touching at an endpoint (T)', () {
      expect(
        segmentsIntersect(
          const Vec2(0, 0),
          const Vec2(2, 0),
          const Vec2(1, 0),
          const Vec2(1, 2),
        ),
        isTrue,
      );
    });

    test('collinear overlapping', () {
      expect(
        segmentsIntersect(
          const Vec2(0, 0),
          const Vec2(2, 0),
          const Vec2(1, 0),
          const Vec2(3, 0),
        ),
        isTrue,
      );
    });

    test('collinear disjoint', () {
      expect(
        segmentsIntersect(
          const Vec2(0, 0),
          const Vec2(1, 0),
          const Vec2(2, 0),
          const Vec2(3, 0),
        ),
        isFalse,
      );
    });

    test('non-collinear, lines cross outside the segments', () {
      expect(
        segmentsIntersect(
          const Vec2(0, 0),
          const Vec2(1, 0),
          const Vec2(2, -1),
          const Vec2(2, 1),
        ),
        isFalse,
      );
    });
  });
}
