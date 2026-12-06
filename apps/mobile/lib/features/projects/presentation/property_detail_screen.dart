// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:footprint_render/footprint_render.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets.dart';
import '../domain/entities.dart';
import 'providers.dart';

class PropertyDetailScreen extends ConsumerWidget {
  const PropertyDetailScreen({super.key, required this.propertyId});

  final int propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final property = ref.watch(propertyProvider(propertyId));
    final rooms = ref.watch(roomsProvider(propertyId));
    return Scaffold(
      appBar: AppBar(title: Text(property.value?.name ?? '')),
      body: rooms.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => CenteredMessage(
          message: l.commonLoadError,
          icon: Icons.error_outline,
        ),
        data: (items) => Column(
          children: [
            _Summary(rooms: items),
            const LegalDisclaimer(),
            Expanded(
              child: items.isEmpty
                  ? CenteredMessage(
                      message: l.propertyNoRooms,
                      icon: Icons.square_foot,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) => _RoomTile(items[i]),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/property/$propertyId/capture'),
        icon: const Icon(Icons.add),
        label: Text(l.propertyNewRoom),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.rooms});

  final List<Room> rooms;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.propertyTotalArea, style: text.labelLarge),
                Text(
                  formatArea(totalInternalAreaM2(rooms)),
                  style: text.headlineMedium,
                ),
              ],
            ),
          ),
          Text(l.propertyRoomCount(rooms.length), style: text.bodyLarge),
        ],
      ),
    );
  }
}

class _RoomTile extends ConsumerWidget {
  const _RoomTile(this.room);

  final Room room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ListTile(
      leading: PolygonThumbnail(
        points: [for (final v in room.vertices) Offset(v.x, v.y)],
      ),
      title: Text(room.name),
      subtitle: Text(
        l.propertyRoomSubtitle(
          room.type.label(l),
          formatArea(room.areaM2),
          formatMeters(room.perimeterM),
        ),
      ),
      onTap: () => context.push('/property/${room.propertyId}/room/${room.id}'),
      trailing: PopupMenuButton<String>(
        onSelected: (_) => _delete(context, ref),
        itemBuilder: (_) => [
          PopupMenuItem(value: 'delete', child: Text(l.commonDelete)),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.propertyDeleteRoomTitle),
        content: Text(l.propertyDeleteRoomBody(room.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.commonDelete),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(propertyRepositoryProvider).deleteRoom(room.id);
    }
  }
}
