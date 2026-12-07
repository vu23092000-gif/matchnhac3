import 'package:flutter/material.dart';
import '../models/models.dart';

class ProfileScreen extends StatelessWidget {
  final UserModel user;
  final bool isMe;
  const ProfileScreen({super.key, required this.user, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(user.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: CircleAvatar(radius: 44, child: Text(user.avatarEmoji, style: const TextStyle(fontSize: 36))),
        ),
        const SizedBox(height: 8),
        Center(child: Text(user.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        Center(
          child: Text([
            user.handle,
            genderLabel(user.gender),
            if (user.city.isNotEmpty) user.city,
          ].join(' • ')),
        ),
        const SizedBox(height: 8),
        Center(child: Text(user.bio, textAlign: TextAlign.center)),
        const SizedBox(height: 16),
        if (user.anthem.isNotEmpty) Text('Anthem: ${user.anthem}'),
        if (user.genres.isNotEmpty) Text('Gu nhạc: ${user.genres.join(', ')}'),
        if (isMe)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('Sửa thông tin ở tab Cài đặt.', style: TextStyle(color: Colors.grey)),
          ),
      ]),
    );
  }
}
