import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'song_art.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final cur = p.audio.current;
    if (cur == null) return const SizedBox.shrink();
    final inSession = p.activeSession != null;
    final err = p.audio.lastError;
    return Material(
      color: const Color(0xFF1F1F2E),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        StreamBuilder<Duration>(
          stream: p.audio.positionStream,
          builder: (context, snap) {
            final pos = snap.data ?? Duration.zero;
            final dur = p.audio.duration;
            double v = 0;
            if (dur != null && dur.inMilliseconds > 0) {
              v = (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0).toDouble();
            }
            return LinearProgressIndicator(value: v, minHeight: 2);
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            SongArt(song: cur, size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cur.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text(
                  err ?? (inSession ? '🎧 Đang nghe cùng nhau · ${cur.artist}' : cur.artist),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: err != null ? Colors.redAccent : Colors.grey),
                ),
              ]),
            ),
            if (p.audio.isLoading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else
              IconButton(
                icon: Icon(p.audio.isPlaying ? Icons.pause : Icons.play_arrow),
                onPressed: () => p.audio.toggle(),
              ),
            if (!inSession)
              IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () => p.stopPreview()),
          ]),
        ),
      ]),
    );
  }
}
