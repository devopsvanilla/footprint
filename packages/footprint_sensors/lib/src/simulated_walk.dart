import 'dart:async';
import 'dart:math' as math;

import 'package:footprint_geometry/footprint_geometry.dart';

import 'pose.dart';

/// Parâmetros de uma caminhada simulada em volta de um cômodo.
final class WalkSimulation {
  const WalkSimulation({
    required this.corners,
    this.seed = 1,
    this.noiseSigmaM = 0.02,
    this.driftPerMeter = const Vec2(0.004, -0.003),
    this.speedMps = 0.8,
    this.sampleHz = 10,
    this.startTimestampUs = 0,
  });

  /// Cantos reais do cômodo, na ordem da caminhada.
  final List<Vec2> corners;

  /// Semente do gerador: mesma semente, mesma caminhada.
  final int seed;

  /// Ruído gaussiano por amostra/marcação (σ, metros).
  final double noiseSigmaM;

  /// Drift acumulado por metro andado (erro sistemático típico de VIO).
  final Vec2 driftPerMeter;

  final double speedMps;
  final double sampleHz;
  final int startTimestampUs;

  /// Cantos como o usuário os marcaria: com drift acumulado e ruído, mais a
  /// marcação de chegada ao ponto inicial (último elemento). Pronto para
  /// `closeTraverse`.
  List<Vec2> markedCorners() {
    final g = _Gaussian(seed);
    final out = <Vec2>[];
    var walked = 0.0;
    for (var i = 0; i <= corners.length; i++) {
      final p = corners[i % corners.length];
      if (i > 0) walked += p.distanceTo(corners[i - 1]);
      out.add(p + driftPerMeter * walked + g.vec(noiseSigmaM));
    }
    return out;
  }

  /// Amostras de pose ao longo de toda a volta, em ordem.
  List<PoseSample> samples() {
    final g = _Gaussian(seed + 7919);
    final dt = 1 / sampleHz;
    final step = speedMps * dt;
    final out = <PoseSample>[];
    var walked = 0.0;
    var t = startTimestampUs;
    for (var i = 0; i < corners.length; i++) {
      final a = corners[i];
      final b = corners[(i + 1) % corners.length];
      final d = b - a;
      final len = d.length;
      final heading = math.atan2(d.y, d.x);
      final count = math.max(1, (len / step).ceil());
      for (var k = 0; k < count; k++) {
        final f = k / count;
        final p = a + d * f;
        out.add(
          PoseSample(
            timestampUs: t,
            position:
                p + driftPerMeter * (walked + len * f) + g.vec(noiseSigmaM),
            yawRad: heading,
          ),
        );
        t += (dt * 1e6).round();
      }
      walked += len;
    }
    return out;
  }
}

/// [PoseSource] que reproduz uma [WalkSimulation]. Com [realTime], respeita
/// o intervalo entre amostras; senão emite tudo o mais rápido possível.
final class SimulatedWalkSource implements PoseSource {
  SimulatedWalkSource(this.simulation, {this.realTime = true});

  final WalkSimulation simulation;
  final bool realTime;

  final StreamController<PoseSample> _controller =
      StreamController<PoseSample>.broadcast();
  bool _running = false;

  @override
  Stream<PoseSample> get poses => _controller.stream;

  @override
  Future<void> start() async {
    if (_running) return;
    _running = true;
    final period = Duration(microseconds: (1e6 / simulation.sampleHz).round());
    for (final sample in simulation.samples()) {
      if (!_running) break;
      _controller.add(sample);
      if (realTime) await Future<void>.delayed(period);
    }
    await stop();
  }

  @override
  Future<void> stop() async {
    if (!_running && _controller.isClosed) return;
    _running = false;
    if (!_controller.isClosed) await _controller.close();
  }
}

final class _Gaussian {
  _Gaussian(int seed) : _random = math.Random(seed);

  final math.Random _random;

  double next(double sigma) {
    if (sigma == 0) return 0;
    final u1 = 1 - _random.nextDouble();
    final u2 = _random.nextDouble();
    return sigma * math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }

  Vec2 vec(double sigma) => Vec2(next(sigma), next(sigma));
}
