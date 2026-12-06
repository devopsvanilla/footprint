import 'package:footprint_geometry/footprint_geometry.dart';

import '../../projects/domain/entities.dart';

/// O que a captura entrega para o processamento.
final class RoomCaptureDraft {
  const RoomCaptureDraft({
    required this.points,
    required this.method,
    required this.returnsToStart,
  });

  /// Manual: os cantos. Trena/caminhada: o trajeto, terminando no ponto em
  /// que o usuário voltou ao início ([returnsToStart] = true).
  final List<Vec2> points;
  final CaptureMethod method;
  final bool returnsToStart;
}

/// Resultado do processamento.
final class ProcessedRoom {
  const ProcessedRoom({
    required this.polygon,
    required this.cleaned,
    required this.orthogonalized,
    this.orthoRejected,
    this.closureGapM,
  });

  /// Polígono final (ortogonalizado quando pedido e aceito).
  final Polygon polygon;

  /// Polígono fechado e validado, antes da ortogonalização.
  final Polygon cleaned;

  final bool orthogonalized;

  /// Motivo da recusa, quando a ortogonalização foi pedida e não aplicada.
  final OrthoRejected? orthoRejected;

  /// Erro de fechamento distribuído, em metros (só trena/caminhada).
  final double? closureGapM;
}

/// Pipeline: fechamento → validação → área mínima → ortogonalização.
final class ProcessRoomCapture {
  const ProcessRoomCapture({this.tolerances = const Tolerances()});

  final Tolerances tolerances;

  Result<ProcessedRoom, GeometryFailure> call(
    RoomCaptureDraft draft, {
    bool orthogonalizeWalls = true,
    bool forceClose = false,
  }) {
    var points = draft.points;
    double? gap;
    if (draft.returnsToStart) {
      if (points.length >= 2) gap = points.last.distanceTo(points.first);
      final closed = closeTraverse(
        points,
        maxGapM: forceClose ? double.infinity : null,
        tolerances: tolerances,
      );
      switch (closed) {
        case Err(:final error):
          return Err(error);
        case Ok(:final value):
          points = value;
      }
    }

    final Polygon cleaned;
    switch (Polygon.fromVertices(points, tolerances: tolerances)) {
      case Err(:final error):
        return Err(error);
      case Ok(:final value):
        cleaned = value;
    }
    if (cleaned.areaM2 < tolerances.minRoomAreaM2) {
      return Err(DegenerateArea(cleaned.areaM2));
    }

    if (!orthogonalizeWalls) {
      return Ok(
        ProcessedRoom(
          polygon: cleaned,
          cleaned: cleaned,
          orthogonalized: false,
          closureGapM: gap,
        ),
      );
    }
    return switch (orthogonalize(cleaned, tolerances: tolerances)) {
      Ok(:final value) => Ok(
        ProcessedRoom(
          polygon: value,
          cleaned: cleaned,
          orthogonalized: true,
          closureGapM: gap,
        ),
      ),
      Err(:final error) => Ok(
        ProcessedRoom(
          polygon: cleaned,
          cleaned: cleaned,
          orthogonalized: false,
          orthoRejected: error is OrthoRejected ? error : null,
          closureGapM: gap,
        ),
      ),
    };
  }
}

/// Modelos prontos para o simulador de caminhada.
enum WalkTemplate {
  rectangle([Vec2(0, 0), Vec2(4, 0), Vec2(4, 3), Vec2(0, 3)]),
  lShape([
    Vec2(0, 0),
    Vec2(6, 0),
    Vec2(6, 2),
    Vec2(3, 2),
    Vec2(3, 4),
    Vec2(0, 4),
  ]),
  uShape([
    Vec2(0, 0),
    Vec2(6, 0),
    Vec2(6, 5),
    Vec2(4, 5),
    Vec2(4, 2),
    Vec2(2, 2),
    Vec2(2, 5),
    Vec2(0, 5),
  ]),
  chamfered([Vec2(0, 0), Vec2(5, 0), Vec2(5, 3), Vec2(4, 4), Vec2(0, 4)]);

  const WalkTemplate(this.corners);

  final List<Vec2> corners;
}
