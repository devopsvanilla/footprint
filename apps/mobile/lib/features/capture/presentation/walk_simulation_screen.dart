import 'dart:async';
import 'dart:math' as math;

// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:footprint_render/footprint_render.dart';
import 'package:footprint_sensors/footprint_sensors.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../projects/domain/entities.dart';
import '../domain/room_capture.dart';
import 'capture_painter.dart';

class WalkSimulationScreen extends StatefulWidget {
  const WalkSimulationScreen({super.key, required this.propertyId});

  final int propertyId;

  @override
  State<WalkSimulationScreen> createState() => _WalkSimulationScreenState();
}

class _WalkSimulationScreenState extends State<WalkSimulationScreen> {
  WalkTemplate _template = WalkTemplate.rectangle;
  double _sigmaCm = 2;
  bool _drift = true;
  int _seed = math.Random().nextInt(100000);

  SimulatedWalkSource? _source;
  StreamSubscription<PoseSample>? _sub;
  List<Vec2> _trace = const [];
  List<Vec2>? _marks;

  bool get _running => _source != null;

  WalkSimulation get _simulation => WalkSimulation(
    corners: _template.corners,
    seed: _seed,
    noiseSigmaM: _sigmaCm / 100,
    driftPerMeter: _drift ? const Vec2(0.004, -0.003) : Vec2.zero,
    speedMps: 2,
    sampleHz: 20,
  );

  Future<void> _start() async {
    await _stop();
    final sim = _simulation;
    final source = SimulatedWalkSource(sim);
    setState(() {
      _source = source;
      _trace = const [];
      _marks = null;
    });
    _sub = source.poses.listen(
      (s) => setState(() => _trace = [..._trace, s.position]),
      onDone: () {
        if (!mounted) return;
        setState(() {
          _source = null;
          _marks = sim.markedCorners();
        });
      },
    );
    unawaited(source.start());
  }

  Future<void> _stop() async {
    await _sub?.cancel();
    _sub = null;
    await _source?.stop();
    _source = null;
  }

  @override
  void dispose() {
    unawaited(_stop());
    super.dispose();
  }

  String _templateLabel(WalkTemplate t) {
    final l = context.l10n;
    return switch (t) {
      WalkTemplate.rectangle => l.walkTemplateRectangle,
      WalkTemplate.lShape => l.walkTemplateL,
      WalkTemplate.uShape => l.walkTemplateU,
      WalkTemplate.chamfered => l.walkTemplateChamfered,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final marks = _marks;
    final bounds = WorldBounds.fromPoints(_template.corners).inflate(1);
    return Scaffold(
      appBar: AppBar(title: Text(l.walkTitle)),
      body: Column(
        children: [
          Expanded(
            child: ClipRect(
              child: PlanViewport(
                key: ValueKey(_template),
                bounds: bounds,
                painterBuilder: (t) => CapturePainter(
                  transform: t,
                  points: marks ?? const [],
                  trace: _trace,
                  colors: colors,
                  showClosingEdge: false,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.walkTemplate),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in WalkTemplate.values)
                      ChoiceChip(
                        label: Text(_templateLabel(t)),
                        selected: _template == t,
                        onSelected: _running
                            ? null
                            : (_) => setState(() {
                                _template = t;
                                _trace = const [];
                                _marks = null;
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(l.walkNoise(formatDecimalPtBr(_sigmaCm, decimals: 1))),
                Slider(
                  value: _sigmaCm,
                  max: 5,
                  divisions: 10,
                  onChanged: _running
                      ? null
                      : (v) => setState(() => _sigmaCm = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.walkDrift),
                  value: _drift,
                  onChanged: _running
                      ? null
                      : (v) => setState(() => _drift = v),
                ),
                Text(
                  l.walkSeed(_seed),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _running
                          ? null
                          : () {
                              setState(
                                () => _seed = math.Random().nextInt(100000),
                              );
                              unawaited(_start());
                            },
                      child: Text(_running ? l.walkRunning : l.walkStart),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: marks == null
                          ? null
                          : () => context.push(
                              '/property/${widget.propertyId}/review',
                              extra: RoomCaptureDraft(
                                points: marks,
                                method: CaptureMethod.simulatedWalk,
                                returnsToStart: true,
                              ),
                            ),
                      child: Text(l.walkReview),
                    ),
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
