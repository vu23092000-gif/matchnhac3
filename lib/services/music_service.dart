import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/models.dart';

// Nhac that tu Audius (https://audius.co) - tim kiem + thinh hanh
class MusicService {
  static Future<List<Song>> _fetch(String path, Map<String, String> q) async {
    final uri = Uri.parse('$kAudiusBase$path')
        .replace(queryParameters: {...q, 'app_name': kAppName});
    final r = await http.get(uri).timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) {
      throw Exception('Audius ${r.statusCode}');
    }
    final j = jsonDecode(utf8.decode(r.bodyBytes));
    final data = j is Map ? j['data'] : null;
    if (data is! List) return <Song>[];
    final out = <Song>[];
    for (final t in data) {
      if (t is Map) {
        final s = Song.fromAudius(t.cast<String, dynamic>());
        if (s != null) out.add(s);
      }
    }
    return out;
  }

  static Future<List<Song>> search(String query) =>
      _fetch('/tracks/search', {'query': query, 'limit': '25'});

  static Future<List<Song>> trending() =>
      _fetch('/tracks/trending', {'time': 'week', 'limit': '25'});
}
