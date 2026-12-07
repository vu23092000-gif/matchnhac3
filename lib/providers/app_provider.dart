import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';

class AppProvider extends ChangeNotifier {
  final AudioService audio = AudioService();
  SharedPreferences? _prefs;
  ApiService api = ApiService('');

  bool ready = false; // da doc xong du lieu da luu
  String baseUrl = '';
  UserModel? me;
  String startupMessage = ''; // hien o man hinh dang nhap (vd: mat ket noi)

  List<Invite> invites = [];
  String lastChangeNotice = '';
  String statusFilter = 'Tất cả'; // Tất cả | Đang chờ
  String genderFilter = 'Tất cả'; // Tất cả | Nam | Nữ
  String query = '';

  int _rev = -1;
  int _serverOffsetMs = 0; // gio may chu - gio may minh
  Timer? _timer;
  bool _polling = false;
  String? _playedInviteId;
  int? _playedPlayId;

  // ------------------------------------------------------------ khoi dong
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    baseUrl = _prefs!.getString('api_url') ?? kDefaultApiUrl;
    final token = _prefs!.getString('token');
    api = ApiService(baseUrl, token);
    audio.stateStream.listen((_) => notifyListeners(), onError: (_) {});
    if (token != null && baseUrl.isNotEmpty) {
      try {
        me = await api.me();
        _startPolling();
      } on ApiException catch (e) {
        if (e.status == 401) {
          await _prefs!.remove('token');
          api.token = null;
          startupMessage = 'Phiên đăng nhập đã hết hạn, hãy đăng nhập lại.';
        } else {
          startupMessage = e.message;
        }
      }
    }
    ready = true;
    notifyListeners();
  }

  // ------------------------------------------------------- dang nhap/ky
  String _normalizeUrl(String raw) {
    var u = raw.trim();
    if (u.isEmpty) return '';
    if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'https://$u';
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  Future<void> _setServer(String url) async {
    baseUrl = _normalizeUrl(url);
    await _prefs?.setString('api_url', baseUrl);
    api = ApiService(baseUrl);
  }

  // Tra ve null neu thanh cong, nguoc lai la thong bao loi
  Future<String?> login(String url, String username, String password) async {
    try {
      await _setServer(url);
      final r = await api.login(username.trim(), password);
      await _onAuth(r);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> register(
      String url, String username, String password, String name, Gender g) async {
    try {
      await _setServer(url);
      final r = await api.register(username.trim(), password, name.trim(), g);
      await _onAuth(r);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> _onAuth(Map<String, dynamic> r) async {
    final token = r['token'].toString();
    api.token = token;
    await _prefs?.setString('token', token);
    me = UserModel.fromJson((r['user'] as Map).cast<String, dynamic>());
    startupMessage = '';
    _rev = -1;
    _startPolling();
    notifyListeners();
  }

  Future<void> logout({String message = ''}) async {
    _timer?.cancel();
    _timer = null;
    try {
      if (me != null) {
        final s = activeSession;
        if (s != null && s.listener?.id == me!.id) {
          await api.leave(s.id);
        } else if (myInvite != null) {
          await api.cancelMine();
        }
      }
    } catch (_) {}
    await audio.stop();
    await _prefs?.remove('token');
    api.token = null;
    me = null;
    invites = [];
    lastChangeNotice = '';
    _rev = -1;
    _playedInviteId = null;
    _playedPlayId = null;
    startupMessage = message;
    notifyListeners();
  }

  Future<String?> updateProfile({String? name, String? bio, String? city}) async {
    try {
      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (bio != null) body['bio'] = bio;
      if (city != null) body['city'] = city;
      me = await api.updateMe(body);
      _rev = -1;
      notifyListeners();
      unawaited(refresh());
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  // ----------------------------------------------------------- dong bo
  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => refresh());
    refresh();
  }

  Future<void> refresh() async {
    if (_polling || me == null) return;
    _polling = true;
    try {
      _apply(await api.state(_rev));
    } on ApiException catch (e) {
      if (e.status == 401) await logout(message: 'Phiên đăng nhập đã hết hạn.');
    } catch (_) {
      // mat mang tam thoi: lan poll sau se thu lai
    } finally {
      _polling = false;
    }
  }

  void _apply(Map<String, dynamic> j) {
    if (me == null) return; // da dang xuat trong luc cho phan hoi
    final rev = (j['rev'] as num).toInt();
    final st = j['serverTime'];
    if (st is num) {
      _serverOffsetMs = st.toInt() - DateTime.now().millisecondsSinceEpoch;
    }
    final list = j['invites'];
    if (list is List && rev >= _rev) {
      invites = list.map((e) => Invite.fromJson((e as Map).cast<String, dynamic>())).toList();
      _rev = rev;
      _reconcile();
      notifyListeners();
    }
  }

  // So khop am thanh voi phong nghe hien tai (ca 2 may deu chay ham nay)
  void _reconcile() {
    final s = activeSession;
    if (s == null) {
      if (_playedInviteId != null) {
        _playedInviteId = null;
        _playedPlayId = null;
        audio.stop();
      }
      return;
    }
    if (_playedInviteId == s.id && _playedPlayId == s.playId) return;
    final isFirst = _playedInviteId != s.id;
    _playedInviteId = s.id;
    _playedPlayId = s.playId;
    final nowServer = DateTime.now().millisecondsSinceEpoch + _serverOffsetMs;
    final elapsed = (nowServer - s.startedAt).clamp(0, 6 * 3600 * 1000).toInt();
    audio.play(s.song, startAt: Duration(milliseconds: elapsed));
    if (!isFirst && s.changedByName != null) {
      lastChangeNotice = '🎵 ${s.changedByName} đã đổi bài thành ${s.song.title} - ${s.song.artist}';
    } else if (isFirst) {
      lastChangeNotice = '';
    }
  }

  // ----------------------------------------------------- trang thai cua toi
  String get myId => me?.id ?? '';

  Invite? get myInvite {
    for (final e in invites) {
      if (e.host.id == myId) return e;
    }
    return null;
  }

  Invite? get myListeningAsGuest {
    for (final e in invites) {
      if (e.listener?.id == myId) return e;
    }
    return null;
  }

  Invite? get activeSession {
    final mine = myInvite;
    if (mine != null && mine.status == InviteStatus.listening) return mine;
    return myListeningAsGuest;
  }

  bool get isHosting => myInvite != null;
  bool get isGuest => myListeningAsGuest != null;

  List<Invite> get filteredInvites {
    var list = invites;
    if (statusFilter == 'Đang chờ') list = list.where((e) => e.isWaiting).toList();
    if (genderFilter == 'Nam') list = list.where((e) => e.host.gender == Gender.nam).toList();
    if (genderFilter == 'Nữ') list = list.where((e) => e.host.gender == Gender.nu).toList();
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where((e) =>
              e.host.name.toLowerCase().contains(q) ||
              e.song.title.toLowerCase().contains(q) ||
              e.song.artist.toLowerCase().contains(q))
          .toList();
    }
    return list;
  }

  // 'ok' | 'has_invite' | 'is_guest'
  String canCreateInvite() {
    if (isGuest) return 'is_guest';
    if (isHosting) return 'has_invite';
    return 'ok';
  }

  // ------------------------------------------------------------ hanh dong
  // Moi ham tra ve null neu thanh cong, nguoc lai la thong bao loi
  Future<String?> _act(Future<Map<String, dynamic>> Function() f) async {
    try {
      _apply(await f());
      return null;
    } on ApiException catch (e) {
      if (e.status == 401) {
        await logout(message: 'Phiên đăng nhập đã hết hạn.');
      } else {
        _rev = -1;
        unawaited(refresh());
      }
      return e.message;
    }
  }

  Future<String?> createInvite(Song song) => _act(() => api.createInvite(song));
  Future<String?> cancelMyInvite() => _act(() => api.cancelMine());
  Future<String?> join(Invite inv, {bool force = false}) => _act(() => api.join(inv.id, force: force));
  Future<String?> exitListening(Invite inv) => _act(() => api.leave(inv.id));
  Future<String?> changeSong(Invite inv, Song s) => _act(() => api.changeSong(inv.id, s));

  // Nghe thu 1 bai (BXH / tim kiem) khi khong o trong phong nghe
  String? previewSong(Song s) {
    if (activeSession != null) {
      return 'Đang nghe cùng nhau, hãy thoát phòng trước khi nghe bài khác.';
    }
    audio.play(s);
    notifyListeners();
    return null;
  }

  Future<void> stopPreview() async {
    if (activeSession != null) return;
    await audio.stop();
    notifyListeners();
  }

  void setStatusFilter(String v) {
    statusFilter = v;
    notifyListeners();
  }

  void setGenderFilter(String v) {
    genderFilter = v;
    notifyListeners();
  }

  void setQuery(String v) {
    query = v;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    audio.dispose();
    super.dispose();
  }
}
