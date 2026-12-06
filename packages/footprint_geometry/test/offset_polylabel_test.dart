import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('offsetPolygon', () {
    test('rectangle 4 × 3 offset 15 cm → 4,3 × 3,3', () {
      final out = offsetPolygon(rectangle4x3, 0.15);
      expect(out, hasLength(4));
      expect(out[0].closeTo(const Vec2(-0.15, -0.15), 1e-12), isTrue);
      expect(out[2].closeTo(const Vec2(4.15, 3.15), 1e-12), isTrue);
      expect(signedArea(out), closeTo(4.3 * 3.3, 1e-9));
    });

    test('concave L keeps 6 vertices; reflex corner moves inward', () {
      final out = offsetPolygon(lShape, 0.1);
      expect(out, hasLength(6));
      // Canto reflexo (3, 2) vai para (3,1; 2,1).
      expect(out[3].closeTo(const Vec2(3.1, 2.1), 1e-12), isTrue);
    });

    test('very acute corner is beveled', () {
      const sharp = [Vec2(0, 0), Vec2(10, 0), Vec2(0, 0.5)];
      final out = offsetPolygon(sharp, 0.1);
      expect(out.length, greaterThan(3));
    });
  });

  group('locatePoint', () {
    test('inside, outside and on boundary of the U', () {
      expect(locatePoint(const Vec2(1, 1), uShape), PointLocation.inside);
      expect(locatePoint(const Vec2(3, 4), uShape), PointLocation.outside);
      expect(locatePoint(const Vec2(3, 2), uShape), PointLocation.onBoundary);
    });
  });

  group('poleOfInaccessibility', () {
    test('rectangle → its center', () {
      final p = poleOfInaccessibility(rectangle4x3, precisionM: 0.001);
      expect(p.closeTo(const Vec2(2, 1.5), 0.002), isTrue);
    });

    test('concave U: label point is inside, centroid is not', () {
      expect(
        locatePoint(polygonCentroid(uShape), uShape),
        PointLocation.outside,
      );
      final p = poleOfInaccessibility(uShape);
      expect(locatePoint(p, uShape), PointLocation.inside);
      // A base do U tem 2 m de altura: o melhor ponto fica ≥ ~0,9 m da borda.
      expect(signedDistanceToBoundary(p, uShape), greaterThan(0.9));
    });

    test('centroid of rectangle', () {
      expect(
        polygonCentroid(rectangle4x3).closeTo(const Vec2(2, 1.5), 1e-12),
        isTrue,
      );
    });
  });
}
