import 'dart:math' as math;

import 'geometry_failure.dart';
import 'polygon_metrics.dart';
import 'predicates.dart';
import 'result.dart';
import 'tolerances.dart';
import 'vec2.dart';

/// Polígono simples, fechado, válido e em sentido anti-horário (CCW).
///
/// Só é criado por [Polygon.fromVertices], que garante as invariantes.
/// Não repete o primeiro vértice no fim.
final class Polygon {
  Polygon._(List<Vec2> vertices) : vertices = List.unmodifiable(vertices);

  /// Limpa e valida [input], devolvendo um [Polygon] ou uma falha tipada.
  ///
  /// Etapas, nesta ordem:
  /// 1. rejeita coordenadas não finitas;
  /// 2. funde vértices consecutivos a ≤ `mergeDistanceM` (inclui o fechamento
  ///    explícito, quando o último repete o primeiro);
  /// 3. remove vértices em que a parede segue reta (desvio ≤
  ///    `collinearAngleRad`);
  /// 4. exige ao menos 3 vértices;
  /// 5. rejeita autointerseção e arestas que voltam sobre si mesmas
  ///    (índices na ordem da entrada já limpa);
  /// 6. rejeita área ≤ `epsilon`;
  /// 7. normaliza para CCW, mantendo o primeiro vértice.
  ///
  /// Não fecha lacunas: fechamento automático é outra etapa do pipeline.
  static Result<Polygon, GeometryFailure> fromVertices(
    List<Vec2> input, {
    Tolerances tolerances = const Tolerances(),
  }) {
    for (var i = 0; i < input.length; i++) {
      if (!input[i].isFinite) return Err(NonFiniteCoordinate(i));
    }

    final deduped = _dedupe(input, tolerances.mergeDistanceM);
    final cleaned = _removeCollinear(deduped, tolerances.collinearAngleRad);
    if (cleaned.length < 3) return Err(TooFewVertices(cleaned.length));

    final hit = _findSelfIntersection(cleaned, tolerances);
    if (hit != null) return Err(SelfIntersecting(hit.$1, hit.$2));

    final area = signedArea(cleaned).abs();
    if (area <= tolerances.epsilon) return Err(DegenerateArea(area));

    return Ok(Polygon._(toCounterClockwise(cleaned)));
  }

  /// Vértices em sentido anti-horário. Lista imutável.
  final List<Vec2> vertices;

  /// Área em m² (sempre positiva).
  double get areaM2 => signedArea(vertices);

  /// Perímetro em metros.
  double get perimeterM => perimeter(vertices);

  /// Número de arestas (igual ao de vértices).
  int get edgeCount => vertices.length;

  @override
  String toString() => 'Polygon(${vertices.join(', ')})';
}

List<Vec2> _dedupe(List<Vec2> input, double mergeDistanceM) {
  final out = <Vec2>[];
  for (final p in input) {
    if (out.isEmpty || !out.last.closeTo(p, mergeDistanceM)) out.add(p);
  }
  while (out.length > 1 && out.last.closeTo(out.first, mergeDistanceM)) {
    out.removeLast();
  }
  return out;
}

/// Ângulo de giro (0 = segue reto, π = volta para trás) no vértice [cur].
double _turnAngle(Vec2 prev, Vec2 cur, Vec2 next) {
  final a = cur - prev;
  final b = next - cur;
  return math.atan2(a.cross(b), a.dot(b)).abs();
}

List<Vec2> _removeCollinear(List<Vec2> input, double maxAngleRad) {
  final pts = List<Vec2>.of(input);
  var changed = true;
  while (changed && pts.length >= 3) {
    changed = false;
    for (var i = 0; i < pts.length; i++) {
      final n = pts.length;
      final turn = _turnAngle(pts[(i - 1 + n) % n], pts[i], pts[(i + 1) % n]);
      if (turn <= maxAngleRad) {
        pts.removeAt(i);
        changed = true;
        break;
      }
    }
  }
  return pts;
}

(int, int)? _findSelfIntersection(List<Vec2> v, Tolerances tolerances) {
  final n = v.length;

  // Arestas adjacentes que voltam sobre si mesmas ("espinho").
  for (var i = 0; i < n; i++) {
    final turn = _turnAngle(v[(i - 1 + n) % n], v[i], v[(i + 1) % n]);
    if (turn >= math.pi - tolerances.collinearAngleRad) {
      return ((i - 1 + n) % n, i);
    }
  }

  // Arestas não adjacentes que se tocam ou se cruzam. O(n²) basta:
  // cômodos e lotes têm poucas dezenas de vértices.
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      final adjacent = j == i + 1 || (i == 0 && j == n - 1);
      if (adjacent) continue;
      if (segmentsIntersect(
        v[i],
        v[(i + 1) % n],
        v[j],
        v[(j + 1) % n],
        epsilon: tolerances.epsilon,
      )) {
        return (i, j);
      }
    }
  }
  return null;
}
