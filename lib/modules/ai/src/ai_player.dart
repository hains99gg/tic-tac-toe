// AI đấu máy (T-301 – T-303, contracts/game-core-api.md §2). Dart thuần.

import 'dart:math';

import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'classic_ai.dart';

/// Mức khó của máy (data-model §1.3). `local_play` export lại enum này.
enum Difficulty { easy, medium, hard }

/// Giới hạn tính toán của AI. Bàn 3×3 duyệt hết nên không dùng tới; bàn vô
/// hạn (phase 4) dùng thời gian hoặc độ sâu.
final class AiLimits {
  const AiLimits.time(Duration this.budget) : plies = null;
  const AiLimits.depth(int this.plies) : budget = null;

  final Duration? budget;
  final int? plies;
}

/// Một AI chọn nước cho bên đang có lượt.
abstract interface class AiPlayer {
  /// Ô trống hợp lệ cho bên đang có lượt. Ván đã kết thúc → [StateError].
  Cell chooseMove(GameState state);
}

/// Tạo AI cho [type] ở mức [level]. Mọi lựa chọn ngẫu nhiên lấy từ [random],
/// nên cùng thế cờ, cùng seed thì cùng nước.
AiPlayer createAi(
  BoardType type,
  Difficulty level, {
  required Random random,
  AiLimits limits = const AiLimits.time(Duration(milliseconds: 1000)),
}) => switch (type) {
  BoardType.classic3x3 => ClassicAi(level, random),
  // AI bàn vô hạn làm ở phase 4 (T-407 – T-410).
  BoardType.infinite => throw UnimplementedError('AI bàn vô hạn: phase 4'),
};
