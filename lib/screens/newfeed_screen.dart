import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';

class NewfeedScreen extends StatelessWidget {
  const NewfeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final live = p.invites.where((e) => !e.isWaiting).toList();
    final waiting = p.invites.where((e) => e.isWaiting).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('MatchNhac')),
      body: ListView(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text('Xin chào, ${p.me?.name ?? ''} 👋',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        if (live.isEmpty && waiting.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Chưa ai đang nghe nhạc. Vào tab "Cùng nghe" để mời người khác nghe cùng nhé!',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        if (live.isNotEmpty) _header('Đang nghe cùng nhau'),
        for (final e in live) _tile(e),
        if (waiting.isNotEmpty) _header('Đang chờ người nghe cùng'),
        for (final e in waiting) _tile(e),
      ]),
    );
  }

  Widget _header(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(t, style: const TextStyle(color: Colors.purpleAccent, fontWeight: FontWeight.bold)),
      );

  Widget _tile(Invite e) => ListTile(
        leading: CircleAvatar(child: Text(e.host.avatarEmoji)),
        title: Text(e.listener == null ? e.host.name : '${e.host.name} 🎶 ${e.listener!.name}'),
        subtitle: Text('🎵 ${e.song.title} - ${e.song.artist}', maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}
