// Hiệu ứng âm thanh và hàm chọn âm kết quả (contracts/game-core-api.md §5).

import 'package:tic_tac_toe/modules/game_core/game_core.dart';

enum SoundEffect { place, win, lose, draw }

abstract interface class SoundPlayer {
  Future<void> play(SoundEffect effect);

  /// Phát lần lượt: cái sau bắt đầu khi cái trước xong (FR-012 AC9).
  Future<void> playSequence(List<SoundEffect> effects);
}

/// Âm kết quả ván (FR-012 AC3–AC5). [mySide] = `null` khi 2 người cùng máy.
SoundEffect outcomeSound({
  required GameResult result,
  required GameMode mode,
  Mark? mySide,
}) {
  switch (result) {
    case Draw():
      return SoundEffect.draw;
    case Win(:final winner):
      if (mode == GameMode.localTwoPlayer) return SoundEffect.win;
      return winner == mySide ? SoundEffect.win : SoundEffect.lose;
    case Ongoing():
      throw ArgumentError.value(result, 'result', 'ván chưa kết thúc');
  }
}
