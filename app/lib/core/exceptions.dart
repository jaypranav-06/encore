/// Thrown when the server cannot be reached (no internet, server down, timeout).
/// The sync engine treats this as "stay offline and retry later".
class NetworkException implements Exception {
  NetworkException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Thrown when the server answered with a non-2xx status or an unreadable body.
class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.fieldErrors = const {}, this.body});
  final int statusCode;
  final String message;

  /// field -> message, from the API's 422 "details" array.
  final Map<String, String> fieldErrors;
  final Map<String, dynamic>? body;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;
}
