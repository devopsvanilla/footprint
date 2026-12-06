import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/capture/domain/room_capture.dart';
import '../features/capture/presentation/capture_mode_screen.dart';
import '../features/capture/presentation/manual_capture_screen.dart';
import '../features/capture/presentation/room_review_screen.dart';
import '../features/capture/presentation/tape_capture_screen.dart';
import '../features/capture/presentation/walk_simulation_screen.dart';
import '../features/floorplan/presentation/room_plan_screen.dart';
import '../features/projects/presentation/projects_list_screen.dart';
import '../features/projects/presentation/property_detail_screen.dart';

/// Rotas:
/// `/` imóveis · `/property/:pid` cômodos · `/property/:pid/capture[/…]`
/// captura · `/property/:pid/review` revisão · `/property/:pid/room/:rid`
/// planta.
final routerProvider = Provider<GoRouter>((ref) {
  int id(GoRouterState s, String key) =>
      int.tryParse(s.pathParameters[key] ?? '') ?? -1;

  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const ProjectsListScreen(),
        routes: [
          GoRoute(
            path: 'property/:pid',
            builder: (context, state) =>
                PropertyDetailScreen(propertyId: id(state, 'pid')),
            routes: [
              GoRoute(
                path: 'capture',
                builder: (context, state) =>
                    CaptureModeScreen(propertyId: id(state, 'pid')),
                routes: [
                  GoRoute(
                    path: 'manual',
                    builder: (context, state) =>
                        ManualCaptureScreen(propertyId: id(state, 'pid')),
                  ),
                  GoRoute(
                    path: 'tape',
                    builder: (context, state) =>
                        TapeCaptureScreen(propertyId: id(state, 'pid')),
                  ),
                  GoRoute(
                    path: 'walk',
                    builder: (context, state) =>
                        WalkSimulationScreen(propertyId: id(state, 'pid')),
                  ),
                ],
              ),
              GoRoute(
                path: 'review',
                builder: (context, state) => RoomReviewScreen(
                  propertyId: id(state, 'pid'),
                  draft: state.extra is RoomCaptureDraft
                      ? state.extra as RoomCaptureDraft
                      : null,
                ),
              ),
              GoRoute(
                path: 'room/:rid',
                builder: (context, state) => RoomPlanScreen(
                  propertyId: id(state, 'pid'),
                  roomId: id(state, 'rid'),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
