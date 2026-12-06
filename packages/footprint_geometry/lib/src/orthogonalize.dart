import 'dart:math' as math;

import 'angles.dart';
import 'geometry_failure.dart';
import 'polygon.dart';
import 'result.dart';
import 'tolerances.dart';
import 'vec2.dart';

/// Quantas vezes `mergeDistanceM` vale um "degrau" que deve ser fundido.
const double _stepMergeFactor = 5;

/// Como cada aresta foi tratada na ortogonalização.
enum EdgeSnap { orthogonal, diagonal, free }

/// Reta de suporte de uma aresta durante a reconstrução.
final class _Line {
  _Line({
    required this.point,
    required this.dir,
    required this.weight,
    required this.start,
    required this.end,
    required this.snap,
  });

  /// Um ponto da reta (ponto médio da aresta, ou média ponderada após fusão).
  final Vec2 point;

  /// Direção unitária.
  final Vec2 dir;

  /// Comprimento original (peso nas fusões).
  final double weight;

  /// Extremos originais da aresta.
  final Vec2 start;
  final Vec2 end;

  final EdgeSnap snap;

  double get originalLength => start.distanceTo(end);
}

/// Ortogonaliza um cômodo pela hipótese Manhattan World.
///
/// 1. Direção dominante θ: [dominantAngleRad] ou `dominantOrientation`
///    do próprio polígono. Num pavimento, passe o θ compartilhado.
/// 2. Cada aresta a até `orthoSnapAngleRad` de θ + k·90° é encaixada nessa
///    direção. Com [allowDiagonal], arestas a até `diagonalSnapAngleRad` de
///    θ + 45° + k·90° encaixam na diagonal. As demais ficam livres
///    (parede oblíqua ou curva mantém a direção medida).
/// 3. Cada aresta vira a reta pelo seu ponto médio na direção escolhida, e
///    cada vértice é a interseção das retas vizinhas: o polígono continua
///    fechado por construção.
/// 4. Degrau curto (aresta < 5 × `mergeDistanceM` entre duas paralelas) é
///    removido e as paralelas são fundidas. Paralelas consecutivas distantes
///    ganham uma aresta perpendicular de ligação.
/// 5. O resultado é validado de novo e a variação de área precisa ficar em
///    até `maxAreaChangeRatio`. Senão devolve [OrthoRejected] e o chamador
///    mantém o original.
///
/// Idempotente: ortogonalizar o resultado de novo não o altera (a menos de
/// erro de ponto flutuante).
///
/// Lotes não devem passar por aqui, salvo pedido explícito do usuário.
Result<Polygon, GeometryFailure> orthogonalize(
  Polygon polygon, {
  double? dominantAngleRad,
  bool allowDiagonal = false,
  Tolerances tolerances = const Tolerances(),
}) {
  final v = polygon.vertices;
  final n = v.length;
  final theta =
      dominantAngleRad ?? dominantOrientation([v], tolerances: tolerances);

  var lines = <_Line>[
    for (var i = 0; i < n; i++)
      _lineFor(v[i], v[(i + 1) % n], theta, allowDiagonal, tolerances),
  ];

  lines = _removeShortSteps(lines, tolerances);
  final merged = _mergeParallel(lines, tolerances);
  if (merged == null) return const Err(OrthoRejected());
  lines = merged;
  if (lines.length < 3) {
    return Err(OrthoRejected(cause: TooFewVertices(lines.length)));
  }

  final vertices = <Vec2>[];
  for (var i = 0; i < lines.length; i++) {
    final prev = lines[(i - 1 + lines.length) % lines.length];
    final p = _intersect(prev, lines[i], tolerances.epsilon);
    if (p == null) return const Err(OrthoRejected());
    vertices.add(p);
  }

  final rebuilt = Polygon.fromVertices(vertices, tolerances: tolerances);
  switch (rebuilt) {
    case Err(:final error):
      return Err(OrthoRejected(cause: error));
    case Ok(:final value):
      final ratio = (value.areaM2 - polygon.areaM2).abs() / polygon.areaM2;
      if (ratio > tolerances.maxAreaChangeRatio) {
        return Err(OrthoRejected(areaChangeRatio: ratio));
      }
      return Ok(value);
  }
}

