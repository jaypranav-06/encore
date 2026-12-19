import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Minimal stand-in for the Express API (/experiences and /plans) used by
/// tests and the screenshot harness. Mirrors the real API's status codes:
/// idempotent POST, 404 on unknown id, 409 + server copy on stale PUT.
class FakeServer {
  final Map<String, Map<String, Map<String, dynamic>>> tables = {'experiences': {}, 'plans': {}};
  final List<String> calls = [];
  bool down = false;

  Map<String, Map<String, dynamic>> get rows => tables['experiences']!;

  Future<http.Response> handle(http.Request req) async {
    if (down) throw const SocketException('Connection refused');
    calls.add('${req.method} ${req.url.path}');
    final seg = req.url.pathSegments; // [api, experiences, id?]
    final table = tables[seg.length > 1 ? seg[1] : ''];
    if (table == null) return _json(404, {'error': {'status': 404, 'message': 'Route not found'}});
    final id = seg.length > 2 ? seg[2] : null;
    final body = req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body) as Map<String, dynamic>;
    switch (req.method) {
      case 'GET':
        return _json(200, {'data': table.values.toList(), 'count': table.length});
      case 'POST':
        final existing = table[body['id']];
        if (existing != null) return _json(200, {'data': existing});
        table[body['id'] as String] = body;
        return _json(201, {'data': body});
      case 'PUT':
        final current = table[id];
        if (current == null) return _json(404, {'error': {'status': 404, 'message': 'Record not found'}});
        if (DateTime.parse(current['updatedAt'] as String).isAfter(DateTime.parse(body['updatedAt'] as String))) {
          return _json(409, {'error': {'status': 409, 'message': 'Server has a newer version'}, 'data': current});
        }
        table[id!] = {...current, ...body};
        return _json(200, {'data': table[id]});
      case 'DELETE':
        return table.remove(id) == null
            ? _json(404, {'error': {'status': 404, 'message': 'Record not found'}})
            : http.Response('', 204);
    }
    return _json(405, {});
  }

  http.Response _json(int status, Object body) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
}
