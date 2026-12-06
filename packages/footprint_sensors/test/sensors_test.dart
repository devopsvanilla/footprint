import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:footprint_sensors/footprint_sensors.dart';
import 'package:test/test.dart';

const room = [Vec2(0, 0), Vec2(4, 0), Vec2(4, 3), Vec2(0, 3)];

void main() {
  group('WalkSimulation', () {
    test('same seed, same walk (deterministic)', () {
      const sim = WalkSimulation(corners: room, seed: 42);
      expect(sim.markedCorners(), sim.markedCorners());
      expect(
        sim.samples().map((s) => s.position).toList(),
        sim.samples().map((s) => s.position).toList(),
      );
    });

    test('without noise, drift accumulates with distance walked', () {
      const sim = WalkSimulation(
        corners: room,
        noiseSigmaM: 0,
        driftPerMeter: Vec2(0.01, 0),
      );
      final marks = sim.markedCorners();
      // 4 cantos + chegada. Na chegada andou 14 m → drift 0,14 m em x.
      expect(marks, hasLength(5));
      expect(marks.first, const Vec2(0, 0));
      expect(marks.last.closeTo(const Vec2(0.14, 0), 1e-12), isTrue);
    });

    test('marked corners go through the full pipeline', () {
      const sim = WalkSimulation(corners: room, seed: 3);
      final closed = closeTraverse(sim.markedCorners());
      final polygon = switch (closed) {
        Ok(:final value) => Polygon.fromVertices(value),
        Err(:final error) => fail('$error'),
      };
      final result = switch (polygon) {
        Ok(:final value) => orthogonalize(value),
        Err(:final error) => fail('$error'),
      };
      switch (result) {
        case Ok(:final value):
          expect(value.edgeCount, 4);
          expect(value.areaM2, closeTo(12, 12 * 0.03));
        case Err(:final error):
          fail('$error');
      }
    });

    test('samples are time ordered at the configured rate', () {
      const sim = WalkSimulation(corners: room, sampleHz: 10, speedMps: 1);
      final s = sim.samples();
      expect(s.length, 140); // 14 m a 1 m/s, 10 Hz
      expect(s[1].timestampUs - s[0].timestampUs, 100000);
    });
  });

  group('replay', () {
    test('round trip through JSON Lines', () {
      const sim = WalkSimulation(corners: room, seed: 9);
      final original = sim.samples().take(5).toList();
      final parsed = parsePoseJsonl(encodePoseJsonl(original));
      expect(parsed.map((s) => s.position), original.map((s) => s.position));
      expect(
        parsed.map((s) => s.timestampUs),
        original.map((s) => s.timestampUs),
      );
    });

    test('invalid line reports its number', () {
      const content = '{"t":1,"x":0,"y":0,"h":0}\n{"t":"x"}';
      expect(
        () => parsePoseJsonl(content),
        throwsA(isA<ReplayFormatException>().having((e) => e.line, 'line', 2)),
      );
    });

    test('ReplayPoseSource emits all samples then closes', () async {
      const sim = WalkSimulation(corners: room);
      final source = ReplayPoseSource(sim.samples());
      final received = source.poses.toList();
      await source.start();
      expect((await received).length, sim.samples().length);
    });

    test('SimulatedWalkSource (no real time) emits the whole walk', () async {
      const sim = WalkSimulation(corners: room);
      final source = SimulatedWalkSource(sim, realTime: false);
      final received = source.poses.toList();
      await source.start();
      expect((await received).length, sim.samples().length);
    });
  });
}
