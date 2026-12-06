import 'dart:math' as math;

// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:footprint_render/footprint_render.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../projects/domain/entities.dart';
import '../domain/room_capture.dart';
import 'capture_painter.dart';

/// Lê número com vírgula ou ponto decimal.
double? parseDecimal(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

class _LegRow {
  _LegRow()
    : length = TextEditingController(),
      angle = TextEditingController(text: '90');

  final TextEditingController length;
  final TextEditingController angle;
  bool left = true;

  void dispose() {
    length.dispose();
    angle.dispose();
  }
}

class TapeCaptureScreen extends StatefulWidget {
  const TapeCaptureScreen({super.key, required this.propertyId});

  final int propertyId;

  @override
  State<TapeCaptureScreen> createState() => _TapeCaptureScreenState();
}

class _TapeCaptureScreenState extends State<TapeCaptureScreen> {
  final List<_LegRow> _rows = List.generate(4, (_) => _LegRow());

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  /// Trechos válidos até o primeiro comprimento vazio/inválido.
  List<Leg> _legs() {
    final legs = <Leg>[];
    for (final r in _rows) {
      final len = parseDecimal(r.length.text);
      if (len == null || !len.isFinite || len <= 0) break;
      final deg = parseDecimal(r.angle.text) ?? 90;
      final turn = deg * math.pi / 180 * (r.left ? 1 : -1);
      legs.add(Leg(len, turnAfterRad: turn));
    }
    return legs;
  }

  bool get _allValid => _rows.every((r) {
    final v = parseDecimal(r.length.text);
    return v != null && v.isFinite && v > 0;
  });

  void _finish() {
    final l = context.l10n;
    if (!_allValid || _rows.length < 3) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.tapeInvalid)));
      return;
    }
    context.push(
      '/property/${widget.propertyId}/review',
      extra: RoomCaptureDraft(
        points: traverse(_legs()),
        method: CaptureMethod.tape,
        returnsToStart: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final legs = _legs();
    final path = legs.isEmpty ? const <Vec2>[] : traverse(legs);
    final bounds = path.length < 2
        ? const WorldBounds(-1, -1, 5, 5)
        : WorldBounds.fromPoints(path).inflate(1);
    final gap = path.length >= 2 && legs.length == _rows.length
        ? path.last.distanceTo(path.first)
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(l.tapeTitle)),
      body: Column(
        children: [
          SizedBox(
            height: 220,
            child: ClipRect(
              child: PlanViewport(
                key: ValueKey(
                  '${bounds.minX.round()},${bounds.minY.round()},'
                  '${bounds.maxX.round()},${bounds.maxY.round()}',
                ),
                bounds: bounds,
                painterBuilder: (t) => CapturePainter(
                  transform: t,
                  points: path,
                  colors: colors,
                  showClosingEdge: false,
                ),
              ),
            ),
          ),
          if (gap != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l.tapeGap(formatMeters(gap)),
                style: TextStyle(
                  color: gap <= const Tolerances().closureSnapM
                      ? colors.primary
                      : colors.error,
                ),
              ),
            ),
          const Divider(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(l.tapeHint, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                for (var i = 0; i < _rows.length; i++) _rowWidget(context, i),
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () => setState(() => _rows.add(_LegRow())),
                      icon: const Icon(Icons.add),
                      label: Text(l.tapeAddWall),
                    ),
                    if (_rows.length > 3)
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _rows.removeLast().dispose()),
                        icon: const Icon(Icons.remove),
                        label: Text(l.tapeRemoveWall),
                      ),
                  ],
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _finish,
                  child: Text(l.tapeFinish),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rowWidget(BuildContext context, int i) {
    final l = context.l10n;
    final r = _rows[i];
    final isLast = i == _rows.length - 1;
    final formatter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: r.length,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [formatter],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l.tapeWallLabel(i + 1),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (!isLast) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.turn_left),
                        label: Text(l.tapeTurnLeft),
                      ),
                      ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.turn_right),
                        label: Text(l.tapeTurnRight),
                      ),
                    ],
                    selected: {r.left},
                    onSelectionChanged: (v) => setState(() => r.left = v.first),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 88,
                  child: TextField(
                    controller: r.angle,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [formatter],
                    decoration: InputDecoration(
                      labelText: l.tapeAngleLabel,
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
