import 'dart:math' as math;

import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:test/test.dart';

/// Extrai o valor de um [Ok] ou falha o teste.
Polygon expectOk(Result<Polygon, GeometryFailure> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final error) => fail('esperava Ok, veio $error'),
};

/// Extrai a falha de um [Err] ou falha o teste.
GeometryFailure expectErr(Result<Polygon, GeometryFailure> result) =>
    switch (result) {
      Ok(:final value) => fail('esperava Err, veio $value'),
      Err(:final error) => error,
    };

/// Retângulo 4 × 3 m, CCW. Área 12 m², perímetro 14 m.
const rectangle4x3 = [Vec2(0, 0), Vec2(4, 0), Vec2(4, 3), Vec2(0, 3)];

/// L: 6 × 4 m menos o canto 3 × 2 m. Área 24 − 6 = 18 m².
/// Perímetro 6 + 2 + 3 + 2 + 3 + 4 = 20 m.
const lShape = [
  Vec2(0, 0),
  Vec2(6, 0),
  Vec2(6, 2),
  Vec2(3, 2),
  Vec2(3, 4),
  Vec2(0, 4),
];

/// U: 6 × 5 m com reentrância central de 2 × 3 m. Área 30 − 6 = 24 m².
/// Perímetro 6 + 5 + 2 + 3 + 2 + 3 + 2 + 5 = 28 m.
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

/// Triângulo retângulo 3-4-5. Área 6 m², perímetro 12 m.
const triangle345 = [Vec2(0, 0), Vec2(4, 0), Vec2(0, 3)];

/// Gerador gaussiano determinístico (Box–Muller) com semente fixa.
final class Gaussian {
  Gaussian(int seed) : _random = math.Random(seed);

  final math.Random _random;

  double next(double sigma) {
    final u1 = 1 - _random.nextDouble(); // (0, 1]
    final u2 = _random.nextDouble();
    return sigma * math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }

  Vec2 jitter(Vec2 p, double sigma) =>
      Vec2(p.x + next(sigma), p.y + next(sigma));
}

/// Aplica rotação [angleRad] e translação [offset] a todos os pontos.
List<Vec2> transform(
  List<Vec2> pts,
  double angleRad, [
  Vec2 offset = Vec2.zero,
]) => [for (final p in pts) p.rotate(angleRad) + offset];

/// Extrai o valor de um [Ok] genérico ou falha o teste.
T expectOkOf<T>(Result<T, GeometryFailure> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final error) => fail('esperava Ok, veio $error'),
};

/// Extrai a falha de um [Err] genérico ou falha o teste.
GeometryFailure expectErrOf<T>(Result<T, GeometryFailure> result) =>
    switch (result) {
      Ok(:final value) => fail('esperava Err, veio $value'),
      Err(:final error) => error,
    };

/// Maior |cos| entre arestas consecutivas que deveriam ser perpendiculares.
/// Ignora pares cujo ângulo não está perto de 90° (ex.: paredes a 45°).
double maxRightAngleError(List<Vec2> v) {
  var worst = 0.0;
  for (var i = 0; i < v.length; i++) {
    final a = v[(i + 1) % v.length] - v[i];
    final b = v[(i + 2) % v.length] - v[(i + 1) % v.length];
    final cos = a.dot(b) / (a.length * b.length);
    if (cos.abs() < 0.2) worst = math.max(worst, cos.abs());
  }
  return worst;
}
