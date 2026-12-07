import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/music_service.dart';
import '../widgets/song_art.dart';

// Mo bang chon bai (tim nhac that tren Audius). Tra ve bai da chon hoac null.
Future<Song?> pickSong(BuildContext context) async {
  final p = context.read<AppProvider>();
  final s = await showModalBottomSheet<Song>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const FractionallySizedBox(heightFactor: .92, child: SongPickerSheet()),
  );
  await p.stopPreview();
  return s;
}

class SongPickerSheet extends StatefulWidget {
  const SongPickerSheet({super.key});
  @override
  State<SongPickerSheet> createState() => _SongPickerSheetState();
}

class _SongPickerSheetState extends State<SongPickerSheet> {
  final _ctl = TextEditingController();
  Timer? _debounce;
  int _seq = 0;
  List<Song> _songs = [];
  bool _loading = true;
  String? _error;
  String _heading = 'Thịnh hành tuần này';
  String? _note;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _load(String q) async {
    final my = ++_seq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = q.trim();
      final r = query.isEmpty ? await MusicService.trending() : await MusicService.search(query);
      if (!mounted || my != _seq) return;
      setState(() {
        _songs = r;
        _loading = false;
        _heading = query.isEmpty ? 'Thịnh hành tuần này' : 'Kết quả cho "$query"';
      });
    } catch (_) {
      if (!mounted || my != _seq) return;
      setState(() {
        _loading = false;
        _error = 'Không tải được danh sách nhạc. Kiểm tra mạng rồi thử lại.';
      });
    }
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () => _load(v));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final inSession = p.activeSession != null;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: TextField(
          controller: _ctl,
          onChanged: _onChanged,
          onSubmitted: _load,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Tìm bài hát / nghệ sĩ trên Audius...',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
            filled: true,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(_heading, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ),
      ),
      if (_note != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(_note!, style: const TextStyle(color: Colors.pinkAccent, fontSize: 12)),
        ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error!, textAlign: TextAlign.center),
                      TextButton(onPressed: () => _load(_ctl.text), child: const Text('Thử lại')),
                    ]),
                  )
                : _songs.isEmpty
                    ? const Center(child: Text('Không tìm thấy bài nào.'))
                    : ListView.builder(
                        itemCount: _songs.length,
                        itemBuilder: (_, i) {
                          final s = _songs[i];
                          final isCur = p.audio.current?.id == s.id;
                          return ListTile(
                            leading: SongArt(song: s),
                            title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(s.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: inSession
                                ? null
                                : IconButton(
                                    icon: Icon(isCur && p.audio.isPlaying
                                        ? Icons.pause_circle
                                        : Icons.play_circle),
                                    onPressed: () {
                                      if (isCur) {
                                        p.audio.toggle();
                                      } else {
                                        setState(() => _note = p.previewSong(s));
                                      }
                                    },
                                  ),
                            onTap: () => Navigator.pop(context, s),
                          );
                        },
                      ),
      ),
      const Padding(
        padding: EdgeInsets.all(6),
        child: Text('Nhạc từ Audius - nhớ ủng hộ nghệ sĩ độc lập 💜',
            style: TextStyle(color: Colors.grey, fontSize: 11)),
      ),
    ]);
  }
}
