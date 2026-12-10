// Cấu hình ván offline (data-model §1.3).

import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

// `GameMode` nằm ở `game_core` để `sound` (outcomeSound) dùng được mà không
// phụ thuộc `local_play` (plan §3.1); `local_play` vẫn export như trước.
export 'package:tic_tac_toe/modules/game_core/game_core.dart' show GameMode;

export 'package:tic_tac_toe/modules/ai/ai.dart' show Difficulty;

/// Cấu hình một ván offline. `difficulty`, `humanMark` chỉ dùng cho `vsAi`.
final class LocalGameConfig {
  const LocalGameConfig({
    required this.mode,
    required this.boardType,
    this.difficulty = Difficulty.medium,
    this.humanMark = Mark.x,
  });

  final GameMode mode;
  final BoardType boardType;
  final Difficulty difficulty;
  final Mark humanMark;

  @override
  bool operator ==(Object other) =>
      other is LocalGameConfig &&
      other.mode == mode &&
      other.boardType == boardType &&
      other.difficulty == difficulty &&
      other.humanMark == humanMark;

  @override
  int get hashCode => Object.hash(mode, boardType, difficulty, humanMark);
}

/// Trạng thái màn ván offline. Chỉ nằm trong bộ nhớ, không lưu (FR-004 AC6).
final class LocalGameView {
  const LocalGameView({
    required this.state,
    this.inputLocked = false,
    this.aiThinking = false,
  });

  final GameState state;
  final bool inputLocked;
  final bool aiThinking;

  /// Ván đang dở: đã có nước đi và chưa kết thúc.
  bool get inProgress => state.result is Ongoing && state.moves.isNotEmpty;
}
