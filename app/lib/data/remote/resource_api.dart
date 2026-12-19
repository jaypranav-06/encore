import '../../core/exceptions.dart';
import '../../models/syncable.dart';
import 'api_client.dart';

/// Server copy returned when the API rejects a stale update (HTTP 409).
class ConflictException<T> implements Exception {
  ConflictException(this.serverCopy);
  final T serverCopy;
}

/// REST endpoints for one resource, e.g. /experiences or /plans.
///   GET    /{path}        -> list
///   POST   /{path}        -> create (idempotent: the client sends the UUID)
///   PUT    /{path}/{id}   -> update (409 when the server copy is newer)
///   DELETE /{path}/{id}   -> delete
class ResourceApi<T extends Syncable<T>> {
  ResourceApi(this._client, this.path, this.fromJson);

  final ApiClient _client;
  final String path;
  final T Function(Map<String, dynamic>) fromJson;

  Future<List<T>> list() async {
    final json = await _client.get(path);
    final data = json?['data'];
    if (data is! List) throw ApiException(200, 'The server sent an invalid list');
    return data.cast<Map<String, dynamic>>().map(fromJson).toList();
  }

  Future<T> create(T item) async {
    final json = await _client.post(path, item.toJson());
    return fromJson(json!['data'] as Map<String, dynamic>);
  }

  Future<T> update(T item) async {
    try {
      final json = await _client.put('$path/${item.id}', item.toJson());
      return fromJson(json!['data'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      final data = e.body?['data'];
      if (e.isConflict && data is Map<String, dynamic>) {
        throw ConflictException<T>(fromJson(data));
      }
      rethrow;
    }
  }

  /// A 404 means it is already gone, which is the outcome we wanted.
  Future<void> delete(String id) async {
    try {
      await _client.delete('$path/$id');
    } on ApiException catch (e) {
      if (!e.isNotFound) rethrow;
    }
  }
}
