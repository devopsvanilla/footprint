import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'viewport_transform.dart';

/// Grade métrica: linha fina a cada [minorM] e forte a cada [majorM].
/// Esconde a grade fina quando ficaria densa demais (< 6 px).
class GridPainter extends CustomPainter {
  GridPainter({
    required this.transform,
    required this.minorColor,
    required this.majorColor,
    this.minorM = 0.1,
    this.majorM = 1,
  });

  final ViewportTransform transform;
  final Color minorColor;
  final Color majorColor;
  final double minorM;
  final double majorM;

  @override
  void paint(Canvas canvas, Size size) {
    final topLeft = transform.toWorld(Offset.zero);
    final bottomRight = transform.toWorld(Offset(size.width, size.height));
    void lines(double step, Paint paint) {
      if (step * transform.scale < 6) return;
      final x0 = (topLeft.x / step).floor() * step;
      for (var x = x0; x <= bottomRight.x; x += step) {
        final sx = transform.origin.dx + x * transform.scale;
        canvas.drawLine(Offset(sx, 0), Offset(sx, size.height), paint);
      }
      final y0 = (bottomRight.y / step).floor() * step;
      for (var y = y0; y <= topLeft.y; y += step) {
        final sy = transform.origin.dy - y * transform.scale;
        canvas.drawLine(Offset(0, sy), Offset(size.width, sy), paint);
      }
    }

    lines(
      minorM,
      Paint()
        ..color = minorColor
        ..strokeWidth = 0.5,
    );
    lines(
      majorM,
      Paint()
        ..color = majorColor
        ..strokeWidth = math.max(1, 0.01 * transform.scale).toDouble(),
    );
  }

  @override
  bool shouldRepaint(GridPainter old) =>
      old.transform != transform ||
      old.minorColor != minorColor ||
      old.majorColor != majorColor;
}
