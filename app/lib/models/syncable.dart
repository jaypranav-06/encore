import '../core/constants.dart';

/// Contract every offline-capable record implements, so the generic
/// DAO, remote API and repository can work with experiences and plans alike.
abstract class Syncable<T> {
  String get id;
  DateTime get updatedAt;
  SyncState get syncState;

  /// Row for the local SQLite table (snake_case, includes sync_state).
  Map<String, Object?> toDb();

  /// Body for the REST API (camelCase, no local-only fields).
  Map<String, dynamic> toJson();

  T withSyncState(SyncState state);
}
