// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets.dart';
import '../domain/entities.dart';
import 'providers.dart';

class ProjectsListScreen extends ConsumerWidget {
  const ProjectsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final properties = ref.watch(propertiesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.appTitle)),
      body: properties.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => CenteredMessage(
          message: l.commonLoadError,
          icon: Icons.error_outline,
        ),
        data: (items) => items.isEmpty
            ? CenteredMessage(message: l.projectsEmpty, icon: Icons.home_work)
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) => _PropertyTile(items[i]),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l.projectsNew),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const _NewPropertyDialog(),
    );
    if (result == null) return;
    final id = await ref
        .read(propertyRepositoryProvider)
        .createProperty(name: result.$1, address: result.$2);
    if (context.mounted) await context.push('/property/$id');
  }
}

class _PropertyTile extends ConsumerWidget {
  const _PropertyTile(this.property);

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final subtitle = [
      if (property.address != null) property.address!,
      l.projectsCreatedOn(formatDatePtBr(property.createdAt)),
    ].join('\n');
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.home_outlined)),
      title: Text(property.name),
      subtitle: Text(subtitle),
      isThreeLine: property.address != null,
      onTap: () => context.push('/property/${property.id}'),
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
        title: Text(l.projectsDeleteTitle),
        content: Text(l.projectsDeleteBody(property.name)),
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
      await ref.read(propertyRepositoryProvider).deleteProperty(property.id);
    }
  }
}

class _NewPropertyDialog extends StatefulWidget {
  const _NewPropertyDialog();

  @override
  State<_NewPropertyDialog> createState() => _NewPropertyDialogState();
}

class _NewPropertyDialogState extends State<_NewPropertyDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() ?? false) {
      Navigator.pop(context, (_name.text.trim(), _address.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.projectsNew),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l.projectsNameLabel,
                hintText: l.projectsNameHint,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l.projectsNameRequired
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _address,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.projectsAddressLabel),
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l.projectsCreate)),
      ],
    );
  }
}
