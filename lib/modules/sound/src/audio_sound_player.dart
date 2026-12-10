// Đầu ra âm thanh thật bằng audioplayers (T-205, FR-012 AC6, AC9).

import 'dart:async';
import 'dart:developer' as developer;

import 'package:audioplayers/audioplayers.dart';

import 'sound_effect.dart';

/// Cấu hình phiên âm thanh (FR-012 AC6): iOS `ambient` (tôn trọng nút im
/// lặng, trộn với nhạc đang phát); Android theo âm lượng máy, không ép loa
/// ngoài, không giành audio focus của app khác.
AudioContext audioContextForPlatform() => AudioContext(
  // `ambient` tự trộn với âm của app khác và im khi gạt nút im lặng.
  iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  android: const AudioContextAndroid(
    isSpeakerphoneOn: false,
    stayAwake: false,
    contentType: AndroidContentType.sonification,
    usageType: AndroidUsageType.game,
    audioFocus: AndroidAudioFocus.none,
  ),
);

/// Độ dài file (giây), dùng làm thời gian chờ tối đa khi phát nối tiếp.
const Map<SoundEffect, Duration> _lengths = {
  SoundEffect.place: Duration(milliseconds: 140),
  SoundEffect.win: Duration(milliseconds: 1500),
  SoundEffect.lose: Duration(milliseconds: 1600),
  SoundEffect.draw: Duration(milliseconds: 1000),
};

String _asset(SoundEffect e) => 'sounds/${e.name}.wav';

/// Phát bằng `audioplayers`: `place` qua `AudioPool` (nhiều lần liên tiếp
/// không chờ nhau), âm kết quả qua một `AudioPlayer` riêng. Mọi lỗi bị nuốt
/// và ghi log, không làm app hỏng.
class AudioSoundPlayer implements SoundPlayer {
  AudioSoundPlayer();

  Future<void>? _ready;
  AudioPool? _placePool;
  AudioPlayer? _outcome;

  /// `false` khi không nạp được (ví dụ máy không có plugin âm thanh): mọi lời
  /// gọi phát thành không làm gì, không chờ.
  bool _available = false;

  /// Nạp sẵn file và cấu hình phiên âm thanh. Gọi khi mở app; gọi lại không
  /// làm gì thêm.
  Future<void> warmUp() => _ready ??= _init();

  Future<void> _init() async {
    try {
      final ctx = audioContextForPlatform();
      await AudioPlayer.global.setAudioContext(ctx);
      _placePool = await AudioPool.create(
        source: AssetSource(_asset(SoundEffect.place)),
        audioContext: ctx,
        minPlayers: 2,
        maxPlayers: 4,
        playerMode: PlayerMode.lowLatency,
      );
      final outcome = AudioPlayer()..audioCache = AudioCache.instance;
      await outcome.setReleaseMode(ReleaseMode.stop);
      await outcome.setAudioContext(ctx);
      await AudioCache.instance.loadAll([
        for (final e in SoundEffect.values)
          if (e != SoundEffect.place) _asset(e),
      ]);
      _outcome = outcome;
      _available = true;
    } catch (e) {
      developer.log('Không nạp được âm thanh: $e', name: 'sound');
    }
  }

  @override
  Future<void> play(SoundEffect effect) async {
    try {
      await warmUp();
      if (!_available) return;
      if (effect == SoundEffect.place) {
        final stop = await _placePool?.start();
        // Chế độ lowLatency không báo phát xong: tự trả player về pool.
        if (stop != null) {
          unawaited(
            Future<void>.delayed(
              _lengths[SoundEffect.place]! + const Duration(milliseconds: 50),
              stop,
            ),
          );
        }
      } else {
        await _playOutcome(effect);
      }
    } catch (e) {
      developer.log('Phát ${effect.name} lỗi: $e', name: 'sound');
    }
  }

  Future<void> _playOutcome(SoundEffect effect) async {
    final p = _outcome;
    if (p == null) return;
    await p.stop();
    await p.play(AssetSource(_asset(effect)));
  }

  @override
  Future<void> playSequence(List<SoundEffect> effects) async {
    await warmUp();
    for (final e in effects) {
      if (!_available) return;
      await play(e);
      // Chờ phát xong rồi mới phát cái sau, không chồng (FR-012 AC9). Thời
      // lượng file + 50 ms là đủ cho cả 2 loại đầu ra.
      await Future<void>.delayed(
        (_lengths[e] ?? Duration.zero) + const Duration(milliseconds: 50),
      );
    }
  }
}
