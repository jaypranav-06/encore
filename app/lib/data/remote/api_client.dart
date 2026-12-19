import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../services/settings_service.dart';

/// Thin wrapper over package:http that
///  * builds URLs from the configurable base URL,
///  * attaches the JWT bearer token,
///  * enforces a timeout, and
///  * turns every failure into either a [NetworkException] or an [ApiException].
class ApiClient {
  ApiClient(this._settings, {http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final SettingsService _settings;
  final http.Client _http;

  Future<Map<String, dynamic>?> get(String path) => _send('GET', path);
  Future<Map<String, dynamic>?> post(String path, Map<String, dynamic> body) => _send('POST', path, body);
  Future<Map<String, dynamic>?> put(String path, Map<String, dynamic> body) => _send('PUT', path, body);
  Future<Map<String, dynamic>?> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>?> _send(String method, String path, [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('${_settings.baseUrl}$path');
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    final token = _settings.token;
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(AppConstants.requestTimeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw NetworkException('The server took too long to respond');
    } on SocketException {
      throw NetworkException('Cannot reach the server - check your connection');
    } on http.ClientException catch (e) {
      throw NetworkException('Connection failed: ${e.message}');
    }

    Map<String, dynamic>? json;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) throw const FormatException('not an object');
        json = decoded;
      } on FormatException {
        throw ApiException(response.statusCode, 'The server sent an invalid response');
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return json;
    throw _toApiException(response.statusCode, json);
  }

  ApiException _toApiException(int status, Map<String, dynamic>? json) {
    final error = json?['error'];
    var message = 'Request failed ($status)';
    final fieldErrors = <String, String>{};
    if (error is Map<String, dynamic>) {
      message = (error['message'] as String?) ?? message;
      final details = error['details'];
      if (details is List) {
        for (final d in details.whereType<Map<String, dynamic>>()) {
          fieldErrors['${d['field']}'] = '${d['message']}';
        }
      }
    }
    return ApiException(status, message, fieldErrors: fieldErrors, body: json);
  }
}
