import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/toast.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final me = p.me;
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(children: [
        if (me != null)
          ListTile(
            leading: CircleAvatar(child: Text(me.avatarEmoji)),
            title: Text(me.name),
            subtitle: Text('${me.handle}${me.city.isEmpty ? '' : ' • ${me.city}'}'),
          ),
        ListTile(
          leading: const Icon(Icons.edit),
          title: const Text('Sửa profile'),
          onTap: () => showDialog(context: context, builder: (_) => const _EditProfileDialog()),
        ),
        ListTile(
          leading: const Icon(Icons.dns),
          title: const Text('Máy chủ'),
          subtitle: Text(p.baseUrl),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.redAccent),
          title: const Text('Đăng xuất', style: TextStyle(color: Colors.redAccent)),
          onTap: () async {
            final ok = await confirmDialog(
              context,
              title: 'Đăng xuất?',
              body: 'Lời mời / phòng nghe của bạn (nếu có) sẽ bị đóng.',
              yes: 'Đăng xuất',
              no: 'Hủy',
            );
            if (ok) await p.logout();
          },
        ),
      ]),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog();
  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _city;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final me = context.read<AppProvider>().me!;
    _name = TextEditingController(text: me.name);
    _bio = TextEditingController(text: me.bio);
    _city = TextEditingController(text: me.city);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context
        .read<AppProvider>()
        .updateProfile(name: _name.text, bio: _bio.text, city: _city.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sửa profile'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Tên hiển thị')),
          TextField(controller: _city, decoration: const InputDecoration(labelText: 'Thành phố')),
          TextField(controller: _bio, maxLines: 2, decoration: const InputDecoration(labelText: 'Giới thiệu')),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ),
        ]),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(onPressed: _busy ? null : _save, child: const Text('Lưu')),
      ],
    );
  }
}
