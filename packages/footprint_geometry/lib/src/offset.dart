import 'vec2.dart';

/// Desloca um polígono CCW para fora em [distanceM] (negativo = para dentro).
///
/// Uso típico: face externa de paredes a partir da face interna do cômodo.
/// Junção em meia-esquadria; quando a esquadria passaria de
/// `miterLimit × |distanceM|`, o canto é chanfrado (dois vértices).
///
/// Não detecta autointerseções criadas por deslocamento grande para dentro.
List<Vec2> offsetPolygon(
  List<Vec2> ccwVertices,
  double distanceM, {
  double miterLimit = 4,
}) {
  final n = ccwVertices.length;
  if (n < 3 || distanceM == 0) return List<Vec2>.of(ccwVertices);

  Vec2 outward(Vec2 a, Vec2 b) {
    final d = b - a;
    final len = d.length;
    return Vec2(d.y / len, -d.x / len);
  }

  final out = <Vec2>[];
  for (var i = 0; i < n; i++) {
    final prev = ccwVertices[(i - 1 + n) % n];
    final cur = ccwVertices[i];
    final next = ccwVertices[(i + 1) % n];
    final n1 = outward(prev, cur);
    final n2 = outward(cur, next);
    final bisector = n1 + n2;
    final bisectorLen = bisector.length;
    final cosHalf = bisectorLen / 2; // cos(metade do ângulo entre normais)
    if (cosHalf <= 1e-12 || 1 / cosHalf > miterLimit) {
      out
        ..add(cur + n1 * distanceM)
        ..add(cur + n2 * distanceM);
    } else {
      out.add(cur + bisector * (distanceM / (bisectorLen * cosHalf)));
    }
  }
  return out;
}
