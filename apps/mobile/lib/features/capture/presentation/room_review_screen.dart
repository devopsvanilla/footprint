// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:footprint_geometry/footprint_geometry.dart';
import 'package:footprint_render/footprint_render.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets.dart';
import '../../projects/domain/entities.dart';
import '../../projects/presentation/providers.dart';
import '../domain/room_capture.dart';

class RoomReviewScreen extends ConsumerStatefulWidget {
  const RoomReviewScreen({
    super.key,
    required this.propertyId,
    required this.draft,
  });

  final int propertyId;
  final RoomCaptureDraft? draft;

  @override
  ConsumerState<RoomReviewScreen> createState() => _RoomReviewScreenState();
}

class _RoomReviewScreenState extends ConsumerState<RoomReviewScreen> {
  static const _process = ProcessRoomCapture();

  final _name = TextEditingController();
  RoomType _type = RoomType.livingRoom;
  bool _ortho = true;
  bool _forceClose = false;
  bool _nameEdited = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_nameEdited) _name.text = _type.label(context.l10n);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(Polygon polygon) async {
    final name = _name.text.trim().isEmpty
        ? _type.label(context.l10n)
        : _name.text.trim();
    setState(() => _saving = true);
    await ref
        .read(propertyRepositoryProvider)
        .addRoom(
          NewRoom(
            propertyId: widget.propertyId,
            name: name,
            type: _type,
            polygon: polygon,
            method: widget.draft!.method,
          ),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.reviewSaved)));
    context.go('/property/${widget.propertyId}');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final draft = widget.draft;
    if (draft == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.reviewTitle)),
        body: CenteredMessage(message: l.reviewMissingDraft),
      );
    }
    final result = _process(
      draft,
      orthogonalizeWalls: _ortho,
      forceClose: _forceClose,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.reviewTitle)),
      body: switch (result) {
        Err(error: NotClosed(:final gapM)) => _notClosed(context, gapM),
        Err(:final error) => CenteredMessage(
          icon: Icons.error_outline,
          message: geometryFailureMessage(l, error),
          action: FilledButton(
            onPressed: () => context.pop(),
            child: Text(l.reviewAdjust),
          ),
        ),
        Ok(:final value) => _review(context, value),
      },
    );
  }

  Widget _notClosed(BuildContext context, double gapM) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.warning_amber,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 12),
          Text(
            l.reviewNotClosedTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            l.reviewNotClosedBody(formatMeters(gapM)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => context.pop(),
            child: Text(l.reviewAdjust),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => setState(() => _forceClose = true),
            child: Text(l.reviewForceClose),
          ),
        ],
      ),
    );
  }

  Widget _review(BuildContext context, ProcessedRoom room) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final scene = buildRoomScene(room.polygon.vertices, title: _name.text);
    final style = floorplanStyleOf(context);
    return Column(
      children: [
        Expanded(
          flex: 5,
          child: ClipRect(
            child: PlanViewport(
              key: ValueKey(room.polygon),
              bounds: scene.bounds,
              painterBuilder: (t) =>
                  FloorplanPainter(scene: scene, transform: t, style: style),
            ),
          ),
        ),
        const LegalDisclaimer(),
        Expanded(
          flex: 6,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.reviewArea, style: text.labelMedium),
                        Text(
                          formatArea(room.polygon.areaM2),
                          style: text.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.reviewPerimeter, style: text.labelMedium),
                        Text(
                          '${formatMeters(room.polygon.perimeterM)} m',
                          style: text.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (room.closureGapM != null && room.closureGapM! > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l.reviewClosureGap(formatMeters(room.closureGapM!)),
                    style: text.bodySmall,
                  ),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.reviewOrthogonalize),
                subtitle: Text(
                  room.orthoRejected != null
                      ? l.reviewOrthoRejected
                      : l.reviewOrthogonalizeHint,
                ),
                value: _ortho,
                onChanged: (v) => setState(() => _ortho = v),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<RoomType>(
                initialValue: _type,
                decoration: InputDecoration(labelText: l.reviewTypeLabel),
                items: [
                  for (final t in RoomType.values)
                    DropdownMenuItem(value: t, child: Text(t.label(l))),
                ],
                onChanged: (t) {
                  if (t == null) return;
                  setState(() {
                    _type = t;
                    if (!_nameEdited) _name.text = t.label(l);
                  });
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l.reviewNameLabel),
                onChanged: (_) => setState(() => _nameEdited = true),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving ? null : () => _save(room.polygon),
                icon: const Icon(Icons.save_outlined),
                label: Text(l.commonSave),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
