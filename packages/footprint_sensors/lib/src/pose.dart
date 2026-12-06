import 'package:footprint_geometry/footprint_geometry.dart';

/// Estado do rastreamento. Amostra fora de `tracking` é marcada, não
/// descartada: a interface avisa o usuário.
enum TrackingState { tracking, limited, notTracking }

/// Uma amostra de pose já projetada no plano do pavimento.
///
/// A fonte nativa entrega posição 3D do VIO (Y para cima); a conversão para
/// o plano do chão acontece num único lugar, antes de criar esta amostra.
final class PoseSample {
  const PoseSample({
    required this.timestampUs,
    required this.position,
    required this.yawRad,
    this.state = TrackingState.tracking,
  });

  /// Microssegundos desde a época Unix.
  final int timestampUs;

  /// Posição em metros no referencial local.
  final Vec2 position;

  /// Rotação em torno da vertical, em radianos (0 = eixo x, anti-horário).
  final double yawRad;

  final TrackingState state;

  Map<String, Object> toJson() => {
    't': timestampUs,
    'x': position.x,
    'y': position.y,
    'h': yawRad,
    'q': state.name,
  };

  @override
  String toString() =>
      'PoseSample(t: $timestampUs, $position, h: $yawRad, $state)';
}

/// Fonte de poses (VIO real, simulada ou replay).
///
/// O motor geométrico nunca recebe este stream: a captura converte as poses
/// em cantos marcados e só então chama o pipeline.
abstract interface class PoseSource {
  /// Poses em ordem de tempo. Termina quando a fonte para.
  Stream<PoseSample> get poses;

  Future<void> start();

  Future<void> stop();
}
