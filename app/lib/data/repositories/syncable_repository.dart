import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../models/syncable.dart';
import '../local/syncable_dao.dart';
import '../remote/resource_api.dart';

class SyncReport {
  int pushed = 0;
  int pulled = 0;
  int conflicts = 0;
  final List<String> errors = [];
}

/// Offline-first repository.
///
/// The UI only ever reads from and writes to the local SQLite table, so every
/// screen works without a connection. Writes are tagged with a [SyncState];
/// [sync] later pushes those pending rows to the API and then pulls the
/// server's list to pick up changes made elsewhere.
///
///   create  -> pending_create
///   update  -> pending_update   (stays pending_create if never uploaded)
///   delete  -> pending_delete   (removed outright if never uploaded)
class SyncableRepository<T extends Syncable<T>> {
  SyncableRepository({required this.dao, required this.api});

  final SyncableDao<T> dao;
  final ResourceApi<T> api;

  // ---------------- local CRUD (always works offline) ----------------
  Future<List<T>> getAll() => dao.getVisible();
  Future<T?> getById(String id) => dao.getById(id);
  Future<int> pendingCount() => dao.pendingCount();

  Future<void> create(T item) => dao.upsert(item.withSyncState(SyncState.pendingCreate));

  Future<void> update(T item) async {
    final existing = await dao.getById(item.id);
    final state = existing?.syncState == SyncState.pendingCreate
        ? SyncState.pendingCreate
        : SyncState.pendingUpdate;
    await dao.upsert(item.withSyncState(state));
  }

  Future<void> delete(String id) async {
    final existing = await dao.getById(id);
    if (existing == null) return;
    if (existing.syncState == SyncState.pendingCreate) {
      await dao.deleteById(id); // server never saw it
    } else {
      await dao.upsert(existing.withSyncState(SyncState.pendingDelete));
    }
  }

  // ---------------- synchronisation ----------------
  /// Push local changes, then pull the server state.
  /// Throws [NetworkException] if the server is unreachable (nothing is lost:
  /// rows stay pending and are retried on the next sync).
  Future<SyncReport> sync() async {
    final report = SyncReport();
    await _push(report);
    await _pull(report);
    return report;
  }

  Future<void> _push(SyncReport report) async {
    for (final item in await dao.getPending()) {
      try {
        switch (item.syncState) {
          case SyncState.pendingCreate:
            final saved = await api.create(item);
            await dao.upsert(saved.withSyncState(SyncState.synced));
          case SyncState.pendingUpdate:
            try {
              final saved = await api.update(item);
              await dao.upsert(saved.withSyncState(SyncState.synced));
            } on ConflictException<T> catch (c) {
              // Server has a newer edit: last write wins, keep the server copy.
              await dao.upsert(c.serverCopy.withSyncState(SyncState.synced));
              report.conflicts++;
            } on ApiException catch (e) {
              if (!e.isNotFound) rethrow;
              // Deleted on the server meanwhile: re-create it with our edit.
              final saved = await api.create(item);
              await dao.upsert(saved.withSyncState(SyncState.synced));
            }
          case SyncState.pendingDelete:
            await api.delete(item.id);
            await dao.deleteById(item.id);
          case SyncState.synced:
            break;
        }
        report.pushed++;
      } on NetworkException {
        rethrow; // abort; try again when back online
      } on ApiException catch (e) {
        if (e.isUnauthorized) rethrow;
        report.errors.add('${item.id}: ${e.message}'); // keep row pending, carry on
      }
    }
  }

  Future<void> _pull(SyncReport report) async {
    final remote = await api.list();
    final remoteIds = <String>{};
    for (final r in remote) {
      remoteIds.add(r.id);
      final local = await dao.getById(r.id);
      // Never overwrite a row the user changed locally and that is not yet pushed.
      if (local == null || local.syncState == SyncState.synced) {
        await dao.upsert(r.withSyncState(SyncState.synced));
        report.pulled++;
      }
    }
    // Synced rows that no longer exist on the server were deleted elsewhere.
    for (final id in await dao.syncedIds()) {
      if (!remoteIds.contains(id)) await dao.deleteById(id);
    }
  }
}
