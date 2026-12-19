import 'package:sqflite/sqflite.dart';

import '../../core/constants.dart';
import '../../models/syncable.dart';

/// Generic data-access object for a table of [Syncable] records.
class SyncableDao<T extends Syncable<T>> {
  SyncableDao({
    required this.db,
    required this.table,
    required this.fromDb,
    required this.orderBy,
  });

  final Database db;
  final String table;
  final T Function(Map<String, Object?>) fromDb;
  final String orderBy;

  /// Everything the user should see (soft-deleted rows waiting to sync are hidden).
  Future<List<T>> getVisible() async {
    final rows = await db.query(
      table,
      where: 'sync_state != ?',
      whereArgs: [SyncState.pendingDelete.dbValue],
      orderBy: orderBy,
    );
    return rows.map(fromDb).toList();
  }

  Future<T?> getById(String id) async {
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : fromDb(rows.first);
  }

  /// Rows the sync engine still has to push to the server.
  Future<List<T>> getPending() async {
    final rows = await db.query(
      table,
      where: 'sync_state != ?',
      whereArgs: [SyncState.synced.dbValue],
      orderBy: 'updated_at ASC',
    );
    return rows.map(fromDb).toList();
  }

  Future<int> pendingCount() async {
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE sync_state != ?',
      [SyncState.synced.dbValue],
    );
    return (r.first['c'] as int?) ?? 0;
  }

  Future<void> upsert(T item) =>
      db.insert(table, item.toDb(), conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> deleteById(String id) => db.delete(table, where: 'id = ?', whereArgs: [id]);

  Future<List<String>> syncedIds() async {
    final rows = await db.query(
      table,
      columns: ['id'],
      where: 'sync_state = ?',
      whereArgs: [SyncState.synced.dbValue],
    );
    return rows.map((r) => r['id'] as String).toList();
  }
}
