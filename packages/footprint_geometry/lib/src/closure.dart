import 'geometry_failure.dart';
import 'result.dart';
import 'tolerances.dart';
import 'vec2.dart';

/// Fecha um trajeto que deveria voltar ao ponto de partida.
///
/// [path] começa no primeiro canto e termina no ponto em que o usuário voltou
/// ao início (que não é repetido de propósito: é a medição de chegada).
///
/// O erro de fechamento `e = último − primeiro` vem do drift acumulado e é
/// distribuído proporcionalmente ao comprimento percorrido (regra da bússola,
/// ou de Bowditch): `pᵢ' = pᵢ − e · Lᵢ / L_total`. O primeiro ponto não se
/// move e o último passa a coincidir com ele, sendo removido.
///
/// Se `|e|` passar de [maxGapM] (padrão `closureSnapM`), devolve [NotClosed]
/// para a interface pedir uma decisão ao usuário. Para fechar mesmo assim,
/// por escolha explícita dele, passe um [maxGapM] maior.
Result<List<Vec2>, GeometryFailure> closeTraverse(
  List<Vec2> path, {
  double? maxGapM,
  Tolerances tolerances = const Tolerances(),
}) {
  for (var i = 0; i < path.length; i++) {
    if (!path[i].isFinite) return Err(NonFiniteCoordinate(i));
  }
  // Precisa de 3 cantos + a chegada.
  if (path.length < 4) return Err(TooFewVertices(path.length - 1));

  final gap = path.last - path.first;
  final limit = maxGapM ?? tolerances.closureSnapM;
  if (gap.length > limit) return Err(NotClosed(gap.length));

  final cumulative = <double>[0];
  for (var i = 1; i < path.length; i++) {
    cumulative.add(cumulative.last + path[i].distanceTo(path[i - 1]));
  }
  final total = cumulative.last;
  if (total <= tolerances.epsilon) return const Err(TooFewVertices(1));

  return Ok([
    for (var i = 0; i < path.length - 1; i++)
      path[i] - gap * (cumulative[i] / total),
  ]);
}
