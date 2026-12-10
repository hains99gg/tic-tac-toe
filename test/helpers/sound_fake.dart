// Bộ phát âm thanh giả: ghi lại mọi lời gọi tới đầu ra âm thanh của app.
// Quy ước cắm vào app: test/helpers/ui_hooks_p2.dart (`soundOutputProvider`).

import 'package:tic_tac_toe/modules/sound/sound.dart';

class RecordingSoundPlayer implements SoundPlayer {
  /// Mỗi lời gọi một dòng: `play:place` hoặc `seq:place,win`.
  final List<String> calls = [];

  @override
  Future<void> play(SoundEffect effect) async {
    calls.add('play:${effect.name}');
  }

  @override
  Future<void> playSequence(List<SoundEffect> effects) async {
    calls.add('seq:${effects.map((e) => e.name).join(',')}');
  }

  void clear() => calls.clear();
}
