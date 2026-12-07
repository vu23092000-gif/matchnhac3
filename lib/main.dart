import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MatchNhacApp());
}

class MatchNhacApp extends StatelessWidget {
  const MatchNhacApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider()..init(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'MatchNhac',
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF0B0B12),
          primaryColor: const Color(0xFF8B5CF6),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF8B5CF6),
            secondary: Color(0xFFEC4899),
          ),
          useMaterial3: true,
        ),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    if (!p.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (p.me == null) return const AuthScreen();
    return const MainShell();
  }
}
