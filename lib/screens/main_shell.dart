import 'package:flutter/material.dart';
import '../widgets/mini_player.dart';
import 'newfeed_screen.dart';
import 'bxh_screen.dart';
import 'cung_nghe_screen.dart';
import 'chat_list_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int idx = 2; // mo thang tab Cung nghe
  final pages = const [
    NewfeedScreen(),
    BxhScreen(),
    CungNgheScreen(),
    ChatListScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        Expanded(child: IndexedStack(index: idx, children: pages)),
        const MiniPlayer(),
      ]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: idx,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF12121C),
        selectedItemColor: const Color(0xFF8B5CF6),
        unselectedItemColor: Colors.grey,
        onTap: (i) => setState(() => idx = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Newfeed'),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events), label: 'BXH'),
          BottomNavigationBarItem(icon: Icon(Icons.headphones), label: 'Cùng nghe'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Nhắn tin'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Cài đặt'),
        ],
      ),
    );
  }
}
