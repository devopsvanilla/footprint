import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:footprint_geometry/footprint_geometry.dart';

import 'scene.dart';
import 'viewport_transform.dart';

/// Cores semânticas da planta.
@immutable
class FloorplanStyle {
  const FloorplanStyle({
    required this.floor,
    required this.wall,
    required this.dimension,
    required this.label,
    this.labelFontSize = 14,
    this.dimensionFontSize = 11,
  });

  final Color floor;
  final Color wall;
  final Color dimension;
  final Color label;
  final double labelFontSize;
  final double dimensionFontSize;

  @override
  bool operator ==(Object other) =>
      other is FloorplanStyle &&
      other.floor == floor &&
      other.wall == wall &&
      other.dimension == dimension &&
      other.label == label &&
      other.labelFontSize == labelFontSize &&
      other.dimensionFontSize == dimensionFontSize;

  @override
  int get hashCode => Object.hash(
    floor,
    wall,
    dimension,
    label,
    labelFontSize,
    dimensionFontSize,
  );
}

/// Desenha uma [FloorplanScene]. Não recalcula geometria: só traduz
/// primitivas para o canvas.
class FloorplanPainter extends CustomPainter {
  FloorplanPainter({
    required this.scene,
    required this.transform,
    required this.style,
    this.minScaleForDimensions = 12,
  });

  final FloorplanScene scene;
  final ViewportTransform transform;
  final FloorplanStyle style;

  /// Abaixo deste zoom (px/m) as cotas ficam ocultas.
  final double minScaleForDimensions;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in scene.ofType<ScenePolygon>()) {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final ring in p.rings) {
        if (ring.isEmpty) continue;
        path.addPolygon([for (final v in ring) transform.toScreen(v)], true);
      }
      canvas.drawPath(
        path,
        Paint()..color = p.layer == SceneLayer.walls ? style.wall : style.floor,
      );
    }
    if (transform.scale >= minScaleForDimensions) {
      for (final d in scene.ofType<SceneDimension>()) {
        _paintDimension(canvas, d);
      }
    }
    for (final t in scene.ofType<SceneText>()) {
      _paintLabel(canvas, t);
    }
  }

  void _paintDimension(Canvas canvas, SceneDimension d) {
    final n = d.outward;
    final a = transform.toScreen(d.a + n * d.offsetM);
    final b = transform.toScreen(d.b + n * d.offsetM);
    final a0 = transform.toScreen(d.a + n * (d.offsetM * 0.35));
    final b0 = transform.toScreen(d.b + n * (d.offsetM * 0.35));
    final ext = transform.toScreen(d.a + n * (d.offsetM + 0.1)) - a;
    final paint = Paint()
      ..color = style.dimension
      ..strokeWidth = 1;

    // Linhas de chamada e linha de cota.
    canvas
      ..drawLine(a0, a + ext, paint)
      ..drawLine(b0, b + ext, paint)
      ..drawLine(a, b, paint);

    // Marcações a 45°.
    final dir = b - a;
    final len = dir.distance;
    if (len < 1) return;
    final u = dir / len;
    const tick = 5.0;
    final diag = Offset(u.dx - u.dy, u.dy + u.dx) / math.sqrt2 * tick;
    canvas
      ..drawLine(a - diag, a + diag, paint..strokeWidth = 1.5)
      ..drawLine(b - diag, b + diag, paint);

    // Texto centrado, legível (nunca de cabeça para baixo).
    final tp = TextPainter(
      text: TextSpan(
        text: d.label,
        style: TextStyle(
          color: style.dimension,
          fontSize: style.dimensionFontSize,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    if (tp.width > len) return; // não cabe: oculta
    var angle = math.atan2(dir.dy, dir.dx);
    if (angle > math.pi / 2 || angle <= -math.pi / 2) angle += math.pi;
    final mid = (a + b) / 2;
    // Empurra o texto para fora da cota (lado oposto ao cômodo).
    final outward = (a - a0);
    final push = outward.distance == 0
        ? Offset.zero
        : outward / outward.distance * (tp.height / 2 + 2);
    canvas
      ..save()
      ..translate(mid.dx + push.dx, mid.dy + push.dy)
      ..rotate(angle);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  void _paintLabel(Canvas canvas, SceneText t) {
    final center = transform.toScreen(t.position);
    final tp = TextPainter(
      text: TextSpan(
        children: [
          for (var i = 0; i < t.lines.length; i++)
            TextSpan(
              text: i == 0 ? t.lines[i] : '\n${t.lines[i]}',
              style: TextStyle(
                color: style.label,
                fontSize: i == 0 && t.lines.length > 1
                    ? style.labelFontSize
                    : style.labelFontSize * 0.9,
                fontWeight: i == 0 && t.lines.length > 1
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
        ],
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(FloorplanPainter old) =>
      !identical(old.scene, scene) ||
      old.transform != transform ||
      old.style != style;
}

/// Atalho: vértices → offsets de tela.
List<Offset> toScreenAll(ViewportTransform t, Iterable<Vec2> pts) => [
  for (final p in pts) t.toScreen(p),
];
