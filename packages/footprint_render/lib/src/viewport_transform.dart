import 'dart:ui';

import 'package:footprint_geometry/footprint_geometry.dart';

import 'scene.dart';

/// Transformação mundo (metros, Y para cima) → tela (pixels, Y para baixo).
///
/// `tela = origin + (x, −y) · scale`.
final class ViewportTransform {
  const ViewportTransform({required this.scale, required this.origin});

  /// Encaixa [bounds] em [size] mantendo proporção, com [paddingPx].
  factory ViewportTransform.fit(
    WorldBounds bounds,
    Size size, {
    double paddingPx = 16,
  }) {
    final w = size.width - 2 * paddingPx;
    final h = size.height - 2 * paddingPx;
    final bw = bounds.width <= 0 ? 1.0 : bounds.width;
    final bh = bounds.height <= 0 ? 1.0 : bounds.height;
    final scale = (w / bw < h / bh ? w / bw : h / bh).clamp(1e-3, 1e6);
    final c = bounds.center;
    return ViewportTransform(
      scale: scale,
      origin: Offset(
        size.width / 2 - c.x * scale,
        size.height / 2 + c.y * scale,
      ),
    );
  }

  /// Pixels por metro.
  final double scale;

  /// Posição na tela da origem do mundo.
  final Offset origin;

  Offset toScreen(Vec2 p) =>
      Offset(origin.dx + p.x * scale, origin.dy - p.y * scale);

  Vec2 toWorld(Offset s) =>
      Vec2((s.dx - origin.dx) / scale, (origin.dy - s.dy) / scale);

  /// Aplica zoom de [factor] mantendo [focal] (tela) parado.
  ViewportTransform zoomed(double factor, Offset focal) => ViewportTransform(
    scale: scale * factor,
    origin: focal + (origin - focal) * factor,
  );

  ViewportTransform panned(Offset delta) =>
      ViewportTransform(scale: scale, origin: origin + delta);

  @override
  bool operator ==(Object other) =>
      other is ViewportTransform &&
      other.scale == scale &&
      other.origin == origin;

  @override
  int get hashCode => Object.hash(scale, origin);
}
