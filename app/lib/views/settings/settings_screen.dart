import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../services/connectivity_service.dart';
import '../../services/settings_service.dart';
import '../../services/sync_service.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../widgets/common.dart';
import '../auth/server_url_dialog.dart';

/// Profile + sync centre: edit name, server URL, manual sync,
/// simulate-offline switch, logout.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final controller = TextEditingController(text: auth.user?.name);
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Display name'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            validator: (v) => Validators.requiredText(v, field: 'Name', max: 60),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, controller.text);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || !context.mounted) return;
    final error = await auth.updateName(name);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Name updated')));
    }
  }

  Future<void> _logout(BuildContext context) async {
    final sync = context.read<SyncService>();
    final auth = context.read<AuthViewModel>();
    final pending = sync.pendingCount;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: Text(pending > 0
            ? 'You have $pending change(s) that have not synced yet. Logging out now will lose them. Connect to the internet and sync first to keep them.'
            : 'Your data is safely synced to your account.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(pending > 0 ? 'Log out anyway' : 'Log out')),
        ],
      ),
    );
    if (ok == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final sync = context.watch<SyncService>();
    final connectivity = context.watch<ConnectivityService>();
    final settings = context.read<SettingsService>();
    final user = auth.user;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          ListTile(
            title: Text(user?.name ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            subtitle: Text(user?.email ?? ''),
            trailing: IconButton(tooltip: 'Edit name', icon: const Icon(Icons.edit), onPressed: () => _editName(context)),
          ),
          const Divider(height: 1),
          const SectionHeader('Sync'),
          Column(
              children: [
                ListTile(
                  leading: Icon(
                    connectivity.isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                    color: connectivity.isOnline ? EncoreColors.blue : scheme.outline,
                  ),
                  title: Text(connectivity.isOnline ? 'Online' : 'Offline'),
                  subtitle: Text('${Fmt.sinceSync(sync.lastSyncedAt)} · ${sync.pendingCount} pending'),
                  trailing: sync.status == SyncStatus.syncing
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : IconButton(
                          tooltip: 'Sync now',
                          icon: const Icon(Icons.sync_rounded),
                          onPressed: connectivity.isOnline ? sync.sync : null,
                        ),
                ),
                if (sync.lastError != null)
                  ListTile(
                    leading: Icon(Icons.warning_amber_rounded, color: scheme.error),
                    title: Text(sync.lastError!, style: TextStyle(color: scheme.error, fontSize: 13)),
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.airplanemode_active_rounded),
                  title: const Text('Simulate offline mode'),
                  subtitle: const Text('Stop talking to the server (for testing)'),
                  value: connectivity.simulateOffline,
                  onChanged: connectivity.setSimulateOffline,
                ),
                ListTile(
                  leading: const Icon(Icons.dns_rounded),
                  title: const Text('API server'),
                  subtitle: Text(settings.baseUrl),
                  onTap: () => showServerUrlDialog(context),
                ),
              ],
            ),
          const Divider(height: 1),
          Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Encore'),
                  subtitle: Text('Version 1.0.0 · CI6330 Coursework 2'),
                ),
                ListTile(
                  leading: Icon(Icons.logout_rounded, color: scheme.error),
                  title: Text('Log out', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w700)),
                  onTap: () => _logout(context),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
