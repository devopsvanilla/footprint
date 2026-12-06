import 'vec2.dart';

/// Um trecho de parede medido com trena: comprimento e giro no canto final.
final class Leg {
  const Leg(this.lengthM, {this.turnAfterRad = 0});

  /// Comprimento da parede em metros (> 0).
  final double lengthM;

  /// Giro no canto ao fim desta parede, em radianos.
  /// Positivo = vira à esquerda (anti-horário); negativo = à direita.
  final double turnAfterRad;

  @override
  String toString() => 'Leg($lengthM, turnAfterRad: $turnAfterRad)';
}

/// Converte trechos medidos em pontos, começando em [start] com direção
/// [headingRad] (0 = eixo x).
///
/// Devolve `legs.length + 1` pontos: o início e o fim de cada trecho. Para
/// um cômodo fechado, o último ponto deve cair perto do primeiro; use
/// `closeTraverse` em seguida.
///
/// Lança [ArgumentError] se algum comprimento não for finito e positivo.
List<Vec2> traverse(
  List<Leg> legs, {
  Vec2 start = Vec2.zero,
  double headingRad = 0,
}) {
  final points = <Vec2>[start];
  var heading = headingRad;
  var current = start;
  for (var i = 0; i < legs.length; i++) {
    final leg = legs[i];
    if (!leg.lengthM.isFinite || leg.lengthM <= 0) {
      throw ArgumentError.value(leg.lengthM, 'legs[$i].lengthM');
    }
    current = current + const Vec2(1, 0).rotate(heading) * leg.lengthM;
    points.add(current);
    heading += leg.turnAfterRad;
  }
  return points;
}
