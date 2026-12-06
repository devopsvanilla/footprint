import 'vec2.dart';

/// Orientação do trio (a, b, c): 1 = anti-horário, -1 = horário, 0 = colinear.
///
/// [epsilon] é aplicado ao produto vetorial (unidade: m²).
int orientation(Vec2 a, Vec2 b, Vec2 c, {double epsilon = 1e-9}) {
  final value = (b - a).cross(c - a);
  if (value > epsilon) return 1;
  if (value < -epsilon) return -1;
  return 0;
}

/// Se [p] está sobre o segmento [a]–[b], assumindo os três colineares.
bool _onSegment(Vec2 a, Vec2 b, Vec2 p, double epsilon) =>
    p.x <= (a.x > b.x ? a.x : b.x) + epsilon &&
    p.x >= (a.x < b.x ? a.x : b.x) - epsilon &&
    p.y <= (a.y > b.y ? a.y : b.y) + epsilon &&
    p.y >= (a.y < b.y ? a.y : b.y) - epsilon;

/// Se os segmentos [p1]–[p2] e [q1]–[q2] se tocam ou se cruzam
/// (inclui toque em ponta e sobreposição colinear).
bool segmentsIntersect(
  Vec2 p1,
  Vec2 p2,
  Vec2 q1,
  Vec2 q2, {
  double epsilon = 1e-9,
}) {
  final o1 = orientation(p1, p2, q1, epsilon: epsilon);
  final o2 = orientation(p1, p2, q2, epsilon: epsilon);
  final o3 = orientation(q1, q2, p1, epsilon: epsilon);
  final o4 = orientation(q1, q2, p2, epsilon: epsilon);

  if (o1 != o2 && o3 != o4 && o1 != 0 && o2 != 0 && o3 != 0 && o4 != 0) {
    return true;
  }
  if (o1 == 0 && _onSegment(p1, p2, q1, epsilon)) return true;
  if (o2 == 0 && _onSegment(p1, p2, q2, epsilon)) return true;
  if (o3 == 0 && _onSegment(q1, q2, p1, epsilon)) return true;
  if (o4 == 0 && _onSegment(q1, q2, p2, epsilon)) return true;
  return false;
}
