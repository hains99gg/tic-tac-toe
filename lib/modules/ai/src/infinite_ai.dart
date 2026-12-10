// AI bàn vô hạn (T-407 – T-413, plan §3.5, contracts/game-core-api.md).
//
// - Ứng viên: ô trống cách quân ≤ 2 ô; bàn trống → (0,0); có nước thắng ngay
//   thì luôn đi (FR-007 AC2, AC8).
// - Dễ: ngẫu nhiên ô trống cách quân ≤ 1 ô; đối thủ sắp có 5 thì chặn nếu
//   `random.nextBool()` (FR-007 AC3).
// - Trung bình: luôn chặn 4 liền hoặc ba thoáng (không tính ba gãy), còn lại
//   nước điểm cao nhất, nhìn 1 nước (FR-007 AC4).
// - Khó: negamax alpha-beta, giữ 10 ứng viên tốt nhất mỗi tầng; `AiLimits.depth`
//   chạy đúng độ sâu, `AiLimits.time` thì iterative deepening tới hết giờ
//   (FR-007 AC5, AC6).

import 'dart:math';

import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'ai_player.dart';

const List<(int, int)> _dirs = [(1, 0), (0, 1), (1, 1), (1, -1)];

/// Điểm một đoạn 5 ô theo số quân cùng bên trong đoạn (0…5).
const List<int> _w = [0, 1, 10, 100, 1000, 100000];
const int _win = 1 << 40;

int _key(int x, int y) => (x + 20000) * 65536 + (y + 20000);

final class InfiniteAi implements AiPlayer {
  InfiniteAi(this.level, this._random, this.limits);

  final Difficulty level;
  final Random _random;
  final AiLimits limits;

  late Map<int, int> _b; // 1 = bên có lượt ở gốc, 2 = đối thủ
  DateTime? _deadline;
  bool _aborted = false;

  @override
  Cell chooseMove(GameState state) {
    if (state.result is! Ongoing) throw StateError('Ván đã kết thúc');
    if (state.cells.isEmpty) return (x: 0, y: 0);
    _b = {
      for (final e in state.cells.entries)
        _key(e.key.x, e.key.y): e.value == state.turn ? 1 : 2,
    };
    final me = 1, opp = 2;
    final cands = _cands(2);
    final myWins = cands.where((c) => _makesFive(c, me)).toList();
    if (myWins.isNotEmpty) return _pick(myWins);
    final oppWins = cands.where((c) => _makesFive(c, opp)).toList();
    switch (level) {
      case Difficulty.easy:
        if (oppWins.isNotEmpty && _random.nextBool()) return _pick(oppWins);
        return _pick(_cands(1));
      case Difficulty.medium:
        if (oppWins.isNotEmpty) return _best(oppWins, me);
        final threes = _openThreeBlocks(opp);
        if (threes.isNotEmpty) return _best(threes.toList(), me);
        return _best(cands, me);
      case Difficulty.hard:
        if (oppWins.isNotEmpty) return _best(oppWins, me);
        return _search(me);
    }
  }

  Cell _pick(List<Cell> l) => l[_random.nextInt(l.length)];

  int? _at(int x, int y) => _b[_key(x, y)];

  List<Cell> _cands(int d) {
    final out = <Cell>{};
    for (final k in _b.keys) {
      final x = k ~/ 65536 - 20000, y = k % 65536 - 20000;
      for (var dy = -d; dy <= d; dy++) {
        for (var dx = -d; dx <= d; dx++) {
          final c = (x: x + dx, y: y + dy);
          if (_at(c.x, c.y) == null && isInBounds(BoardType.infinite, c)) {
            out.add(c);
          }
        }
      }
    }
    final l = out.toList()..sort((a, b) => a.x != b.x ? a.x - b.x : a.y - b.y);
    return l;
  }

  bool _makesFive(Cell c, int p) {
    for (final (dx, dy) in _dirs) {
      var n = 1;
      for (final s in const [1, -1]) {
        var k = 1;
        while (_at(c.x + s * k * dx, c.y + s * k * dy) == p) {
          n++;
          k++;
        }
      }
      if (n >= 5) return true;
    }
    return false;
  }

  Set<Cell> _openThreeBlocks(int p) {
    final out = <Cell>{};
    for (final k in _b.keys) {
      if (_b[k] != p) continue;
      final x = k ~/ 65536 - 20000, y = k % 65536 - 20000;
      for (final (dx, dy) in _dirs) {
        if (_at(x - dx, y - dy) == p) continue; // chỉ xét từ đầu dãy
        var n = 1;
        while (_at(x + n * dx, y + n * dy) == p) {
          n++;
        }
        if (n != 3) continue;
        final a = (x: x - dx, y: y - dy), b = (x: x + 3 * dx, y: y + 3 * dy);
        if (_at(a.x, a.y) == null && _at(b.x, b.y) == null) {
          out
            ..add(a)
            ..add(b);
        }
      }
    }
    return out;
  }

