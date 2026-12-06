import 'dart:math' as math;

import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

void main() {
  group('Vec2', () {
    test('arithmetic', () {
      const a = Vec2(1, 2);
      const b = Vec2(3, -1);
      expect(a + b, const Vec2(4, 1));
      expect(a - b, const Vec2(-2, 3));
      expect(a * 2, const Vec2(2, 4));
      expect(-a, const Vec2(-1, -2));
    });

    test('dot and cross', () {
      const ex = Vec2(1, 0);
      const ey = Vec2(0, 1);
      expect(ex.dot(ey), 0);
      expect(ex.cross(ey), 1); // ey à esquerda de ex
      expect(ey.cross(ex), -1);
    });

    test('length of 3-4-5 vector is 5', () {
      expect(const Vec2(3, 4).length, 5);
      expect(const Vec2(1, 1).distanceTo(const Vec2(4, 5)), 5);
    });

    test('rotate 90° CCW maps x axis to y axis', () {
      final r = const Vec2(1, 0).rotate(math.pi / 2);
      expect(r.closeTo(const Vec2(0, 1), 1e-12), isTrue);
    });

    test('isFinite rejects NaN and infinity', () {
      expect(const Vec2(1, 2).isFinite, isTrue);
      expect(const Vec2(double.nan, 0).isFinite, isFalse);
      expect(const Vec2(0, double.infinity).isFinite, isFalse);
    });

    test('equality and hashCode', () {
      expect(const Vec2(1, 2), const Vec2(1, 2));
      expect(const Vec2(1, 2).hashCode, const Vec2(1, 2).hashCode);
      expect(const Vec2(1, 2) == const Vec2(2, 1), isFalse);
    });
  });
}
