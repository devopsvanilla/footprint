// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:footprint_render/footprint_render.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets.dart';
import '../../projects/presentation/providers.dart';

class RoomPlanScreen extends ConsumerWidget {
  const RoomPlanScreen({
    super.key,
    required this.propertyId,
    required this.roomId,
  });

  final int propertyId;
  final int roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final room = ref.watch(roomProvider(roomId));
    return Scaffold(
      appBar: AppBar(title: Text(room.value?.name ?? '')),
      body: room.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => CenteredMessage(
          message: l.commonLoadError,
          icon: Icons.error_outline,
        ),
        data: (r) {
          if (r == null || r.vertices.length < 3) {
            return CenteredMessage(message: l.commonNotFound);
          }
          final scene = buildRoomScene(r.vertices, title: r.name);
          final style = floorplanStyleOf(context);
          final text = Theme.of(context).textTheme;
          return Column(
            children: [
              Expanded(
                child: PlanViewport(
                  bounds: scene.bounds,
                  painterBuilder: (t) => FloorplanPainter(
                    scene: scene,
                    transform: t,
                    style: style,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(l.planHint, style: text.bodySmall),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _Metric(l.reviewArea, formatArea(r.areaM2)),
                    ),
                    Expanded(
                      child: _Metric(
                        l.reviewPerimeter,
                        '${formatMeters(r.perimeterM)} m',
                      ),
                    ),
                    Expanded(
                      child: _Metric(l.reviewTypeLabel, r.type.label(l)),
                    ),
                  ],
                ),
              ),
              const SafeArea(top: false, child: LegalDisclaimer()),
            ],
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelMedium),
        Text(value, style: text.titleMedium),
      ],
    );
  }
}
