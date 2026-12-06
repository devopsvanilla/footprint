import 'dart:math' as math;

import 'package:footprint_geometry/footprint_geometry.dart';

import 'format.dart';

/// Camadas da planta (mesmos nomes nos exportadores).
enum SceneLayer { floor, walls, dimensions, labels }

/// Retângulo envolvente em metros.
final class WorldBounds {
  const WorldBounds(this.minX, this.minY, this.maxX, this.maxY);

  factory WorldBounds.fromPoints(Iterable<Vec2> points) {
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final p in points) {
      minX = math.min(minX, p.x);
      minY = math.min(minY, p.y);
      maxX = math.max(maxX, p.x);
      maxY = math.max(maxY, p.y);
    }
    if (minX > maxX) return const WorldBounds(0, 0, 1, 1);
    return WorldBounds(minX, minY, maxX, maxY);
  }

  final double minX;
  final double minY;
  final double maxX;
  final double maxY;

  double get width => maxX - minX;
  double get height => maxY - minY;
  Vec2 get center => Vec2((minX + maxX) / 2, (minY + maxY) / 2);

  WorldBounds inflate(double m) =>
      WorldBounds(minX - m, minY - m, maxX + m, maxY + m);

  @override
  bool operator ==(Object other) =>
      other is WorldBounds &&
      other.minX == minX &&
      other.minY == minY &&
      other.maxX == maxX &&
      other.maxY == maxY;

  @override
  int get hashCode => Object.hash(minX, minY, maxX, maxY);
}

/// Primitiva de cena, em metros.
sealed class ScenePrimitive {
  const ScenePrimitive(this.layer);

  final SceneLayer layer;
}

/// Polígono preenchido com um ou mais anéis (regra par-ímpar: o segundo anel
/// recorta o primeiro).
final class ScenePolygon extends ScenePrimitive {
  const ScenePolygon(super.layer, this.rings);

  final List<List<Vec2>> rings;
}

/// Cota de uma parede: de [a] a [b], desenhada a [offsetM] para fora
/// (normal externa de aresta CCW), com o texto [label].
final class SceneDimension extends ScenePrimitive {
  const SceneDimension({
    required this.a,
    required this.b,
    required this.offsetM,
    required this.label,
  }) : super(SceneLayer.dimensions);

  final Vec2 a;
  final Vec2 b;
  final double offsetM;
  final String label;

  /// Normal externa unitária (aresta CCW).
  Vec2 get outward {
    final d = b - a;
    final len = d.length;
    return len == 0 ? Vec2.zero : Vec2(d.y / len, -d.x / len);
  }
}

/// Texto de rótulo, centrado em [position]; linhas empilhadas.
final class SceneText extends ScenePrimitive {
  const SceneText(this.position, this.lines) : super(SceneLayer.labels);

  final Vec2 position;
  final List<String> lines;
}

/// Cena imutável pronta para qualquer backend (tela, SVG, PDF, DXF).
final class FloorplanScene {
  FloorplanScene(List<ScenePrimitive> primitives, this.bounds)
    : primitives = List.unmodifiable(primitives);

  final List<ScenePrimitive> primitives;
  final WorldBounds bounds;

  Iterable<T> ofType<T extends ScenePrimitive>() => primitives.whereType<T>();
}

/// Monta a cena de um cômodo.
///
/// - piso: o próprio polígono (face interna);
/// - paredes: anel entre a face interna e o deslocamento externo de
///   [wallThicknessM] (meia-esquadria);
/// - cotas: uma por parede com comprimento ≥ [minDimensionM], fora da
///   parede;
/// - rótulo: [title] e área no polo de inacessibilidade.
///
/// Os comprimentos das cotas são os da face interna (medida útil).
FloorplanScene buildRoomScene(
  List<Vec2> ccwVertices, {
  String? title,
  double wallThicknessM = 0.15,
  double minDimensionM = 0.30,
  double dimensionGapM = 0.35,
}) {
  final inner = ccwVertices;
  final outer = offsetPolygon(inner, wallThicknessM);
  final primitives = <ScenePrimitive>[
    ScenePolygon(SceneLayer.floor, [inner]),
    ScenePolygon(SceneLayer.walls, [outer, inner]),
  ];

  final n = inner.length;
  for (var i = 0; i < n; i++) {
    final a = inner[i];
    final b = inner[(i + 1) % n];
    final length = a.distanceTo(b);
    if (length < minDimensionM) continue;
    primitives.add(
      SceneDimension(
        a: a,
        b: b,
        offsetM: wallThicknessM + dimensionGapM,
        label: formatMeters(length),
      ),
    );
  }

  final area = signedArea(inner).abs();
  primitives.add(
    SceneText(poleOfInaccessibility(inner), [
      if (title != null && title.isNotEmpty) title,
      formatArea(area),
    ]),
  );

  final bounds = WorldBounds.fromPoints(outer).inflate(dimensionGapM + 0.6);
  return FloorplanScene(primitives, bounds);
}
