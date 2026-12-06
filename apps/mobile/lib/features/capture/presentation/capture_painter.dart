import 'dart:ui' show PointMode;

// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:footprint_render/footprint_render.dart';

/// Desenha a grade, o trajeto/polígono em construção, os cantos e o
/// comprimento de cada trecho. Usado pelas telas de captura.
class CapturePainter extends CustomPainter {
  CapturePainter({
    required this.transform,
    required this.points,
    required this.colors,
    this.closed = false,
    this.showClosingEdge = true,
    this.trace = const [],
    this.highlightFirst = false,
  });

  final ViewportTransform transform;
  final List<Vec2> points;
  final ColorScheme colors;

  /// Desenha como polígono fechado (preenchido).
  final bool closed;

  /// Mostra a aresta tracejada do último ao primeiro ponto.
  final bool showClosingEdge;

  /// Trajeto contínuo (simulador), desenhado por baixo.
  final List<Vec2> trace;

  /// Destaca o primeiro canto (alvo para fechar).
  final bool highlightFirst;

  @override
  void paint(Canvas canvas, Size size) {
    GridPainter(
      transform: transform,
      minorColor: colors.outlineVariant.withValues(alpha: 0.35),
      majorColor: colors.outlineVariant,
    ).paint(canvas, size);

    if (trace.length > 1) {
      canvas.drawPoints(
        PointMode.polygon,
        [for (final p in trace) transform.toScreen(p)],
        Paint()
          ..color = colors.tertiary.withValues(alpha: 0.7)
          ..strokeWidth = 2,
      );
    }

    if (points.isEmpty) return;
    final screen = [for (final p in points) transform.toScreen(p)];

    if (closed && points.length >= 3) {
      canvas.drawPath(
        Path()..addPolygon(screen, true),
        Paint()..color = colors.primaryContainer.withValues(alpha: 0.5),
      );
    }

    final edge = Paint()
      ..color = colors.primary
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i + 1 < screen.length; i++) {
      canvas.drawLine(screen[i], screen[i + 1], edge);
      _label(canvas, points[i], points[i + 1]);
    }
    if (points.length >= 3 && (closed || showClosingEdge)) {
      final paint = Paint()
        ..color = colors.primary.withValues(alpha: closed ? 1 : 0.5)
        ..strokeWidth = closed ? 3 : 1.5;
      if (closed) {
        canvas.drawLine(screen.last, screen.first, paint);
        _label(canvas, points.last, points.first);
      } else {
        _dashed(canvas, screen.last, screen.first, paint);
      }
    }

    for (var i = 0; i < screen.length; i++) {
      final first = i == 0;
      canvas.drawCircle(
        screen[i],
        first && highlightFirst ? 10 : 5,
        Paint()
          ..color = first && highlightFirst ? colors.tertiary : colors.primary,
      );
    }
  }

  void _label(Canvas canvas, Vec2 a, Vec2 b) {
    final length = a.distanceTo(b);
    if (length < 0.05) return;
    final mid = transform.toScreen((a + b) * 0.5);
    final tp = TextPainter(
      text: TextSpan(
        text: formatMeters(length),
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 12,
          backgroundColor: colors.surface.withValues(alpha: 0.85),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, mid - Offset(tp.width / 2, tp.height / 2));
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    final d = b - a;
    final len = d.distance;
    if (len == 0) return;
    final u = d / len;
    const dash = 8.0, gap = 6.0;
    for (var s = 0.0; s < len; s += dash + gap) {
      final e = (s + dash).clamp(0.0, len);
      canvas.drawLine(a + u * s, a + u * e, paint);
    }
  }

  @override
  bool shouldRepaint(CapturePainter old) =>
      old.transform != transform ||
      !identical(old.points, points) ||
      !identical(old.trace, trace) ||
      old.closed != closed ||
      old.colors != colors ||
      old.highlightFirst != highlightFirst;
}
