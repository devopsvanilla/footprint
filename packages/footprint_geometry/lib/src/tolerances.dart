import 'dart:math' as math;

const double _degToRad = math.pi / 180;

/// Única fonte de tolerâncias geométricas do projeto.
///
/// Valores padrão são ponto de partida e devem ser calibrados com caminhadas
/// reais. Ver skill `spatial-geometry-engine`.
final class Tolerances {
  const Tolerances({
    this.epsilon = 1e-9,
    this.mergeDistanceM = 0.02,
    this.closureSnapM = 0.30,
    this.orthoSnapAngleRad = 8 * _degToRad,
    this.diagonalSnapAngleRad = 5 * _degToRad,
    this.collinearAngleRad = 3 * _degToRad,
    this.maxAreaChangeRatio = 0.05,
    this.minRoomAreaM2 = 0.5,
    this.maxWallThicknessM = 0.40,
  });

  /// Comparações numéricas genéricas.
  final double epsilon;

  /// Vértices a esta distância ou menos são considerados o mesmo ponto.
  final double mergeDistanceM;

  /// Distância máxima último→primeiro vértice para fechar automaticamente.
  final double closureSnapM;

  /// Desvio máximo para encaixar uma aresta em múltiplo de 90°.
  final double orthoSnapAngleRad;

  /// Desvio máximo para encaixar uma aresta em 45° (quando habilitado).
  final double diagonalSnapAngleRad;

  /// Ângulo de desvio máximo para fundir arestas consecutivas quase colineares.
  final double collinearAngleRad;

  /// Variação relativa máxima de área aceita após ortogonalização.
  final double maxAreaChangeRatio;

  /// Área mínima de um cômodo.
  final double minRoomAreaM2;

  /// Distância máxima entre faces para tratar como parede compartilhada.
  final double maxWallThicknessM;
}
