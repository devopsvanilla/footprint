import 'dart:math' as math;

/// Vetor/ponto 2D imutável em metros.
///
/// `x` = leste/direita, `y` = norte/frente.
final class Vec2 {
  const Vec2(this.x, this.y);

  static const Vec2 zero = Vec2(0, 0);

  final double x;
  final double y;

  Vec2 operator +(Vec2 other) => Vec2(x + other.x, y + other.y);

  Vec2 operator -(Vec2 other) => Vec2(x - other.x, y - other.y);

  Vec2 operator *(double factor) => Vec2(x * factor, y * factor);

  Vec2 operator -() => Vec2(-x, -y);

  /// Produto escalar.
  double dot(Vec2 other) => x * other.x + y * other.y;

  /// Componente z do produto vetorial (positivo = `other` à esquerda).
  double cross(Vec2 other) => x * other.y - y * other.x;

  double get lengthSquared => x * x + y * y;

  double get length => math.sqrt(lengthSquared);

  double distanceTo(Vec2 other) => (this - other).length;

  bool get isFinite => x.isFinite && y.isFinite;

  /// Rotaciona em torno da origem por [angleRad] (anti-horário).
  Vec2 rotate(double angleRad) {
    final c = math.cos(angleRad);
    final s = math.sin(angleRad);
    return Vec2(x * c - y * s, x * s + y * c);
  }

  /// Igualdade aproximada: distância euclidiana ≤ [toleranceM].
  bool closeTo(Vec2 other, double toleranceM) =>
      distanceTo(other) <= toleranceM;

  @override
  bool operator ==(Object other) =>
      other is Vec2 && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Vec2($x, $y)';
}