  /// Điểm của ô: tấn công + phòng thủ, qua các cửa sổ 5 ô.
  int _cellScore(Cell c, int me) {
    final opp = 3 - me;
    var s = 0;
    for (final (dx, dy) in _dirs) {
      for (var off = -4; off <= 0; off++) {
        var mine = 0, theirs = 0;
        for (var i = 0; i < 5; i++) {
          final x = c.x + (off + i) * dx, y = c.y + (off + i) * dy;
          if (x == c.x && y == c.y) continue;
          final v = _at(x, y);
          if (v == me) mine++;
          if (v == opp) theirs++;
        }
        if (theirs == 0) s += _w[mine + 1];
        if (mine == 0) s += (_w[theirs + 1] * 9) ~/ 10;
      }
    }
    return s;
  }

  Cell _best(List<Cell> cands, int me) {
    var best = <Cell>[];
    var bestScore = -1;
    for (final c in cands) {
      final s = _cellScore(c, me);
      if (s > bestScore) {
        bestScore = s;
        best = [c];
      } else if (s == bestScore) {
        best.add(c);
      }
    }
    return _pick(best);
  }

  // ---- Khó: negamax alpha-beta ----

  int _evalBoard(int toMove) {
    var s = 0;
    final seen = <int>{};
    for (final k in _b.keys) {
      final x = k ~/ 65536 - 20000, y = k % 65536 - 20000;
      for (var di = 0; di < 4; di++) {
        final (dx, dy) = _dirs[di];
        for (var off = -4; off <= 0; off++) {
          final sx = x + off * dx, sy = y + off * dy;
          final wk = _key(sx, sy) * 4 + di;
          if (!seen.add(wk)) continue;
          var a = 0, b = 0;
          for (var i = 0; i < 5; i++) {
            final v = _at(sx + i * dx, sy + i * dy);
            if (v == toMove) a++;
            if (v == 3 - toMove) b++;
          }
          if (b == 0) s += _w[a];
          if (a == 0) s -= _w[b];
        }
      }
    }
    return s;
  }

  List<Cell> _ordered(int p) {
    final cs = _cands(1);
    final scored = [for (final c in cs) (c, _cellScore(c, p))];
    scored.sort((a, b) => b.$2 - a.$2);
    return [for (final e in scored.take(10)) e.$1];
  }

  int _negamax(int p, int depth, int alpha, int beta) {
    if (_deadline != null && DateTime.now().isAfter(_deadline!)) {
      _aborted = true;
      return 0;
    }
    final cs = _cands(1);
    for (final c in cs) {
      if (_makesFive(c, p)) return _win;
    }
    if (depth == 0) return _evalBoard(p);
    final forced = [
      for (final c in cs)
        if (_makesFive(c, 3 - p)) c,
    ];
    final moves = forced.isNotEmpty ? [forced.first] : _ordered(p);
    var best = -_win * 2;
    for (final c in moves) {
      _b[_key(c.x, c.y)] = p;
      final v = -_negamax(3 - p, depth - 1, -beta, -alpha);
      _b.remove(_key(c.x, c.y));
      if (_aborted) return 0;
      if (v > best) best = v;
      if (best > alpha) alpha = best;
      if (alpha >= beta) break;
    }
    return best;
  }

  Cell _rootSearch(int me, int depth) {
    final moves = _ordered(me)..shuffle(_random);
    moves.sort((a, b) => _cellScore(b, me) - _cellScore(a, me));
    Cell best = moves.first;
    var alpha = -_win * 2;
    for (final c in moves) {
      _b[_key(c.x, c.y)] = me;
      final v = -_negamax(3 - me, depth - 1, -_win * 2, -alpha);
      _b.remove(_key(c.x, c.y));
      if (_aborted) break;
      if (v > alpha) {
        alpha = v;
        best = c;
      }
    }
    return best;
  }

  Cell _search(int me) {
    final plies = limits.plies;
    if (plies != null) return _rootSearch(me, plies);
    final budget = limits.budget ?? const Duration(milliseconds: 1000);
    _deadline = DateTime.now().add(budget);
    _aborted = false;
    var best = _best(_cands(2), me);
    for (var d = 1; d <= 12; d++) {
      final m = _rootSearch(me, d);
      if (_aborted) break;
      best = m;
    }
    return best;
  }
}
