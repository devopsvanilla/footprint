/// Falhas tipadas do motor geométrico. Nunca corrigir em silêncio.
sealed class GeometryFailure {
  const GeometryFailure();
}

/// Menos de 3 vértices distintos após limpeza.
final class TooFewVertices extends GeometryFailure {
  const TooFewVertices(this.count);

  final int count;

  @override
  String toString() => 'TooFewVertices(count: $count)';
}

/// Coordenada NaN ou infinita no índice [index] da entrada.
final class NonFiniteCoordinate extends GeometryFailure {
  const NonFiniteCoordinate(this.index);

  final int index;

  @override
  String toString() => 'NonFiniteCoordinate(index: $index)';
}

/// As arestas [edgeA] e [edgeB] se cruzam ou se sobrepõem.
///
/// Aresta `i` liga o vértice `i` ao vértice `i + 1` (com volta ao início),
/// nos índices do polígono já limpo.
final class SelfIntersecting extends GeometryFailure {
  const SelfIntersecting(this.edgeA, this.edgeB);

  final int edgeA;
  final int edgeB;

  @override
  String toString() => 'SelfIntersecting(edgeA: $edgeA, edgeB: $edgeB)';
}

/// Área nula ou desprezível.
final class DegenerateArea extends GeometryFailure {
  const DegenerateArea(this.areaM2);

  final double areaM2;

  @override
  String toString() => 'DegenerateArea(areaM2: $areaM2)';
}

/// O trajeto não volta ao início: a distância último→primeiro ([gapM])
/// passa do limite de fechamento automático.
final class NotClosed extends GeometryFailure {
  const NotClosed(this.gapM);

  final double gapM;

  @override
  String toString() => 'NotClosed(gapM: $gapM)';
}

/// A ortogonalização foi recusada; o chamador deve manter o polígono original.
///
/// [areaChangeRatio] é a variação relativa de área que a ortogonalização
/// causaria, ou `null` quando a recusa veio de geometria inválida ([cause]).
final class OrthoRejected extends GeometryFailure {
  const OrthoRejected({this.areaChangeRatio, this.cause});

  final double? areaChangeRatio;
  final GeometryFailure? cause;

  @override
  String toString() =>
      'OrthoRejected(areaChangeRatio: $areaChangeRatio, cause: $cause)';
}
