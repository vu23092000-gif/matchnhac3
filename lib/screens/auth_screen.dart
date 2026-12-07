import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _url = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hidePass = true;
  Gender _gender = Gender.nam;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>();
    _url.text = p.baseUrl;
    _error = p.startupMessage.isEmpty ? null : p.startupMessage;
  }

  @override
  void dispose() {
    _url.dispose();
    _user.dispose();
    _pass.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final p = context.read<AppProvider>();
    if (_url.text.trim().isEmpty) {
      setState(() => _error = 'Hãy nhập địa chỉ máy chủ (mở mục "Máy chủ" bên dưới).');
      return;
    }
    if (_user.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Nhập tên đăng nhập và mật khẩu.');
      return;
    }
    if (_register && _name.text.trim().isEmpty) {
      setState(() => _error = 'Nhập tên hiển thị.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final String? err = _register
        ? await p.register(_url.text, _user.text, _pass.text, _name.text, _gender)
        : await p.login(_url.text, _user.text, _pass.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('🎧', textAlign: TextAlign.center, style: TextStyle(fontSize: 56)),
                  const SizedBox(height: 4),
                  const Text('MatchNhac',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Ghép đôi bằng nhạc - Cùng nghe 1 vs 1',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  if (_register) ...[
                    TextField(
                      controller: _name,
                      enabled: !_busy,
                      decoration: const InputDecoration(
                          labelText: 'Tên hiển thị', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      const Text('Giới tính: '),
                      const SizedBox(width: 8),
                      for (final g in Gender.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(genderLabel(g)),
                            selected: _gender == g,
                            onSelected: _busy ? null : (_) => setState(() => _gender = g),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _user,
                    enabled: !_busy,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                        labelText: 'Tên đăng nhập',
                        helperText: _hint,
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pass,
                    enabled: !_busy,
                    obscureText: _hidePass,
                    onSubmitted: (_) => _busy ? null : _submit(),
                    decoration: InputDecoration(
                      labelText: 'Mật khẩu',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_hidePass ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _hidePass = !_hidePass),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _busy
                          ? const SizedBox(
                              height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_register ? 'Tạo tài khoản' : 'Đăng nhập'),
                    ),
                  ),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Máy chủ miễn phí có thể mất ~1 phút để thức dậy ở lần đầu.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _register = !_register;
                              _error = null;
                            }),
                    child: Text(_register ? 'Đã có tài khoản? Đăng nhập' : 'Chưa có tài khoản? Đăng ký'),
                  ),
                  ExpansionTile(
                    initiallyExpanded: _url.text.isEmpty,
                    title: const Text('Máy chủ', style: TextStyle(fontSize: 14)),
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    children: [
                      TextField(
                        controller: _url,
                        enabled: !_busy,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          hintText: 'https://ten-may-chu.onrender.com',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const String _hint = '3-20 ký tự: chữ thường, số hoặc _';
