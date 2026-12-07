import 'dart:async';
import 'package:just_audio/just_audio.dart';
import '../models/models.dart';

class AudioService {
  final AudioPlayer _p = AudioPlayer();
  Song? current;
  String? lastError;

  bool get isPlaying => _p.playing;
  bool get isLoading =>
      _p.processingState == ProcessingState.loading ||
      _p.processingState == ProcessingState.buffering;
  Duration? get duration => _p.duration;
  Stream<PlayerState> get stateStream => _p.playerStateStream;
  Stream<Duration> get positionStream => _p.positionStream;

  // startAt: phat tu giua bai (de 2 may nghe gan cung 1 doan)
  Future<void> play(Song s, {Duration? startAt}) async {
    current = s;
    lastError = null;
    try {
      await _p.setUrl(s.audioUrl);
      if (startAt != null && startAt > const Duration(seconds: 2)) {
        final d = _p.duration;
        if (d == null || startAt < d - const Duration(seconds: 3)) {
          await _p.seek(startAt);
        }
      }
      unawaited(_p.play());
    } catch (_) {
      lastError = 'Không phát được bài này';
    }
  }

  Future<void> toggle() async {
    if (_p.playing) {
      await _p.pause();
    } else {
      unawaited(_p.play());
    }
  }

  Future<void> stop() async {
    current = null;
    try {
      await _p.stop();
    } catch (_) {}
  }

  Future<void> seek(Duration d) async => _p.seek(d);

  void dispose() {
    _p.dispose();
  }
}
