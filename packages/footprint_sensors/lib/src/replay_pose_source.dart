import 'dart:async';
import 'dart:convert';

import 'package:footprint_geometry/footprint_geometry.dart';

import 'pose.dart';

/// Erro de leitura de uma sessão gravada.
final class ReplayFormatException implements Exception {
  const ReplayFormatException(this.line, this.message);

  /// Linha (1-based) com problema.
  final int line;
  final String message;

  @override
  String toString() => 'ReplayFormatException(linha $line: $message)';
}

/// Lê uma sessão em JSON Lines (`*.footprint.jsonl`): um objeto por linha
/// com `t` (µs), `x`, `y` (m), `h` (rad) e `q` opcional.
///
/// Recebe o texto, não o arquivo: o pacote não faz I/O.
List<PoseSample> parsePoseJsonl(String content) {
  final out = <PoseSample>[];
  final lines = const LineSplitter().convert(content);
  for (var i = 0; i < lines.length; i++) {
    final raw = lines[i].trim();
    if (raw.isEmpty) continue;
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (e) {
      throw ReplayFormatException(i + 1, e.message);
    }
    if (decoded is! Map<String, Object?>) {
      throw ReplayFormatException(i + 1, 'esperava objeto JSON');
    }
    final t = decoded['t'];
    final x = decoded['x'];
    final y = decoded['y'];
    final h = decoded['h'];
    if (t is! int || x is! num || y is! num || h is! num) {
      throw ReplayFormatException(
        i + 1,
        'campos t/x/y/h ausentes ou inválidos',
      );
    }
    final q = decoded['q'];
    out.add(
      PoseSample(
        timestampUs: t,
        position: Vec2(x.toDouble(), y.toDouble()),
        yawRad: h.toDouble(),
        state: TrackingState.values.firstWhere(
          (v) => v.name == q,
          orElse: () => TrackingState.tracking,
        ),
      ),
    );
  }
  return out;
}

/// Serializa amostras no formato lido por [parsePoseJsonl].
String encodePoseJsonl(Iterable<PoseSample> samples) =>
    samples.map((s) => jsonEncode(s.toJson())).join('\n');

/// [PoseSource] que reproduz amostras gravadas, sem pausas.
final class ReplayPoseSource implements PoseSource {
  ReplayPoseSource(this.samples);

  factory ReplayPoseSource.fromJsonl(String content) =>
      ReplayPoseSource(parsePoseJsonl(content));

  final List<PoseSample> samples;
  final StreamController<PoseSample> _controller =
      StreamController<PoseSample>.broadcast();

  @override
  Stream<PoseSample> get poses => _controller.stream;

  @override
  Future<void> start() async {
    for (final s in samples) {
      if (_controller.isClosed) return;
      _controller.add(s);
    }
    await stop();
  }

  @override
  Future<void> stop() async {
    if (!_controller.isClosed) await _controller.close();
  }
}
