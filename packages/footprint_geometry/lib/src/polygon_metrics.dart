import 'vec2.dart';

/// Área com sinal pela fórmula de Shoelace, em m².
///
/// Positiva para sentido anti-horário (CCW). Subtrai o primeiro vértice antes
/// de somar para evitar cancelamento numérico com coordenadas grandes.
/// [vertices] não deve repetir o primeiro ponto no fim.
double signedArea(List<Vec2> vertices) {
  if (vertices.length < 3) return 0;
  final origin = vertices.first;
  var sum = 0.0;
  for (var i = 1; i < vertices.length - 1; i++) {
    final a = vertices[i] - origin;
    final b = vertices[i + 1] - origin;
    sum += a.cross(b);
  }
  return sum / 2;
}

/// Área absoluta em m².
double polygonArea(List<Vec2> vertices) => signedArea(vertices).abs();

/// Perímetro em metros, incluindo a aresta de fechamento.
double perimeter(List<Vec2> vertices) {
  if (vertices.length < 2) return 0;
  var sum = 0.0;
  for (var i = 0; i < vertices.length; i++) {
    sum += vertices[i].distanceTo(vertices[(i + 1) % vertices.length]);
  }
  return sum;
}

/// Se o polígono está em sentido anti-horário.
bool isCounterClockwise(List<Vec2> vertices) => signedArea(vertices) > 0;

/// Cópia do polígono em sentido anti-horário, mantendo o primeiro vértice.
List<Vec2> toCounterClockwise(List<Vec2> vertices) {
  if (vertices.length < 3 || isCounterClockwise(vertices)) {
    return List<Vec2>.of(vertices);
  }
  return <Vec2>[vertices.first, ...vertices.skip(1).toList().reversed];
}
