// Trạng thái ván bất biến (data-model §1.2, contracts/game-core-api.md §1).

import 'rules.dart';
import 'types.dart';

/// Kết quả của `GameState.play`.
sealed class MoveOutcome {
  const MoveOutcome();
}

final class Accepted extends MoveOutcome {
  const Accepted(this.next);
  final GameState next;
}

final class Rejected extends MoveOutcome {
  const Rejected(this.reason);
  final MoveRejection reason;
}

/// Trạng thái một ván. Bất biến: `play` trả về trạng thái mới, không sửa
/// trạng thái cũ. Không có API đi lại (FR-002 AC6).
final class GameState {
  GameState._({
    required this.boardType,
    required Map<Cell, Mark> cells,
    required List<Move> moves,
    required this.turn,
    required this.result,
  }) : cells = Map.unmodifiable(cells),
       moves = List.unmodifiable(moves);

  /// Ván mới: bàn trống, lượt X (FR-002 AC1).
  factory GameState.initial(BoardType type) => GameState._(
    boardType: type,
    cells: const {},
    moves: const [],
    turn: Mark.x,
    result: const Ongoing(),
  );

  final BoardType boardType;
  final Map<Cell, Mark> cells;
  final List<Move> moves;
  final Mark turn;
  final GameResult result;

  Move? get lastMove => moves.isEmpty ? null : moves.last;

  /// Đặt quân của người đang có lượt vào [cell].
  /// Thứ tự kiểm tra: gameOver → outOfBounds → occupied.
  MoveOutcome play(Cell cell) {
    if (result is! Ongoing) return const Rejected(MoveRejection.gameOver);
    if (!isInBounds(boardType, cell)) {
      return const Rejected(MoveRejection.outOfBounds);
    }
    if (cells.containsKey(cell)) return const Rejected(MoveRejection.occupied);

    final nextCells = Map<Cell, Mark>.of(cells)..[cell] = turn;
    final nextMoves = List<Move>.of(moves)..add((cell: cell, mark: turn));
    final line = findWinLine(nextCells, cell, boardType.winLength);
    final GameResult nextResult;
    if (line != null) {
      nextResult = Win(turn, line, EndReason.line);
    } else if (boardType == BoardType.classic3x3 && nextCells.length == 9) {
      nextResult = const Draw();
    } else {
      nextResult = const Ongoing();
    }
    return Accepted(
      GameState._(
        boardType: boardType,
        cells: nextCells,
        moves: nextMoves,
        turn: turn.other,
        result: nextResult,
      ),
    );
  }
}

/// Dựng lại ván từ danh sách nước. Ném [ArgumentError] nếu có nước không hợp
/// lệ hoặc sai lượt.
GameState replay(BoardType type, List<Move> moves) {
  var state = GameState.initial(type);
  for (final (i, move) in moves.indexed) {
    if (move.mark != state.turn) {
      throw ArgumentError('Nước $i: sai lượt (${move.mark})');
    }
    switch (state.play(move.cell)) {
      case Accepted(:final next):
        state = next;
      case Rejected(:final reason):
        throw ArgumentError('Nước $i bị từ chối: ${reason.name}');
    }
  }
  return state;
}
