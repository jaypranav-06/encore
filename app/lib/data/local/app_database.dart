import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the on-device SQLite database that caches every record and
/// doubles as the offline write queue (via the `sync_state` column).
class AppDatabase {
  AppDatabase._(this.db);
  final Database db;

  static const _version = 1;

  /// [factory] and [path] are injectable so tests can use an in-memory FFI database.
  static Future<AppDatabase> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'encore.db');
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(version: _version, onCreate: _create),
    );
    return AppDatabase._(db);
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE experiences (
        id          TEXT PRIMARY KEY,
        title       TEXT NOT NULL,
        category    TEXT NOT NULL,
        venue       TEXT NOT NULL,
        date        TEXT NOT NULL,
        rating      INTEGER NOT NULL,
        mood        TEXT NOT NULL,
        spend       REAL NOT NULL DEFAULT 0,
        companions  TEXT NOT NULL DEFAULT '',
        notes       TEXT NOT NULL DEFAULT '',
        created_at  TEXT NOT NULL,
        updated_at  TEXT NOT NULL,
        sync_state  TEXT NOT NULL DEFAULT 'synced'
      )''');
    await db.execute('''
      CREATE TABLE plans (
        id             TEXT PRIMARY KEY,
        title          TEXT NOT NULL,
        category       TEXT NOT NULL,
        venue          TEXT NOT NULL,
        event_date     TEXT NOT NULL,
        budget         REAL NOT NULL DEFAULT 0,
        ticket_status  TEXT NOT NULL DEFAULT 'wishlist',
        notes          TEXT NOT NULL DEFAULT '',
        created_at     TEXT NOT NULL,
        updated_at     TEXT NOT NULL,
        sync_state     TEXT NOT NULL DEFAULT 'synced'
      )''');
    await db.execute('CREATE INDEX idx_exp_sync ON experiences(sync_state)');
    await db.execute('CREATE INDEX idx_plan_sync ON plans(sync_state)');
  }

  Future<void> clearAll() async {
    await db.delete('experiences');
    await db.delete('plans');
  }
}
