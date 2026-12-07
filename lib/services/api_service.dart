import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ApiException implements Exception {
  final String code;
  final String message;
  final int status;
  ApiException(this.code, this.message, this.status);
  @override
  String toString() => message;
}

class ApiService {
  String baseUrl;
  String? token;
  ApiService(this.baseUrl, [this.token]);

  Uri _uri(String path) {
    final b = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$b$path');
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    int timeoutSec = 20,
  }) async {
    if (baseUrl.isEmpty) {
      throw ApiException('no_server', 'Chưa nhập địa chỉ máy chủ', 0);
    }
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    final uri = _uri(path);
    final encoded = jsonEncode(body ?? <String, dynamic>{});
    http.Response r;
    try {
      Future<http.Response> req;
      switch (method) {
        case 'GET':
          req = http.get(uri, headers: headers);
          break;
        case 'POST':
          req = http.post(uri, headers: headers, body: encoded);
          break;
        case 'PUT':
          req = http.put(uri, headers: headers, body: encoded);
          break;
        default:
          req = http.delete(uri, headers: headers);
      }
      r = await req.timeout(Duration(seconds: timeoutSec));
    } catch (_) {
      throw ApiException(
        'network',
        'Không kết nối được máy chủ. Kiểm tra mạng hoặc địa chỉ máy chủ.',
        0,
      );
    }
    dynamic data;
    try {
      data = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      throw ApiException('bad_response', 'Máy chủ trả về dữ liệu lạ (sai địa chỉ?)', r.statusCode);
    }
    if (data is! Map) {
      throw ApiException('bad_response', 'Máy chủ trả về dữ liệu lạ (sai địa chỉ?)', r.statusCode);
    }
    final map = data.cast<String, dynamic>();
    if (r.statusCode >= 400) {
      throw ApiException(
        (map['error'] ?? 'error').toString(),
        (map['message'] ?? 'Lỗi (${r.statusCode})').toString(),
        r.statusCode,
      );
    }
    return map;
  }

  // Dang ky / dang nhap (may chu free co the "ngu", lan dau cho lau hon)
  Future<Map<String, dynamic>> register(String username, String password, String name, Gender g) =>
      _send('POST', '/api/register',
          body: {'username': username, 'password': password, 'name': name, 'gender': g.name},
          timeoutSec: 75);

  Future<Map<String, dynamic>> login(String username, String password) =>
      _send('POST', '/api/login',
          body: {'username': username, 'password': password}, timeoutSec: 75);

  Future<UserModel> me() async {
    final j = await _send('GET', '/api/me', timeoutSec: 45);
    return UserModel.fromJson((j['user'] as Map).cast<String, dynamic>());
  }

  Future<UserModel> updateMe(Map<String, dynamic> fields) async {
    final j = await _send('PUT', '/api/me', body: fields);
    return UserModel.fromJson((j['user'] as Map).cast<String, dynamic>());
  }

  Future<Map<String, dynamic>> state(int rev) =>
      _send('GET', '/api/state?rev=$rev', timeoutSec: 10);

  Future<Map<String, dynamic>> createInvite(Song s) =>
      _send('POST', '/api/invites', body: {'song': s.toJson()});

  Future<Map<String, dynamic>> cancelMine() => _send('DELETE', '/api/invites/mine');

  Future<Map<String, dynamic>> join(String id, {bool force = false}) =>
      _send('POST', '/api/invites/$id/join', body: {'force': force});

  Future<Map<String, dynamic>> leave(String id) => _send('POST', '/api/invites/$id/leave');

  Future<Map<String, dynamic>> changeSong(String id, Song s) =>
      _send('POST', '/api/invites/$id/song', body: {'song': s.toJson()});
}
