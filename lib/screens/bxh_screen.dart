import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../services/music_service.dart';
import '../widgets/song_art.dart';
import '../widgets/toast.dart';

class BxhScreen extends StatefulWidget {
  const BxhScreen({super.key});
  @override
  State<BxhScreen> createState() => _BxhScreenState();
}

class _BxhScreenState extends State<BxhScreen> {
  List<Song> _songs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await MusicService.trending();
      if (!mounted) return;
      setState(() {
        _songs = r;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Không tải được bảng xếp hạng. Kiểm tra mạng rồi thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('BXH - Thịnh hành tuần'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loading ? null : _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(onPressed: _load, child: const Text('Thử lại')),
                  ]),
                )
              : ListView.builder(
                  itemCount: _songs.length + 1,
                  itemBuilder: (_, i) {
                    if (i == _songs.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Nhạc từ Audius - nhớ ủng hộ nghệ sĩ độc lập 💜',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 12)),
                      );
                    }
                    final s = _songs[i];
                    final isCur = p.audio.current?.id == s.id;
                    return ListTile(
                      leading: SongArt(song: s),
                      title: Text('${i + 1}. ${s.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(s.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Icon(isCur && p.audio.isPlaying ? Icons.pause_circle : Icons.play_circle),
                      onTap: () {
                        if (isCur) {
                          p.audio.toggle();
                        } else {
                          toast(context, p.previewSong(s));
                        }
                      },
                    );
                  },
                ),
    );
  }
}
