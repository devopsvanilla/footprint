import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:footprint/features/capture/domain/room_capture.dart';
import 'package:footprint/features/capture/presentation/tape_capture_screen.dart';
import 'package:footprint/features/projects/data/property_repository_impl.dart';
import 'package:footprint/features/projects/domain/entities.dart';
import 'package:footprint_geometry/footprint_geometry.dart';

const process = ProcessRoomCapture();

void main() {
  group('ProcessRoomCapture', () {
    test('manual rectangle (CW clicks) → CCW 12 m²', () {
      const draft = RoomCaptureDraft(
        points: [Vec2(0, 0), Vec2(0, 3), Vec2(4, 3), Vec2(4, 0)],
        method: CaptureMethod.manual,
        returnsToStart: false,
      );
      final room = switch (process(draft)) {
        Ok(:final value) => value,
        Err(:final error) => fail('$error'),
      };
      expect(room.polygon.areaM2, closeTo(12, 1e-9));
      expect(room.orthogonalized, isTrue);
      expect(signedArea(room.polygon.vertices), greaterThan(0));
    });

    test('tape traverse with 10 cm closure error closes and squares up', () {
      // 4,05 / 3 / 4 / 3,02 com giros de 90°: fim a ~0,05 m do início.
      const left = math.pi / 2;
      final draft = RoomCaptureDraft(
        points: traverse(const [
          Leg(4.05, turnAfterRad: left),
          Leg(3, turnAfterRad: left),
          Leg(4, turnAfterRad: left),
          Leg(3.02),
        ]),
        method: CaptureMethod.tape,
        returnsToStart: true,
      );
      final room = switch (process(draft)) {
        Ok(:final value) => value,
        Err(:final error) => fail('$error'),
      };
      expect(
        room.closureGapM,
        closeTo(math.sqrt(0.05 * 0.05 + 0.02 * 0.02), 1e-9),
      );
      expect(room.polygon.edgeCount, 4);
      expect(room.polygon.areaM2, closeTo(12, 0.2));
    });

    test('gap above 30 cm is reported, then closes when forced', () {
      final draft = RoomCaptureDraft(
        points: traverse(const [
          Leg(4, turnAfterRad: math.pi / 2),
          Leg(3, turnAfterRad: math.pi / 2),
          Leg(3.5, turnAfterRad: math.pi / 2),
          Leg(3),
        ]),
        method: CaptureMethod.tape,
        returnsToStart: true,
      );
      expect(switch (process(draft)) {
        Err(:final error) => error,
        Ok() => null,
      }, isA<NotClosed>());
      expect(
        process(draft, forceClose: true),
        isA<Ok<ProcessedRoom, GeometryFailure>>(),
      );
    });

    test('room below 0,5 m² is rejected', () {
      const draft = RoomCaptureDraft(
        points: [Vec2(0, 0), Vec2(0.5, 0), Vec2(0.5, 0.5), Vec2(0, 0.5)],
        method: CaptureMethod.manual,
        returnsToStart: false,
      );
      expect(switch (process(draft)) {
        Err(:final error) => error,
        Ok() => null,
      }, isA<DegenerateArea>());
    });

    test('orthogonalization off keeps the cleaned polygon', () {
      const draft = RoomCaptureDraft(
        points: [Vec2(0, 0), Vec2(4, 0.1), Vec2(4, 3), Vec2(0, 3)],
        method: CaptureMethod.manual,
        returnsToStart: false,
      );
      final room = switch (process(draft, orthogonalizeWalls: false)) {
        Ok(:final value) => value,
        Err(:final error) => fail('$error'),
      };
      expect(room.orthogonalized, isFalse);
      expect(room.polygon.vertices[1], const Vec2(4, 0.1));
    });
  });

  group('vertex JSON', () {
    test('round trip keeps millimeter precision', () {
      const v = [Vec2(0, 0), Vec2(4.12345, 0), Vec2(4.12345, 3.2)];
      final back = decodeVertices(encodeVertices(v));
      expect(back[1].closeTo(const Vec2(4.1235, 0), 1e-9), isTrue);
      expect(back, hasLength(3));
    });

    test('malformed input becomes an empty list', () {
      expect(decodeVertices('not json'), isEmpty);
      expect(decodeVertices('{"a":1}'), isEmpty);
      expect(decodeVertices('[[1,"x"],[2,3]]'), [const Vec2(2, 3)]);
    });
  });

  test('parseDecimal accepts comma and dot', () {
    expect(parseDecimal('3,45'), 3.45);
    expect(parseDecimal(' 2.5 '), 2.5);
    expect(parseDecimal(''), isNull);
  });
}
