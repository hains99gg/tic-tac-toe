// Luật dùng chung: biên toạ độ, tìm đường thắng (FR-002 AC3).

import 'types.dart';

/// Giới hạn toạ độ bàn vô hạn (data-model §1.1).
const int kInfiniteBound = 10000;

bool isInBounds(BoardType type, Cell cell) => switch (type) {
  BoardType.classic3x3 =>
    cell.x >= 0 && cell.x <= 2 && cell.y >= 0 && cell.y <= 2,
  BoardType.infinite =>
    cell.x.abs() <= kInfiniteBound && cell.y.abs() <= kInfiniteBound,
};

const List<(int, int)> _directions = [(1, 0), (0, 1), (1, 1), (1, -1)];

/// Dãy quân cùng loại liên tiếp đi qua [last] dài ≥ [winLength] (toàn bộ dãy),
/// hoặc `null` nếu chưa thắng.
List<Cell>? findWinLine(Map<Cell, Mark> cells, Cell last, int winLength) {
  final mark = cells[last];
  if (mark == null) return null;
  for (final (dx, dy) in _directions) {
    final line = <Cell>[last];
    for (final sign in const [1, -1]) {
      var x = last.x + sign * dx;
      var y = last.y + sign * dy;
      while (cells[(x: x, y: y)] == mark) {
        line.add((x: x, y: y));
        x += sign * dx;
        y += sign * dy;
      }
    }
    if (line.length >= winLength) return line;
  }
  return null;
}
