// AI bàn 3×3: Dễ (T-301), Trung bình (T-302), Khó (T-303).

import 'dart:math';

import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'ai_player.dart';

/// 8 đường thắng, ô đánh số `y * 3 + x`.
const List<List<int>> _lines = [
  [0, 1, 2],
  [3, 4, 5],
  [6, 7, 8],
  [0, 3, 6],
  [1, 4, 7],
  [2, 5, 8],
  [0, 4, 8],
  [2, 4, 6],
];

final class ClassicAi implements AiPlayer {
  ClassicAi(this.level, this._random);

  final Difficulty level;
  final Random _random;

  @override
  Cell chooseMove(GameState state) {
    if (state.result is! Ongoing) {
      throw StateError('Ván đã kết thúc, không có nước để đi');
    }
    // 0 = trống, 1 = bên có lượt, 2 = đối thủ.
    final board = List<int>.filled(9, 0);
    state.cells.forEach((c, m) {
      board[c.y * 3 + c.x] = m == state.turn ? 1 : 2;
    });
    final empties = [
      for (var i = 0; i < 9; i++)
        if (board[i] == 0) i,
    ];
    final int index = switch (level) {
      Difficulty.easy => _pick(empties),
      Difficulty.medium => _medium(board, empties),
      Difficulty.hard => _hard(board, empties),
    };
    return (x: index % 3, y: index ~/ 3);
  }

  int _pick(List<int> options) => options[_random.nextInt(options.length)];

  /// Thắng ngay → chặn → ngẫu nhiên (FR-006 AC3).
  int _medium(List<int> board, List<int> empties) {
    final wins = _winningCells(board, empties, 1);
    if (wins.isNotEmpty) return _pick(wins);
    final blocks = _winningCells(board, empties, 2);
    if (blocks.isNotEmpty) return _pick(blocks);
    return _pick(empties);
  }

  /// Minimax đầy đủ (FR-006 AC4): chọn ngẫu nhiên trong các nước tốt nhất.
  int _hard(List<int> board, List<int> empties) {
    var best = -100;
    final bestMoves = <int>[];
    for (final i in empties) {
      board[i] = 1;
      final score = _isWin(board, 1) ? _winScore(board) : -_negamax(board, 2);
      board[i] = 0;
      if (score > best) {
        best = score;
        bestMoves
          ..clear()
          ..add(i);
      } else if (score == best) {
        bestMoves.add(i);
      }
    }
    return _pick(bestMoves);
  }
}

List<int> _winningCells(List<int> board, List<int> empties, int who) {
  final out = <int>[];
  for (final i in empties) {
    board[i] = who;
    if (_isWin(board, who)) out.add(i);
    board[i] = 0;
  }
  return out;
}

bool _isWin(List<int> board, int who) {
  for (final l in _lines) {
    if (board[l[0]] == who && board[l[1]] == who && board[l[2]] == who) {
      return true;
    }
  }
  return false;
}

/// Thắng sớm được điểm cao hơn (máy không kéo dài ván khi đã thắng chắc).
int _winScore(List<int> board) => 10 - board.where((v) => v != 0).length;

/// Bộ nhớ đệm giá trị thế cờ, dùng chung giữa các lượt (mỗi isolate một bản).
final Map<int, int> _memo = {};

/// Giá trị thế cờ với bên [who] sắp đi (dương = thắng chắc). Chơi hoàn hảo.
int _negamax(List<int> board, int who) {
  var key = who;
  for (final v in board) {
    key = key * 3 + v;
  }
  final hit = _memo[key];
  if (hit != null) return hit;
  final other = who == 1 ? 2 : 1;
  var best = -100;
  var anyEmpty = false;
  for (var i = 0; i < 9; i++) {
    if (board[i] != 0) continue;
    anyEmpty = true;
    board[i] = who;
    final score = _isWin(board, who)
        ? _winScore(board)
        : -_negamax(board, other);
    board[i] = 0;
    if (score > best) best = score;
  }
  final value = anyEmpty ? best : 0;
  _memo[key] = value;
  return value;
}
