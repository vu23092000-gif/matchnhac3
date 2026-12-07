import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/invite_cell.dart';
import '../widgets/toast.dart';
import 'song_picker.dart';

class CungNgheScreen extends StatelessWidget {
  const CungNgheScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final list = p.filteredInvites;
    final s = p.activeSession;
    final iAmHost = s != null && s.host.id == p.myId;
    final partner = s == null ? null : (iAmHost ? s.listener : s.host);
    return Scaffold(
      appBar: AppBar(title: const Text('Cùng nghe'), backgroundColor: Colors.transparent),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            onChanged: p.setQuery,
            decoration: InputDecoration(
              hintText: 'Tìm tên / bài hát...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
              filled: true,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // FILTER CHI CO 2: Tat ca / Dang cho + Loc gioi tinh
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            for (final f in ['Tất cả', 'Đang chờ'])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: p.statusFilter == f,
                  onSelected: (_) => p.setStatusFilter(f),
                ),
              ),
            const Spacer(),
            PopupMenuButton<String>(
              icon: const Icon(Icons.wc),
              tooltip: 'Lọc giới tính',
              onSelected: p.setGenderFilter,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'Tất cả', child: Text('Tất cả')),
                PopupMenuItem(value: 'Nam', child: Text('♂️ Nam')),
                PopupMenuItem(value: 'Nữ', child: Text('♀️ Nữ')),
              ],
            ),
            if (p.genderFilter != 'Tất cả')
              Chip(
                label: Text(p.genderFilter),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () => p.setGenderFilter('Tất cả'),
              ),
          ]),
        ),
        if (s != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.purple.withAlpha(50),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('🎧 Đang nghe cùng ${partner?.name ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text('${s.song.title} - ${s.song.artist}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white70)),
              Row(children: [
                TextButton.icon(
                  onPressed: () async {
                    final song = await pickSong(context);
                    if (song == null || !context.mounted) return;
                    toast(context, await p.changeSong(s, song));
                  },
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('Đổi bài'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () async {
                    toast(context, iAmHost ? await p.cancelMyInvite() : await p.exitListening(s));
                  },
                  child: Text(iAmHost ? '✕ Kết thúc' : '✕ Thoát'),
                ),
              ]),
            ]),
          ),
        if (p.lastChangeNotice.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: Text(p.lastChangeNotice,
                style: const TextStyle(color: Colors.pinkAccent, fontSize: 12)),
          ),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Chưa có lời mời nào.\nHãy là người đầu tiên bấm "Mời nghe cùng" 🎶',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisExtent: 172,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: list.length,
                  itemBuilder: (_, i) => InviteCell(invite: list[i]),
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ElevatedButton.icon(
            onPressed: () => _onCreate(context, p),
            icon: const Icon(Icons.add),
            label: const Text('Mời nghe cùng'),
          ),
        ),
      ]),
    );
  }

  Future<void> _onCreate(BuildContext ctx, AppProvider p) async {
    final can = p.canCreateInvite();
    if (can == 'is_guest') {
      final cur = p.myListeningAsGuest!;
      final ok = await confirmDialog(
        ctx,
        title: 'Thoát để tạo lời mời?',
        body: 'Bạn đang nghe cùng ${cur.host.name}. Nếu tạo lời mời riêng, bạn sẽ thoát nghe với ${cur.host.name}.',
        yes: 'Đồng ý - Thoát & Tạo',
        no: 'Hủy',
      );
      if (!ok || !ctx.mounted) return;
      final song = await pickSong(ctx);
      if (song == null || !ctx.mounted) return;
      String? err = await p.exitListening(cur);
      err ??= await p.createInvite(song);
      toast(ctx, err);
      return;
    }
    if (can == 'has_invite') {
      final ok = await confirmDialog(
        ctx,
        title: 'Bạn đang có lời mời',
        body: 'Mỗi acc chỉ 1 lời mời: ${p.myInvite!.song.title}. Muốn thay thế không?',
        yes: 'Thay thế',
        no: 'Giữ lời mời cũ',
      );
      if (!ok || !ctx.mounted) return;
    }
    final song = await pickSong(ctx);
    if (song == null || !ctx.mounted) return;
    toast(ctx, await p.createInvite(song));
  }
}
