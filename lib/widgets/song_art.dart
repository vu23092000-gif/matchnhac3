import 'package:flutter/material.dart';
import '../models/models.dart';

class SongArt extends StatelessWidget {
  final Song song;
  final double size;
  const SongArt({super.key, required this.song, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: const Color(0xFF8B5CF6).withAlpha(60),
      child: Icon(Icons.music_note, size: size * .5),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: song.artwork == null
          ? placeholder
          : Image.network(
              song.artwork!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
            ),
    );
  }
}
