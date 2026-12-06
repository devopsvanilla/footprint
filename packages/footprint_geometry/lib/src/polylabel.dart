import 'dart:math' as math;

import 'polygon_metrics.dart';
import 'vec2.dart';

/// Posição de um ponto em relação a um polígono.
enum PointLocation { inside, outside, onBoundary }

/// Ray casting com tratamento de borda (distância ≤ [epsilon]).
PointLocation locatePoint(Vec2 p, List<Vec2> polygon, {double epsilon = 1e-9}) {
  final n = polygon.length;
  var inside = false;
  for (var i = 0, j = n - 1; i < n; j = i++) {
    final a = polygon[i];
    final b = polygon[j];
    if (_segmentDistance(p, a, b) <= epsilon) return PointLocation.onBoundary;
    if ((a.y > p.y) != (b.y > p.y) &&
        p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside ? PointLocation.inside : PointLocation.outside;
}

double _segmentDistance(Vec2 p, Vec2 a, Vec2 b) {
  final ab = b - a;
  final len2 = ab.lengthSquared;
  if (len2 == 0) return p.distanceTo(a);
  final t = ((p - a).dot(ab) / len2).clamp(0.0, 1.0);
  return p.distanceTo(a + ab * t);
}

/// Distância com sinal até a borda: positiva dentro, negativa fora.
double signedDistanceToBoundary(Vec2 p, List<Vec2> polygon) {
  final n = polygon.length;
  var minDist = double.infinity;
  for (var i = 0, j = n - 1; i < n; j = i++) {
    minDist = math.min(minDist, _segmentDistance(p, polygon[i], polygon[j]));
  }
  return locatePoint(p, polygon) == PointLocation.outside ? -minDist : minDist;
}

/// Centroide de área (com ponto de referência subtraído, para estabilidade).
Vec2 polygonCentroid(List<Vec2> polygon) {
  final n = polygon.length;
  if (n == 0) return Vec2.zero;
  final o = polygon.first;
  final a2 = signedArea(polygon) * 2;
  if (a2.abs() < 1e-12) {
    var sum = Vec2.zero;
    for (final p in polygon) {
      sum = sum + p;
    }
    return sum * (1 / n);
  }
  var cx = 0.0;
  var cy = 0.0;
  for (var i = 0; i < n; i++) {
    final p = polygon[i] - o;
    final q = polygon[(i + 1) % n] - o;
    final c = p.cross(q);
    cx += (p.x + q.x) * c;
    cy += (p.y + q.y) * c;
  }
  return o + Vec2(cx / (3 * a2), cy / (3 * a2));
}

/// Polo de inacessibilidade (algoritmo *polylabel*): o ponto interno mais
/// distante da borda. Bom lugar para o rótulo de um cômodo, inclusive
/// côncavo, onde o centroide pode cair fora.
Vec2 poleOfInaccessibility(List<Vec2> polygon, {double precisionM = 0.01}) {
  if (polygon.length < 3) {
    return polygon.isEmpty ? Vec2.zero : polygon.first;
  }
  var minX = double.infinity, minY = double.infinity;
  var maxX = -double.infinity, maxY = -double.infinity;
  for (final p in polygon) {
    minX = math.min(minX, p.x);
    minY = math.min(minY, p.y);
    maxX = math.max(maxX, p.x);
    maxY = math.max(maxY, p.y);
  }
  final width = maxX - minX;
  final height = maxY - minY;
  final cellSize = math.min(width, height);
  if (cellSize <= 0) return Vec2(minX, minY);

  _Cell cell(double x, double y, double h) =>
      _Cell(Vec2(x, y), h, signedDistanceToBoundary(Vec2(x, y), polygon));

  final queue = <_Cell>[];
  final h = cellSize / 2;
  for (var x = minX; x < maxX; x += cellSize) {
    for (var y = minY; y < maxY; y += cellSize) {
      queue.add(cell(x + h, y + h, h));
    }
  }

  final c = polygonCentroid(polygon);
  var best = cell(c.x, c.y, 0);
  final boxCenter = cell(minX + width / 2, minY + height / 2, 0);
  if (boxCenter.d > best.d) best = boxCenter;

  while (queue.isNotEmpty) {
    var maxIndex = 0;
    for (var i = 1; i < queue.length; i++) {
      if (queue[i].max > queue[maxIndex].max) maxIndex = i;
    }
    final current = queue.removeAt(maxIndex);
    if (current.d > best.d) best = current;
    if (current.max - best.d <= precisionM) continue;
    final half = current.h / 2;
    final p = current.center;
    queue
      ..add(cell(p.x - half, p.y - half, half))
      ..add(cell(p.x + half, p.y - half, half))
      ..add(cell(p.x - half, p.y + half, half))
      ..add(cell(p.x + half, p.y + half, half));
  }
  return best.center;
}

final class _Cell {
  _Cell(this.center, this.h, this.d) : max = d + h * math.sqrt2;

  final Vec2 center;
  final double h;

  /// Distância do centro à borda (positiva dentro).
  final double d;

  /// Maior distância possível dentro da célula.
  final double max;
}
