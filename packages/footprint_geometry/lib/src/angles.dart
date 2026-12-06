import 'dart:math' as math;

import 'tolerances.dart';
import 'vec2.dart';

/// Normaliza [angleRad] para o intervalo (-π, π].
double normalizeAngle(double angleRad) {
  var a = angleRad % (2 * math.pi); // [0, 2π)
  if (a > math.pi) a -= 2 * math.pi;
  return a;
}

/// Desvio de [angleRad] até o múltiplo de [periodRad] mais próximo de
/// [referenceRad]. Resultado em [-period/2, period/2].
double deviationFromGrid(
  double angleRad,
  double referenceRad,
  double periodRad,
) {
  final rel = angleRad - referenceRad;
  return rel - periodRad * (rel / periodRad).roundToDouble();
}

/// Direção dominante (Manhattan World) das arestas de um ou mais anéis.
///
/// Média circular ponderada pelo comprimento no espaço de ângulo ×4 (as quatro
/// direções 0°, 90°, 180° e 270° são equivalentes). Depois refina usando só as
/// arestas a até `orthoSnapAngleRad` da estimativa, para que paredes oblíquas
/// não puxem o resultado. Devolve um ângulo em [-π/4, π/4).
///
/// Para um pavimento, passe os anéis de todos os cômodos (orientação
/// compartilhada).
double dominantOrientation(
  Iterable<List<Vec2>> rings, {
  Tolerances tolerances = const Tolerances(),
}) {
  final edges = <(double angle, double length)>[];
  for (final ring in rings) {
    final n = ring.length;
    if (n < 2) continue;
    for (var i = 0; i < n; i++) {
      final d = ring[(i + 1) % n] - ring[i];
      final len = d.length;
      if (len > tolerances.epsilon) edges.add((math.atan2(d.y, d.x), len));
    }
  }
  if (edges.isEmpty) return 0;

  var theta = _mean4(edges, tolerances.epsilon) ?? 0;
  for (var iteration = 0; iteration < 3; iteration++) {
    final near = [
      for (final e in edges)
        if (deviationFromGrid(e.$1, theta, math.pi / 2).abs() <=
            tolerances.orthoSnapAngleRad)
          e,
    ];
    if (near.isEmpty) break;
    theta = _mean4(near, tolerances.epsilon) ?? theta;
  }
  return _wrapQuarter(theta);
}

double? _mean4(List<(double, double)> edges, double epsilon) {
  var s = 0.0;
  var c = 0.0;
  for (final (angle, length) in edges) {
    s += length * math.sin(4 * angle);
    c += length * math.cos(4 * angle);
  }
  if (s.abs() <= epsilon && c.abs() <= epsilon) return null;
  return math.atan2(s, c) / 4;
}

/// Leva [angleRad] para [-π/4, π/4).
double _wrapQuarter(double angleRad) {
  const q = math.pi / 2;
  var a = angleRad % q; // [0, π/2)
  if (a >= q / 2) a -= q;
  return a;
}
