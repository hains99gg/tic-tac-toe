/// Module `sound`: Hiệu ứng âm thanh (place, win, lose, draw) bọc audioplayers.
///
/// API công khai của module: module khác chỉ import file này (plan §3.1).
library;

export 'src/audio_sound_player.dart'
    show AudioSoundPlayer, audioContextForPlatform;
export 'src/sound_effect.dart';
export 'src/sound_providers.dart';