_Line _lineFor(Vec2 a, Vec2 b, double theta, bool allowDiagonal, Tolerances t) {
  final d = b - a;
  final alpha = math.atan2(d.y, d.x);
  var dirAngle = alpha;
  var snap = EdgeSnap.free;

  final orthoDev = deviationFromGrid(alpha, theta, math.pi / 2);
  if (orthoDev.abs() <= t.orthoSnapAngleRad) {
    dirAngle = alpha - orthoDev;
    snap = EdgeSnap.orthogonal;
  } else if (allowDiagonal) {
    final diagDev = deviationFromGrid(alpha, theta + math.pi / 4, math.pi / 2);
    if (diagDev.abs() <= t.diagonalSnapAngleRad) {
      dirAngle = alpha - diagDev;
      snap = EdgeSnap.diagonal;
    }
  }
  return _Line(
    point: (a + b) * 0.5,
    dir: Vec2(math.cos(dirAngle), math.sin(dirAngle)),
    weight: d.length,
    start: a,
    end: b,
    snap: snap,
  );
}

bool _parallel(_Line a, _Line b) => a.dir.cross(b.dir).abs() <= 1e-9;

/// Distância entre duas retas paralelas.
double _gap(_Line a, _Line b) => a.dir.cross(b.point - a.point).abs();

/// Remove arestas curtas encaixadas entre duas paralelas de mesmo sentido
/// (degrau causado por ruído na marcação de um canto).
List<_Line> _removeShortSteps(List<_Line> input, Tolerances t) {
  final lines = List<_Line>.of(input);
  final maxStep = t.mergeDistanceM * _stepMergeFactor;
  var changed = true;
  while (changed && lines.length > 3) {
    changed = false;
    for (var i = 0; i < lines.length; i++) {
      final n = lines.length;
      final prev = lines[(i - 1 + n) % n];
      final cur = lines[i];
      final next = lines[(i + 1) % n];
      if (cur.originalLength < maxStep &&
          _parallel(prev, next) &&
          prev.dir.dot(next.dir) > 0 &&
          _gap(prev, next) < maxStep) {
        lines.removeAt(i);
        changed = true;
        break;
      }
    }
  }
  return lines;
}

/// Funde paralelas consecutivas próximas; liga as distantes com uma
/// perpendicular. Devolve `null` se houver paralelas de sentido oposto
/// (aresta que volta sobre si mesma).
List<_Line>? _mergeParallel(List<_Line> input, Tolerances t) {
  final lines = List<_Line>.of(input);
  final maxStep = t.mergeDistanceM * _stepMergeFactor;

  var changed = true;
  while (changed && lines.length >= 3) {
    changed = false;
    for (var i = 0; i < lines.length; i++) {
      final j = (i + 1) % lines.length;
      final a = lines[i];
      final b = lines[j];
      if (!_parallel(a, b)) continue;
      if (a.dir.dot(b.dir) < 0) return null;
      if (_gap(a, b) >= maxStep) continue;
      final w = a.weight + b.weight;
      final fused = _Line(
        point: (a.point * a.weight + b.point * b.weight) * (1 / w),
        dir: a.dir,
        weight: w,
        start: a.start,
        end: b.end,
        snap: a.snap,
      );
      lines[i] = fused;
      lines.removeAt(j);
      changed = true;
      break;
    }
  }

  final out = <_Line>[];
  for (var i = 0; i < lines.length; i++) {
    final a = lines[i];
    final b = lines[(i + 1) % lines.length];
    out.add(a);
    if (_parallel(a, b)) {
      // Degrau real: perpendicular passando pelo canto original.
      out.add(
        _Line(
          point: a.end,
          dir: Vec2(-a.dir.y, a.dir.x),
          weight: _gap(a, b),
          start: a.end,
          end: b.start,
          snap: a.snap,
        ),
      );
    }
  }
  return out;
}

Vec2? _intersect(_Line a, _Line b, double epsilon) {
  final denom = a.dir.cross(b.dir);
  if (denom.abs() <= epsilon) return null;
  final t = (b.point - a.point).cross(b.dir) / denom;
  return a.point + a.dir * t;
}
