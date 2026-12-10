// Controller ván offline (T-104). Phase 1 chỉ có `localTwoPlayer`;
// AI và âm thanh nối vào ở phase 2–3.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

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

  /// Đặt quân của người có lượt. Nước không hợp lệ thì không đổi gì
  /// (FR-002 AC2, AC5).
  void tapCell(Cell cell) {
    if (state.inputLocked) return;
    switch (state.state.play(cell)) {
      case Accepted(:final next):
        state = LocalGameView(state: next);
      case Rejected():
        break;
    }
  }

  /// Bắt đầu ván mới cùng chế độ, cùng loại bàn. UI hỏi xác nhận trước nếu
  /// ván đang dở (FR-004 AC2, AC3).
  void newGame() {
    state = LocalGameView(state: GameState.initial(config.boardType));
  }
}
