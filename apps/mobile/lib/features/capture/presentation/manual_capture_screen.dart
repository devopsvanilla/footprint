// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:footprint_render/footprint_render.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../projects/domain/entities.dart';
import '../domain/room_capture.dart';
import 'capture_painter.dart';

class ManualCaptureScreen extends StatefulWidget {
  const ManualCaptureScreen({super.key, required this.propertyId});

  final int propertyId;

  @override
  State<ManualCaptureScreen> createState() => _ManualCaptureScreenState();
}

class _ManualCaptureScreenState extends State<ManualCaptureScreen> {
  static const _snaps = [0.01, 0.05, 0.10];
  static const _initialBounds = WorldBounds(-1, -1, 7, 7);

  List<Vec2> _points = const [];
  double _snap = 0.05;
  ViewportTransform? _lastTransform;

  Vec2 _snapped(Vec2 p) => Vec2(
    (p.x / _snap).roundToDouble() * _snap,
    (p.y / _snap).roundToDouble() * _snap,
  );

  void _tap(Vec2 world) {
    // Toque perto do primeiro canto (≤ 24 px) fecha.
    final t = _lastTransform;
    if (_points.length >= 3 && t != null) {
      final d = (t.toScreen(_points.first) - t.toScreen(world)).distance;
      if (d <= 24) {
        _finish();
        return;
      }
    }
    final p = _snapped(world);
    if (_points.isNotEmpty && _points.last.closeTo(p, 1e-9)) return;
    setState(() => _points = [..._points, p]);
  }

  void _finish() {
    if (_points.length < 3) return;
    context.push(
      '/property/${widget.propertyId}/review',
      extra: RoomCaptureDraft(
        points: _points,
        method: CaptureMethod.manual,
        returnsToStart: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.manualTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(l.manualHint),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(l.manualSnap),
                const SizedBox(width: 12),
                Expanded(
                  child: SegmentedButton<double>(
                    segments: [
                      for (final s in _snaps)
                        ButtonSegment(
                          value: s,
                          label: Text('${(s * 100).round()} cm'),
                        ),
                    ],
                    selected: {_snap},
                    onSelectionChanged: (v) => setState(() => _snap = v.first),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ClipRect(
              child: PlanViewport(
                bounds: _initialBounds,
                onTapWorld: _tap,
                painterBuilder: (t) {
                  _lastTransform = t;
                  return CapturePainter(
                    transform: t,
                    points: _points,
                    colors: colors,
                    highlightFirst: _points.length >= 3,
                  );
                },
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Text(l.manualPointCount(_points.length)),
                  const Spacer(),
                  IconButton(
                    tooltip: l.manualUndo,
                    onPressed: _points.isEmpty
                        ? null
                        : () => setState(
                            () => _points = _points.sublist(
                              0,
                              _points.length - 1,
                            ),
                          ),
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: l.manualClear,
                    onPressed: _points.isEmpty
                        ? null
                        : () => setState(() => _points = const []),
                    icon: const Icon(Icons.delete_outline),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _points.length >= 3 ? _finish : null,
                    child: Text(l.manualFinish),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
