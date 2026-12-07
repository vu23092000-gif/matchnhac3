import '../config.dart';

enum Gender { nam, nu, khac }
enum InviteStatus { waiting, listening }

Gender genderFromString(String? s) {
  switch (s) {
    case 'nam':
      return Gender.nam;
    case 'nu':
      return Gender.nu;
    default:
      return Gender.khac;
  }
}

String genderLabel(Gender g) {
  switch (g) {
    case Gender.nam:
      return '♂️ Nam';
    case Gender.nu:
      return '♀️ Nữ';
    case Gender.khac:
      return '🌈 Khác';
  }
}

String genderIcon(Gender g) {
  switch (g) {
    case Gender.nam:
      return '♂️';
    case Gender.nu:
      return '♀️';
    case Gender.khac:
      return '🌈';
  }
}

class UserModel {
  final String id;
  final String name;
  final String handle;
  final String avatarEmoji;
  final String bio;
  final Gender gender;
  final List<String> genres;
  final String anthem;
  final String city;

  const UserModel({
    required this.id,
    required this.name,
    required this.handle,
    required this.avatarEmoji,
    required this.bio,
    required this.gender,
    required this.genres,
    required this.anthem,
    required this.city,
  });

  bool get isMale => gender == Gender.nam;

  factory UserModel.fromJson(Map<String, dynamic> j) {
    final g = j['genres'];
    return UserModel(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      handle: (j['handle'] ?? '').toString(),
      avatarEmoji: (j['avatarEmoji'] ?? '🎧').toString(),
      bio: (j['bio'] ?? '').toString(),
      gender: genderFromString(j['gender']?.toString()),
      genres: g is List ? g.map((e) => e.toString()).toList() : <String>[],
      anthem: (j['anthem'] ?? '').toString(),
      city: (j['city'] ?? '').toString(),
    );
  }
}

class Song {
  final String id;
  final String title;
  final String artist;
  final String genre;
  final String mood;
  final String? artwork; // chi dung de hien thi o danh sach tim kiem / BXH

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    this.genre = '',
    this.mood = '',
    this.artwork,
  });

  String get audioUrl => audiusStreamUrl(id);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'genre': genre,
        'mood': mood,
      };

  factory Song.fromJson(Map<String, dynamic> j) => Song(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? 'Không tên').toString(),
        artist: (j['artist'] ?? 'Không rõ').toString(),
        genre: (j['genre'] ?? '').toString(),
        mood: (j['mood'] ?? '').toString(),
      );

  // Doc 1 bai tu API Audius
  static Song? fromAudius(Map<String, dynamic> t) {
    final id = t['id']?.toString();
    if (id == null || id.isEmpty) return null;
    if (t['is_streamable'] == false) return null;
    final user = t['user'];
    final artist = user is Map ? (user['name']?.toString() ?? '') : '';
    String? art;
    final a = t['artwork'];
    if (a is Map) {
      art = (a['150x150'] ?? a['480x480'] ?? a['1000x1000'])?.toString();
    }
    return Song(
      id: id,
      title: (t['title'] ?? 'Không tên').toString(),
      artist: artist.isEmpty ? 'Không rõ' : artist,
      genre: (t['genre'] ?? '').toString(),
      mood: (t['mood'] ?? '').toString(),
      artwork: art,
    );
  }
}

class Invite {
  final String id;
  final UserModel host;
  final UserModel? listener;
  final Song song;
  final InviteStatus status;
  final int playId; // doi so nay thay doi => ca 2 may phat lai bai
  final int startedAt; // moc thoi gian may chu luc bai bat dau (ms)
  final String? changedByName;

  const Invite({
    required this.id,
    required this.host,
    required this.listener,
    required this.song,
    required this.status,
    required this.playId,
    required this.startedAt,
    required this.changedByName,
  });

  bool get isWaiting => status == InviteStatus.waiting;

  factory Invite.fromJson(Map<String, dynamic> j) {
    final l = j['listener'];
    final c = j['changedBy'];
    return Invite(
      id: (j['id'] ?? '').toString(),
      host: UserModel.fromJson((j['host'] as Map).cast<String, dynamic>()),
      listener: l is Map ? UserModel.fromJson(l.cast<String, dynamic>()) : null,
      song: Song.fromJson((j['song'] as Map).cast<String, dynamic>()),
      status: j['status'] == 'listening' ? InviteStatus.listening : InviteStatus.waiting,
      playId: (j['playId'] as num?)?.toInt() ?? 0,
      startedAt: (j['startedAt'] as num?)?.toInt() ?? 0,
      changedByName: c is Map ? c['name']?.toString() : null,
    );
  }
}

// Viet tat ten dai: giu ho + ten cuoi, ten dem -> chu cai dau
String shortName(String full) {
  final parts = full.trim().split(RegExp(r'\s+'));
  if (parts.length <= 2) return full;
  if (full.length <= 18) return full;
  final first = parts.first;
  final last = parts.last;
  final middles = parts.sublist(1, parts.length - 1).map((e) => '${e[0]}.').join(' ');
  return '$first $middles $last';
}
