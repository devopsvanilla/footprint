// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';

class CaptureModeScreen extends StatelessWidget {
  const CaptureModeScreen({super.key, required this.propertyId});

  final int propertyId;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final base = '/property/$propertyId/capture';
    return Scaffold(
      appBar: AppBar(title: Text(l.captureChooseTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ModeCard(
            icon: Icons.straighten,
            title: l.captureTapeTitle,
            body: l.captureTapeBody,
            onTap: () => context.push('$base/tape'),
          ),
          _ModeCard(
            icon: Icons.grid_on,
            title: l.captureManualTitle,
            body: l.captureManualBody,
            onTap: () => context.push('$base/manual'),
          ),
          _ModeCard(
            icon: Icons.directions_walk,
            title: l.captureWalkTitle,
            body: l.captureWalkBody,
            onTap: () => context.push('$base/walk'),
          ),
          _ModeCard(
            icon: Icons.view_in_ar,
            title: l.captureArTitle,
            body: l.captureArBody,
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.body,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        enabled: enabled,
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 32),
        title: Text(title),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(body),
        ),
        trailing: enabled ? const Icon(Icons.chevron_right) : null,
        onTap: onTap,
      ),
    );
  }
}
