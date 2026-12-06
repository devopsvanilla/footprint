import 'dart:math' as math;

import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

import 'support.dart';

const double deg = math.pi / 180;

Polygon ortho(List<Vec2> pts, {bool allowDiagonal = false}) => expectOk(
  orthogonalize(
    expectOk(Polygon.fromVertices(pts)),
    allowDiagonal: allowDiagonal,
  ),
);

void main() {
  group('dominantOrientation', () {
    test('axis-aligned rectangle → 0', () {
      expect(dominantOrientation([rectangle4x3]), closeTo(0, 1e-12));
    });

    test('rectangle rotated 17° → 17°', () {
      final r = transform(rectangle4x3, 17 * deg);
      expect(dominantOrientation([r]), closeTo(17 * deg, 1e-12));
    });

    test('rotation of 80° is the same grid as -10°', () {
      final r = transform(lShape, 80 * deg);
      expect(dominantOrientation([r]), closeTo(-10 * deg, 1e-12));
    });

    test('a 45° wall does not pull the estimate', () {
      // Retângulo 5 × 4 com canto chanfrado 1 × 1 a 45°.
      const chamfer = [
        Vec2(0, 0),
        Vec2(5, 0),
        Vec2(5, 3),
        Vec2(4, 4),
        Vec2(0, 4),
      ];
      expect(dominantOrientation([chamfer]), closeTo(0, 1e-12));
    });
  });

  group('orthogonalize — sensor noise (σ 2 cm and 5 cm, fixed seeds)', () {
    for (final sigma in [0.02, 0.05]) {
      for (final (name, shape, area) in [
        ('rectangle', rectangle4x3, 12.0),
        ('L', lShape, 18.0),
        ('U', uShape, 24.0),
      ]) {
        test('$name rotated 17°, σ = ${sigma * 100} cm, 20 seeds', () {
          // As plantas são demonstrações aproximadas: o que importa é a
          // forma (90° exatos, mesmas paredes, orientação certa). A área só
          // precisa ficar plausível:
          // - variação contra a entrada ruidosa < 5% em cada semente;
          // - erro médio contra a área real < 5%.
          var sumAbsError = 0.0;
          for (var seed = 0; seed < 20; seed++) {
            final g = Gaussian(seed);
            final noisy = [
              for (final p in transform(shape, 17 * deg)) g.jitter(p, sigma),
            ];
            final input = expectOk(Polygon.fromVertices(noisy));
            final result = expectOk(orthogonalize(input));
            expect(result.edgeCount, shape.length, reason: 'seed $seed');
            expect(maxRightAngleError(result.vertices), lessThan(1e-9));
            expect(
              (result.areaM2 - input.areaM2).abs() / input.areaM2,
              lessThan(0.05),
              reason: 'seed $seed',
            );
            sumAbsError += (result.areaM2 - area).abs() / area;
            final theta = dominantOrientation([result.vertices]);
            expect(theta, closeTo(17 * deg, 2 * deg), reason: 'seed $seed');
          }
          expect(sumAbsError / 20, lessThan(0.05));
        });
      }
    }
  });

  group('orthogonalize — non-orthogonal walls are kept', () {
    test('45° wall stays free when diagonal snapping is off', () {
      const chamfer = [
        Vec2(0, 0),
        Vec2(5, 0),
        Vec2(5, 3),
        Vec2(4, 4),
        Vec2(0, 4),
      ];
      final result = ortho(chamfer);
      expect(result.edgeCount, 5);
      // 20 − 0,5 (triângulo 1 × 1 / 2) = 19,5 m²
      expect(result.areaM2, closeTo(19.5, 1e-9));
    });

    test('noisy 45° wall snaps to exactly 45° when diagonal is on', () {
      final g = Gaussian(7);
      final noisy = [
        for (final p in const [
          Vec2(0, 0),
          Vec2(5, 0),
          Vec2(5, 3),
          Vec2(4, 4),
          Vec2(0, 4),
        ])
          g.jitter(p, 0.01),
      ];
      final result = ortho(noisy, allowDiagonal: true);
      final v = result.vertices;
      final theta = dominantOrientation([v]);
      for (var i = 0; i < v.length; i++) {
        final d = v[(i + 1) % v.length] - v[i];
        final dev = deviationFromGrid(math.atan2(d.y, d.x), theta, math.pi / 4);
        expect(dev.abs(), lessThan(1e-9));
      }
    });

    test('trapezoidal lot is not forced to 90°', () {
      // Laterais a ~11,3° e ~14,9° da vertical: fora dos 8° de tolerância.
      const lot = [Vec2(0, 0), Vec2(12, 0), Vec2(8, 15), Vec2(3, 15)];
      final result = ortho(lot);
      // Trapézio (12 + 5) / 2 × 15 = 127,5 m², preservado.
      expect(result.areaM2, closeTo(127.5, 1e-9));
      for (final p in lot) {
        expect(result.vertices.any((q) => q.closeTo(p, 1e-9)), isTrue);
      }
    });
  });

  group('orthogonalize — steps', () {
    test('small 5 cm step is merged into one wall', () {
      // 6 × 4 com degrau de 5 cm no meio da parede de baixo.
      // Área original: 24 − 3 × 0,05 = 23,85 m².
      // Paredes de baixo fundidas em y = (0 × 3 + 0,05 × 3) / 6 = 0,025:
      // 6 × (4 − 0,025) = 23,85 m².
      const stepped = [
        Vec2(0, 0),
        Vec2(3, 0),
        Vec2(3, 0.05),
        Vec2(6, 0.05),
        Vec2(6, 4),
        Vec2(0, 4),
      ];
      final result = ortho(stepped);
      expect(result.edgeCount, 4);
      expect(result.areaM2, closeTo(23.85, 1e-9));
    });

    test('large 40 cm step is a real wall and is kept', () {
      const stepped = [
        Vec2(0, 0),
        Vec2(3, 0),
        Vec2(3, 0.4),
        Vec2(6, 0.4),
        Vec2(6, 4),
        Vec2(0, 4),
      ];
      final result = ortho(stepped);
      expect(result.edgeCount, 6);
      expect(result.areaM2, closeTo(24 - 3 * 0.4, 1e-9));
    });
  });

  group('orthogonalize — properties', () {
    test('idempotent: ortho(ortho(p)) == ortho(p)', () {
      for (var seed = 0; seed < 20; seed++) {
        final g = Gaussian(100 + seed);
        final noisy = [
          for (final p in transform(uShape, 33 * deg)) g.jitter(p, 0.05),
        ];
        final once = ortho(noisy);
        final twice = expectOk(orthogonalize(once));
        expect(twice.edgeCount, once.edgeCount);
        for (var i = 0; i < once.edgeCount; i++) {
          expect(
            twice.vertices[i].closeTo(once.vertices[i], 1e-9),
            isTrue,
            reason: 'seed $seed, vertex $i',
          );
        }
      }
    });

    test('large coordinates (+500 000 m) give the same result', () {
      final g = Gaussian(3);
      final noisy = [for (final p in lShape) g.jitter(p, 0.03)];
      final far = [for (final p in noisy) p + const Vec2(500000, 500000)];
      expect(ortho(far).areaM2, closeTo(ortho(noisy).areaM2, 1e-6));
    });

    test('shared dominant angle is respected', () {
      final polygon = expectOk(
        Polygon.fromVertices(transform(rectangle4x3, 3 * deg)),
      );
      final result = expectOk(orthogonalize(polygon, dominantAngleRad: 0));
      final d = result.vertices[1] - result.vertices[0];
      expect(math.atan2(d.y, d.x).abs() % (math.pi / 2), closeTo(0, 1e-9));
    });

    test('rejects when area would change more than maxAreaChangeRatio', () {
      final polygon = expectOk(
        Polygon.fromVertices(transform(rectangle4x3, 7 * deg)),
      );
      // θ forçado a 0 com tolerância de 8°: encaixa, mas área muda pouco;
      // com limite 0,1% a recusa é obrigatória.
      final result = orthogonalize(
        polygon,
        dominantAngleRad: 0,
        tolerances: const Tolerances(maxAreaChangeRatio: 0.001),
      );
      expect(expectErrOf(result), isA<OrthoRejected>());
    });
  });
}
