// Provider âm thanh (T-205, FR-013 AC1–AC2).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tic_tac_toe/modules/settings/settings.dart';

import 'audio_sound_player.dart';
import 'sound_effect.dart';

/// Đầu ra thô (bản thật phát bằng `audioplayers`). Test thay bằng bản giả.
final soundOutputProvider = Provider<SoundPlayer>((ref) => AudioSoundPlayer());

/// Bộ phát mà controller dùng: đọc công tắc Âm thanh **mỗi lần phát** rồi
/// chuyển nguyên lời gọi tới [soundOutputProvider]. Tắt → không phát gì.
final soundPlayerProvider = Provider<SoundPlayer>(
  (ref) => _GatedSoundPlayer(
    output: () => ref.read(soundOutputProvider),
    soundOn: () => ref.read(settingsProvider).soundOn,
  ),
);

class _GatedSoundPlayer implements SoundPlayer {
  _GatedSoundPlayer({required this.output, required this.soundOn});

  final SoundPlayer Function() output;
  final bool Function() soundOn;

  @override
  Future<void> play(SoundEffect effect) async {
    if (!soundOn()) return;
    await output().play(effect);
  }

  @override
  Future<void> playSequence(List<SoundEffect> effects) async {
    if (!soundOn()) return;
    await output().playSequence(effects);
  }
}
