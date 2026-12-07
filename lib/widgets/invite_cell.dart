import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../screens/profile_screen.dart';
import 'toast.dart';

class InviteCell extends StatelessWidget {
  final Invite invite;
  const InviteCell({super.key, required this.invite});

  double _fontFor(String n) {
    if (n.length <= 10) return 12;
    if (n.length <= 15) return 11;
    if (n.length <= 20) return 10;
    return 9;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final isMeHost = invite.host.id == p.myId;
    final isMeListener = invite.listener?.id == p.myId;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A26),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        // Ten bai chay - marquee don gian
        SizedBox(
          height: 16,
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text('🎵 ${invite.song.title} - ${invite.song.artist}',
                style: const TextStyle(fontSize: 11, color: Colors.purpleAccent)),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _avatarCol(context, invite.host, isMeHost, true),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Text('🎶', style: TextStyle(fontSize: 14)),
          ),
          invite.isWaiting || invite.listener == null
              ? _emptyCol()
              : _avatarCol(context, invite.listener!, isMeListener, false),
        ]),
        _actionButton(context, p),
      ]),
    );
  }

  Widget _avatarCol(BuildContext ctx, UserModel u, bool isMe, bool isHost) {
    final name = shortName(u.name);
    return Expanded(
      child: InkWell(
        onTap: () => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => ProfileScreen(user: u, isMe: isMe)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 24, child: Text(u.avatarEmoji, style: const TextStyle(fontSize: 22))),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(name,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: _fontFor(name), fontWeight: FontWeight.bold)),
          ),
          Text('${genderIcon(u.gender)} ${isHost ? '👑' : ''} ${isMe ? 'Bạn' : ''}',
              style: const TextStyle(fontSize: 9, color: Colors.grey)),
        ]),
      ),
    );
  }

  Widget _emptyCol() {
    return Expanded(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.purpleAccent, width: 1.5),
          ),
          child: const Center(child: Text('🎧', style: TextStyle(fontSize: 18))),
        ),
        const SizedBox(height: 3),
        const Text('Đang chờ...', style: TextStyle(fontSize: 9, color: Colors.grey)),
      ]),
    );
  }

  Widget _btn(Widget child) => SizedBox(height: 28, width: double.infinity, child: child);

  Widget _actionButton(BuildContext ctx, AppProvider p) {
    const small = TextStyle(fontSize: 11);
    final pad = FilledButton.styleFrom(padding: EdgeInsets.zero);
    if (invite.host.id == p.myId) {
      return _btn(OutlinedButton(
        style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: () async => toast(ctx, await p.cancelMyInvite()),
        child: const Text('Hủy lời mời', style: small),
      ));
    }
    if (invite.listener?.id == p.myId) {
      return _btn(FilledButton(
        style: pad,
        onPressed: () async => toast(ctx, await p.exitListening(invite)),
        child: const Text('✕ Thoát nghe', style: small),
      ));
    }
    if (!invite.isWaiting) {
      return _btn(const Center(
        child: Text('Đã có người nghe', style: TextStyle(fontSize: 10, color: Colors.grey)),
      ));
    }
    if (p.isHosting) {
      return _btn(FilledButton(
        style: pad,
        onPressed: () => _blockedHosting(ctx, p),
        child: const Text('Vào nghe 🔒', style: small),
      ));
    }
    return _btn(FilledButton(
      style: pad,
      onPressed: () => _tryJoin(ctx, p),
      child: const Text('Vào nghe', style: small),
    ));
  }

  Future<void> _tryJoin(BuildContext ctx, AppProvider p) async {
    final cur = p.myListeningAsGuest;
    if (cur != null && cur.id != invite.id) {
      // DANG NGHE KE -> hoi co muon doi khong
      final ok = await confirmDialog(
        ctx,
        title: 'Đổi người nghe cùng?',
        body: 'Bạn đang nghe cùng ${cur.host.name} - ${cur.song.title}. Muốn thoát để nghe với ${invite.host.name} - ${invite.song.title} không?',
        yes: 'Đồng ý - Thoát & Nghe',
        no: 'Hủy',
      );
      if (!ok || !ctx.mounted) return;
      toast(ctx, await p.join(invite, force: true));
      return;
    }
    toast(ctx, await p.join(invite));
  }

  Future<void> _blockedHosting(BuildContext ctx, AppProvider p) async {
    // DANG MOI -> phai huy loi moi cua minh moi vao nghe duoc
    final mine = p.myInvite;
    if (mine == null) return;
    final ok = await confirmDialog(
      ctx,
      title: 'Bạn đang mời nghe',
      body: 'Bạn đang mời bài ${mine.song.title}. Phải HỦY lời mời của mình trước mới vào nghe cùng người khác được.',
      yes: 'Hủy & Vào nghe',
      no: 'Giữ lời mời',
    );
    if (!ok || !ctx.mounted) return;
    toast(ctx, await p.join(invite, force: true));
  }
}
