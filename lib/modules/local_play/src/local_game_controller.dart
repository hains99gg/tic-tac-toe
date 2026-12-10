// Controller ván offline (T-104). Âm thanh nối vào ở T-207; AI ở phase 3.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'models.dart';

/// Mỗi màn ván có controller riêng; tự huỷ khi rời màn, nên vào lại là ván mới
/// và không có gì được lưu (FR-004 AC6).
final localGameControllerProvider = NotifierProvider.autoDispose
    .family<LocalGameController, LocalGameView, LocalGameConfig>(
      LocalGameController.new,
    );

class LocalGameController extends Notifier<LocalGameView> {
  LocalGameController(this.config);

  final LocalGameConfig config;

  @override
  LocalGameView build() =>
      LocalGameView(state: GameState.initial(config.boardType));

  /// Đặt quân của người có lượt. Nước không hợp lệ thì không đổi gì và
  /// không phát âm (FR-002 AC2, AC5, FR-012 AC2).
  void tapCell(Cell cell) {
    if (state.inputLocked) return;
    switch (state.state.play(cell)) {
      case Accepted(:final next):
        state = LocalGameView(state: next);
        _playMoveSound(next.result);
      case Rejected():
        break;
    }
  }

  /// Nước thường → `place`; nước kết thúc ván → `place` rồi âm kết quả, phát
  /// nối tiếp trong một lời gọi (FR-012 AC1, AC9).
  void _playMoveSound(GameResult result) {
    final sound = ref.read(soundPlayerProvider);
    if (result is Ongoing) {
      sound.play(SoundEffect.place);
      return;
    }
    sound.playSequence([
      SoundEffect.place,
      outcomeSound(
        result: result,
        mode: config.mode,
        mySide: config.mode == GameMode.localTwoPlayer
            ? null
            : config.humanMark,
      ),
    ]);
  }

  /// Bắt đầu ván mới cùng chế độ, cùng loại bàn. UI hỏi xác nhận trước nếu
  /// ván đang dở (FR-004 AC2, AC3).
  void newGame() {
    state = LocalGameView(state: GameState.initial(config.boardType));
  }
}
