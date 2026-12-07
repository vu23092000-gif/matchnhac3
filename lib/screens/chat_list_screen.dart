import 'package:flutter/material.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nhắn tin')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Nhắn tin sẽ có ở phiên bản sau 💬',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
        ),
      ),
    );
  }
}
