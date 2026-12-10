// Kiểu cơ bản của game_core (data-model §1.1). Dart thuần.

/// Quân cờ. X luôn đi trước (FR-002 AC1).
enum Mark {
  x,
  o;

  Mark get other => this == x ? o : x;
}

/// Ô cờ. `x` theo cột, `y` theo hàng, (0,0) góc trên trái (3×3).
typedef Cell = ({int x, int y});

/// Một nước đi. Thứ tự trong `GameState.moves` là thứ tự đi.
typedef Move = ({Cell cell, Mark mark});

/// Loại bàn. Tên enum dùng chung với server (`classic3x3` / `infinite`).
enum BoardType {
  classic3x3(3),
  infinite(5);

  const BoardType(this.winLength);

  /// Số quân liên tiếp cần để thắng.
  final int winLength;
}

/// Lý do ván kết thúc bằng thắng thua.
/// Chế độ chơi (data-model §1.3). `local_play` export lại.
enum GameMode { vsAi, localTwoPlayer, online }

enum EndReason { line, resign, leave }

/// Lý do nước đi bị từ chối. Khi bị từ chối, trạng thái giữ nguyên.
enum MoveRejection { occupied, gameOver, outOfBounds, notYourTurn }

/// Kết quả ván.
sealed class GameResult {
  const GameResult();
}

final class Ongoing extends GameResult {
  const Ongoing();
}

final class Win extends GameResult {
  Win(this.winner, List<Cell> line, this.reason)
    : line = List.unmodifiable(line);

  final Mark winner;

  /// Toàn bộ dãy quân thắng; rỗng khi thắng do đầu hàng/rời phòng.
  final List<Cell> line;
  final EndReason reason;
}

final class Draw extends GameResult {
  const Draw();
}
