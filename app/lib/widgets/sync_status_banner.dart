import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../services/sync_service.dart';

/// Slim banner that tells the user whether they are offline, syncing, have
/// changes waiting, or hit a sync error. Hidden when everything is in sync.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncService>();
    final pending = sync.pendingCount;

    late final IconData icon;
    late final String text;
    late final Color color;
    var visible = true;

    switch (sync.status) {
      case SyncStatus.offline:
        icon = Icons.cloud_off_rounded;
        color = Colors.blueGrey;
        text = pending > 0
            ? 'Offline - $pending change${pending == 1 ? '' : 's'} saved on this phone'
            : 'Offline - showing saved data';
      case SyncStatus.syncing:
        icon = Icons.sync_rounded;
        color = EncoreColors.violet;
        text = 'Syncing…';
      case SyncStatus.error:
        icon = Icons.error_outline_rounded;
        color = EncoreColors.warning;
        text = sync.lastError ?? 'Sync failed';
      case SyncStatus.idle:
        icon = Icons.cloud_upload_rounded;
        color = EncoreColors.violet;
        text = '$pending change${pending == 1 ? '' : 's'} waiting to sync';
        visible = pending > 0;
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Material(
              color: color.withValues(alpha: 0.12),
              child: InkWell(
                onTap: sync.status == SyncStatus.offline ? null : sync.sync,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          text,
                          style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (sync.status == SyncStatus.error)
                        Text('Retry', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                      if (sync.status == SyncStatus.offline)
                        Text(Fmt.sinceSync(sync.lastSyncedAt),
                            style: TextStyle(color: color, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
