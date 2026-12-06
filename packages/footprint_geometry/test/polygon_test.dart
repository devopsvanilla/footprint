import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('Polygon.fromVertices — valid input', () {
    test('rectangle', () {
      final p = expectOk(Polygon.fromVertices(rectangle4x3));
      expect(p.edgeCount, 4);
      expect(p.areaM2, closeTo(12, 1e-12));
      expect(p.perimeterM, closeTo(14, 1e-12));
    });

    test('concave L and U are accepted', () {
      expect(expectOk(Polygon.fromVertices(lShape)).areaM2, closeTo(18, 1e-12));
      expect(expectOk(Polygon.fromVertices(uShape)).areaM2, closeTo(24, 1e-12));
    });

    test('CW input is normalized to CCW, keeping the first vertex', () {
      final cw = lShape.reversed.toList();
      final p = expectOk(Polygon.fromVertices(cw));
      expect(isCounterClockwise(p.vertices), isTrue);
      expect(p.vertices.first, cw.first);
      expect(p.areaM2, closeTo(18, 1e-12));
    });

    test('explicitly closed input (first repeated at end) is accepted', () {
      final p = expectOk(
        Polygon.fromVertices([...rectangle4x3, rectangle4x3.first]),
      );
      expect(p.edgeCount, 4);
    });

    test('consecutive duplicates and near-duplicates (< 2 cm) are merged', () {
      final p = expectOk(
        Polygon.fromVertices(const [
          Vec2(0, 0),
          Vec2(0, 0),
          Vec2(4, 0),
          Vec2(4.01, 0.005),
          Vec2(4, 3),
          Vec2(0, 3),
        ]),
      );
      expect(p.edgeCount, 4);
    });

    test('collinear midpoints are removed', () {
      final p = expectOk(
        Polygon.fromVertices(const [
          Vec2(0, 0),
          Vec2(2, 0),
          Vec2(4, 0),
          Vec2(4, 3),
          Vec2(0, 3),
        ]),
      );
      expect(p.edgeCount, 4);
      expect(p.areaM2, closeTo(12, 1e-12));
    });

    test('45° wall is preserved (not a collinear vertex)', () {
      // Retângulo 4x3 com canto chanfrado 1x1: 12 − 0,5 = 11,5 m².
      final p = expectOk(
        Polygon.fromVertices(const [
          Vec2(0, 0),
          Vec2(4, 0),
          Vec2(4, 2),
          Vec2(3, 3),
          Vec2(0, 3),
        ]),
      );
      expect(p.edgeCount, 5);
      expect(p.areaM2, closeTo(11.5, 1e-12));
    });

    test('vertices list is unmodifiable', () {
      final p = expectOk(Polygon.fromVertices(rectangle4x3));
      expect(() => p.vertices.add(Vec2.zero), throwsUnsupportedError);
    });
  });

  group('Polygon.fromVertices — invalid input', () {
    test('fewer than 3 vertices', () {
      expect(
        expectErr(Polygon.fromVertices(const [Vec2(0, 0), Vec2(1, 0)])),
        isA<TooFewVertices>().having((f) => f.count, 'count', 2),
      );
      expect(expectErr(Polygon.fromVertices(const [])), isA<TooFewVertices>());
    });

    test('all points collinear', () {
      expect(
        expectErr(
          Polygon.fromVertices(const [Vec2(0, 0), Vec2(1, 0), Vec2(2, 0)]),
        ),
        isA<TooFewVertices>(),
      );
    });

    test('three distinct points collapse after merging duplicates', () {
      expect(
        expectErr(
          Polygon.fromVertices(const [Vec2(0, 0), Vec2(0.01, 0), Vec2(1, 1)]),
        ),
        isA<TooFewVertices>(),
      );
    });

    test('bowtie is self-intersecting, not a zero-area polygon', () {
      expect(
        expectErr(
          Polygon.fromVertices(const [
            Vec2(0, 0),
            Vec2(2, 2),
            Vec2(2, 0),
            Vec2(0, 2),
          ]),
        ),
        isA<SelfIntersecting>()
            .having((f) => f.edgeA, 'edgeA', 0)
            .having((f) => f.edgeB, 'edgeB', 2),
      );
    });

    test('vertex touching a non-adjacent edge is self-intersecting', () {
      // O vértice (2, 0) do "dente" toca a aresta inferior.
      expect(
        expectErr(
          Polygon.fromVertices(const [
            Vec2(0, 0),
            Vec2(4, 0),
            Vec2(4, 3),
            Vec2(2, 0),
            Vec2(0, 3),
          ]),
        ),
        isA<SelfIntersecting>(),
      );
    });

    test('spike (edge folding back on itself) is rejected', () {
      expect(
        expectErr(
          Polygon.fromVertices(const [
            Vec2(0, 0),
            Vec2(4, 0),
            Vec2(6, 0),
            Vec2(4, 0.0000001),
            Vec2(4, 3),
            Vec2(0, 3),
          ]),
        ),
        isA<SelfIntersecting>(),
      );
    });

    test('NaN coordinate', () {
      expect(
        expectErr(
          Polygon.fromVertices(const [
            Vec2(0, 0),
            Vec2(double.nan, 0),
            Vec2(1, 1),
          ]),
        ),
        isA<NonFiniteCoordinate>().having((f) => f.index, 'index', 1),
      );
    });
  });
}
