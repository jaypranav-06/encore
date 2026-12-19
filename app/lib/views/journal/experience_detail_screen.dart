import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/experience.dart';
import '../../viewmodels/experience_view_model.dart';
import 'experience_form_screen.dart';

class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({super.key, required this.experienceId});
  final String experienceId;

  Future<void> _confirmDelete(BuildContext context) async {
    final vm = context.read<ExperienceViewModel>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Delete this experience?'),
        content: const Text('It will be removed from this phone now and from the server on the next sync.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await vm.remove(experienceId);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = context.select<ExperienceViewModel, Experience?>((vm) => vm.byId(experienceId));
    if (e == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('This experience no longer exists.')));
    }
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExperienceFormScreen(existing: e))),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        children: [
          ListTile(
            title: Text(e.title, style: Theme.of(context).textTheme.headlineSmall),
            subtitle: Text(e.category.label),
          ),
          const Divider(height: 1),
          _InfoRow(label: 'Rating', value: '${e.rating} / 5'),
          _InfoRow(label: 'Mood', value: '${e.mood.emoji} ${e.mood.label}'),
          _InfoRow(label: 'Venue', value: e.venue),
          _InfoRow(label: 'Date', value: '${Fmt.day(e.date)} · ${Fmt.time(e.date)}'),
          _InfoRow(label: 'Spent', value: e.spend > 0 ? Fmt.money(e.spend) : '—'),
          _InfoRow(label: 'With', value: e.companions.isEmpty ? 'Solo' : e.companions),
          if (e.notes.isNotEmpty) _InfoRow(label: 'Notes', value: e.notes),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(e.syncState.isPending ? 'Saved on this phone - will sync when online' : 'Synced to your account'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          ListTile(title: Text(label, style: Theme.of(context).textTheme.bodySmall), subtitle: Text(value, style: Theme.of(context).textTheme.bodyLarge)),
          const Divider(height: 1),
        ],
      );
}
