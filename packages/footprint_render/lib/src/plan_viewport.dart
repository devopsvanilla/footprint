import 'package:flutter/widgets.dart';
import 'package:footprint_geometry/footprint_geometry.dart';

import 'scene.dart';
import 'viewport_transform.dart';

/// Área com pan (um dedo), zoom (pinça) e toque convertido para metros.
///
/// Começa encaixando [bounds]; toque duplo volta ao encaixe. Traços e
/// textos ficam com tamanho fixo em pixels porque o zoom é aplicado na
/// transformação, não escalando o widget.
class PlanViewport extends StatefulWidget {
  const PlanViewport({
    super.key,
    required this.bounds,
    required this.painterBuilder,
    this.onTapWorld,
    this.minScale = 5,
    this.maxScale = 2000,
  });

  /// Região a encaixar inicialmente.
  final WorldBounds bounds;

  /// Cria o painter para a transformação atual.
  final CustomPainter Function(ViewportTransform transform) painterBuilder;

  /// Toque simples, já em metros.
  final void Function(Vec2 world)? onTapWorld;

  /// Limites de pixels por metro.
  final double minScale;
  final double maxScale;

  @override
  State<PlanViewport> createState() => _PlanViewportState();
}

class _PlanViewportState extends State<PlanViewport> {
  ViewportTransform? _transform;
  Size? _size;
  double _lastScale = 1;
  Offset _lastFocal = Offset.zero;

  @override
  void didUpdateWidget(PlanViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bounds != widget.bounds && _transform == null) {
      _size = null;
    }
  }

  void _fit(Size size) {
    _transform = ViewportTransform.fit(widget.bounds, size);
    _size = size;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (_transform == null || _size != size) _fit(size);
        final transform = _transform!;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: widget.onTapWorld == null
              ? null
              : (d) => widget.onTapWorld!(transform.toWorld(d.localPosition)),
          onDoubleTap: () => setState(() => _fit(size)),
          onScaleStart: (d) {
            _lastScale = 1;
            _lastFocal = d.localFocalPoint;
          },
          onScaleUpdate: (d) {
            setState(() {
              var t = _transform!.panned(d.localFocalPoint - _lastFocal);
              final factor = d.scale / _lastScale;
              final target = (t.scale * factor).clamp(
                widget.minScale,
                widget.maxScale,
              );
              t = t.zoomed(target / t.scale, d.localFocalPoint);
              _transform = t;
              _lastScale = d.scale;
              _lastFocal = d.localFocalPoint;
            });
          },
          child: CustomPaint(
            size: size,
            painter: widget.painterBuilder(transform),
          ),
        );
      },
    );
  }
}
