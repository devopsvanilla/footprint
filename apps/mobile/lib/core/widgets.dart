// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'l10n/l10n.dart';

/// Faixa com o aviso legal obrigatório em telas com área.
class LegalDisclaimer extends StatelessWidget {
  const LegalDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.legalDisclaimer,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mensagem centralizada (vazio, erro).
class CenteredMessage extends StatelessWidget {
  const CenteredMessage({
    super.key,
    required this.message,
    this.icon,
    this.action,
  });

  final String message;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Icon(
                icon,
                size: 48,
                color: Theme.of(context).colorScheme.outline,
              ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Miniatura simples de um polígono (sem cotas).
class PolygonThumbnail extends StatelessWidget {
  const PolygonThumbnail({super.key, required this.points, this.size = 48});

  final List<Offset> points;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ThumbPainter(points, scheme.primary, scheme.primaryContainer),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.points, this.stroke, this.fill);

  final List<Offset> points;
  final Color stroke;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 3) return;
    var minX = points.first.dx, maxX = minX;
    var minY = points.first.dy, maxY = minY;
    for (final p in points) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    final w = maxX - minX, h = maxY - minY;
    if (w <= 0 || h <= 0) return;
    const pad = 4.0;
    final s = ((size.width - 2 * pad) / w).clamp(
      0.0,
      (size.height - 2 * pad) / h,
    );
    final ox = (size.width - w * s) / 2, oy = (size.height - h * s) / 2;
    final path = Path()
      ..addPolygon([
        for (final p in points)
          Offset(
            ox + (p.dx - minX) * s,
            size.height - (oy + (p.dy - minY) * s),
          ),
      ], true);
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_ThumbPainter old) =>
      old.points != points || old.stroke != stroke || old.fill != fill;
}
