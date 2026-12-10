// Phase 3 — AI trên bàn 3×3 (unit test Dart thuần, không cần app).
// Yêu cầu: FR-006 AC2 (Dễ), AC3 (Trung bình), AC4 (Khó, duyệt toàn bộ ván),
// AC5 (máy tính nước đủ nhanh để đi trong 0,8 s), NFR-006 (AI tách khỏi giao
// diện); cam kết của contracts/game-core-api.md §2.
// Điểm bám: test/helpers/ui_hooks_p3.dart (mục "Module ai").

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

const _type = BoardType.classic3x3;

final List<Cell> _allCells = [
  for (var y = 0; y < 3; y++)
    for (var x = 0; x < 3; x++) (x: x, y: y),
];

GameState _play(GameState s, Cell c) => switch (s.play(c)) {
  Accepted(:final next) => next,
  Rejected(:final reason) => throw StateError('nước $c bị từ chối: $reason'),
};

/// Dựng bàn từ danh sách nước `[x, y]`, X đi trước.
GameState _board(List<List<int>> moves) {
  var s = GameState.initial(_type);
  for (final m in moves) {
    s = _play(s, (x: m[0], y: m[1]));
  }
  return s;
}

/// Ván 3×3 vẽ dạng 3 dòng (để báo lỗi dễ đọc).
String _show(GameState s) {
  final b = StringBuffer();
  for (var y = 0; y < 3; y++) {
    for (var x = 0; x < 3; x++) {
      final m = s.cells[(x: x, y: y)];
      b.write(m == null ? '.' : (m == Mark.x ? 'X' : 'O'));
    }
    if (y < 2) b.write('/');
  }
  return b.toString();
}

List<Cell> _empties(GameState s) =>
    _allCells.where((c) => !s.cells.containsKey(c)).toList();

/// Các ô mà [mark] đặt vào thì thắng ngay.
Set<Cell> _winningCells(GameState s, Mark mark) {
  final out = <Cell>{};
  for (final c in _empties(s)) {
    final cells = {...s.cells, c: mark};
    final line = findWinLine(cells, c, 3);
    if (line != null) out.add(c);
  }
  return out;
}

/// Mọi thế cờ 3×3 đạt được từ bàn trống mà ván chưa kết thúc.
List<GameState> _reachableOngoing() {
  final seen = <String>{};
  final out = <GameState>[];
  void visit(GameState s) {
    if (!seen.add(_show(s))) return;
    if (s.result is! Ongoing) return;
    out.add(s);
    for (final c in _empties(s)) {
      visit(_play(s, c));
    }
  }

  visit(GameState.initial(_type));
  return out;
}

final List<GameState> _positions = _reachableOngoing();

/// Mã AC của từng mức (FR-006).
String _ac(Difficulty level) => switch (level) {
  Difficulty.easy => 'AC2',
  Difficulty.medium => 'AC3',
  Difficulty.hard => 'AC4',
};

Cell _choose(Difficulty level, GameState s, int seed) =>
    createAi(_type, level, random: Random(seed)).chooseMove(s);

void main() {
  test('test_FR_006_AC4_du_lieu_duyet_du_4520_the_co_chua_ket_thuc', () {
    // 4520 thế cờ đạt được và chưa kết thúc (kể cả bàn trống).
    expect(_positions.length, 4520);
  });

  group('contracts §2 — cam kết chung của AiPlayer 3×3', () {
    for (final level in Difficulty.values) {
      test(
        'test_FR_006_${_ac(level)}_${level.name}_moi_the_co_tra_o_trong_trong_ban',
        () {
          for (final s in _positions) {
            final c = _choose(level, s, 1);
            expect(
              c.x >= 0 && c.x <= 2 && c.y >= 0 && c.y <= 2,
              isTrue,
              reason: '${_show(s)}: $c ngoài bàn',
            );
            expect(
              s.cells.containsKey(c),
              isFalse,
              reason: '${_show(s)}: $c đã có quân',
            );
          }
        },
      );

      test(
        'test_FR_006_${_ac(level)}_${level.name}_van_da_ket_thuc_thi_StateError',
        () {
          final xWon = _board([
            [0, 0],
            [0, 1],
            [1, 0],
            [1, 1],
            [2, 0],
          ]);
          final draw = _board([
            [0, 0],
            [1, 1],
            [2, 2],
            [0, 2],
            [2, 0],
            [1, 0],
            [1, 2],
            [2, 1],
            [0, 1],
          ]);
          expect(xWon.result, isA<Win>());
          expect(draw.result, isA<Draw>());
          final ai = createAi(_type, level, random: Random(3));
          expect(() => ai.chooseMove(xWon), throwsStateError);
          expect(() => ai.chooseMove(draw), throwsStateError);
        },
      );

      test(
        'test_FR_006_${_ac(level)}_${level.name}_cung_the_co_cung_seed_cung_nuoc',
        () {
          for (final s in _positions.take(400)) {
            for (final seed in [0, 42]) {
              expect(
                _choose(level, s, seed),
                _choose(level, s, seed),
                reason: '${_show(s)} seed $seed',
              );
            }
          }
        },
      );
    }

    test('test_FR_006_AC2_AC3_AC4_moi_muc_khong_sua_the_co_duoc_dua_vao', () {
      final s = _board([
        [1, 1],
        [0, 0],
      ]);
      final before = _show(s);
      final movesBefore = s.moves.length;
      for (final level in Difficulty.values) {
        _choose(level, s, 5);
      }
      expect(_show(s), before);
      expect(s.moves.length, movesBefore);
      expect(s.turn, Mark.x);
    });
  });

  group('FR-006 AC2 — Dễ: chọn ngẫu nhiên một ô trống', () {
    test('test_FR_006_AC2_de_ban_trong_moi_o_deu_duoc_chon_gan_deu', () {
      final counts = <Cell, int>{};
      final empty = GameState.initial(_type);
      for (var seed = 0; seed < 9000; seed++) {
        final c = _choose(Difficulty.easy, empty, seed);
        counts[c] = (counts[c] ?? 0) + 1;
      }
      expect(counts.keys.toSet(), _allCells.toSet());
      for (final c in _allCells) {
        // Kỳ vọng 1000 lần mỗi ô; độ lệch chuẩn ≈ 31.
        expect(counts[c], inInclusiveRange(800, 1200), reason: '$c');
      }
    });

    test('test_FR_006_AC2_de_khong_uu_tien_nuoc_thang_ngay', () {
      // X: (0,0), (1,0); O: (0,1), (1,1). Lượt X, 5 ô trống; (2,0) thắng ngay,
      // (2,1) chặn O. Dễ chọn ngẫu nhiên nên cả nước thắng lẫn nước khác đều
      // xuất hiện, tần suất mỗi ô gần 1/5.
      final s = _board([
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
      ]);
      final empties = _empties(s).toSet();
      expect(empties.length, 5);
      final counts = <Cell, int>{};
      for (var seed = 0; seed < 2000; seed++) {
        final c = _choose(Difficulty.easy, s, seed);
        counts[c] = (counts[c] ?? 0) + 1;
      }
      expect(counts.keys.toSet(), empties);
      for (final c in empties) {
        // Kỳ vọng 400 lần mỗi ô.
        expect(counts[c], inInclusiveRange(280, 520), reason: '$c');
      }
    });

    test('test_FR_006_AC2_de_khong_uu_tien_chan', () {
      // X: (0,0), (1,0), (2,2); O: (1,1), (2,1). Lượt O. X dọa thắng ở (2,0)
      // (O cũng có nước thắng ở (0,1); Dễ không quan tâm cả hai).
      final s = _board([
        [0, 0],
        [1, 1],
        [1, 0],
        [2, 1],
        [2, 2],
      ]);
      expect(s.turn, Mark.o);
      final block = (x: 2, y: 0);
      expect(_winningCells(s, Mark.x), contains(block));
      var blocked = 0;
      const n = 1000;
      for (var seed = 0; seed < n; seed++) {
        if (_choose(Difficulty.easy, s, seed) == block) blocked++;
      }
      // 4 ô trống → kỳ vọng 250 lần chặn.
      expect(blocked, inInclusiveRange(160, 340));
    });

    test('test_FR_006_AC2_de_moi_the_co_moi_o_trong_deu_co_the_duoc_chon', () {
      // Lấy 200 thế cờ trải đều; mỗi thế 200 seed phải phủ hết các ô trống.
      final step = _positions.length ~/ 200;
      for (var i = 0; i < _positions.length; i += step) {
        final s = _positions[i];
        final seen = <Cell>{};
        for (var seed = 0; seed < 200; seed++) {
          seen.add(_choose(Difficulty.easy, s, seed));
        }
        expect(seen, _empties(s).toSet(), reason: _show(s));
      }
    });
  });

  group('FR-006 AC3 — Trung bình: thắng ngay → chặn → ngẫu nhiên', () {
    test('test_FR_006_AC3_trung_binh_moi_the_co_dung_thu_tu_uu_tien', () {
      var withWin = 0, withBlock = 0, free = 0;
      for (final s in _positions) {
        final me = s.turn;
        final win = _winningCells(s, me);
        final block = _winningCells(s, me.other);
        for (final seed in [0, 1, 2]) {
          final c = _choose(Difficulty.medium, s, seed);
          if (win.isNotEmpty) {
            expect(win, contains(c), reason: '${_show(s)}: phải đi nước thắng');
          } else if (block.isNotEmpty) {
            expect(block, contains(c), reason: '${_show(s)}: phải chặn');
          } else {
            expect(_empties(s), contains(c), reason: _show(s));
          }
        }
        if (win.isNotEmpty) {
          withWin++;
        } else if (block.isNotEmpty) {
          withBlock++;
        } else {
          free++;
        }
      }
      // Bộ thế cờ có đủ cả 3 loại.
      expect(withWin, greaterThan(100));
      expect(withBlock, greaterThan(100));
      expect(free, greaterThan(100));
    });

    test(
      'test_FR_006_AC3_trung_binh_thang_duoc_va_phai_chan_thi_chon_thang',
      () {
        // X: (0,0), (1,0), (2,2); O: (0,1), (1,1). Lượt O.
        // O thắng ngay ở (2,1); X dọa thắng ở (2,0).
        final s = _board([
          [0, 0],
          [0, 1],
          [1, 0],
          [1, 1],
          [2, 2],
        ]);
        expect(s.turn, Mark.o);
        expect(_winningCells(s, Mark.o), {(x: 2, y: 1)});
        expect(_winningCells(s, Mark.x), contains((x: 2, y: 0)));
        for (var seed = 0; seed < 50; seed++) {
          expect(_choose(Difficulty.medium, s, seed), (x: 2, y: 1));
        }
      },
    );

    test('test_FR_006_AC3_trung_binh_chan_dung_o_nguoi_sap_thang', () {
      // X: (0,0), (1,1); O: (2,0). Lượt O. X dọa thắng chéo ở (2,2).
      final s = _board([
        [0, 0],
        [2, 0],
        [1, 1],
      ]);
      expect(_winningCells(s, Mark.o), isEmpty);
      expect(_winningCells(s, Mark.x), {(x: 2, y: 2)});
      for (var seed = 0; seed < 50; seed++) {
        expect(_choose(Difficulty.medium, s, seed), (x: 2, y: 2));
      }
    });

    test('test_FR_006_AC3_trung_binh_khi_may_cam_X_cung_dung_uu_tien', () {
      // Máy cầm X (người đi sau). X: (0,0), (2,2); O: (1,1), (0,2).
      // Lượt X. O dọa thắng ở (2,0); X chưa có nước thắng.
      final s = _board([
        [0, 0],
        [1, 1],
        [2, 2],
        [0, 2],
      ]);
      expect(s.turn, Mark.x);
      expect(_winningCells(s, Mark.x), isEmpty);
      expect(_winningCells(s, Mark.o), {(x: 2, y: 0)});
      for (var seed = 0; seed < 50; seed++) {
        expect(_choose(Difficulty.medium, s, seed), (x: 2, y: 0));
      }
    });

    test('test_FR_006_AC3_trung_binh_khong_co_thang_hay_chan_thi_moi_o_trong_deu_co_the_duoc_chon', () {
      var checked = 0;
      for (final s in _positions) {
        if (_winningCells(s, s.turn).isNotEmpty) continue;
        if (_winningCells(s, s.turn.other).isNotEmpty) continue;
        final seen = <Cell>{};
        for (var seed = 0; seed < 300; seed++) {
          seen.add(_choose(Difficulty.medium, s, seed));
        }
        expect(seen, _empties(s).toSet(), reason: _show(s));
        checked++;
      }
      expect(checked, greaterThan(100));
    });

    test('test_FR_006_AC3_trung_binh_khac_kho_X_o_giua_may_co_the_di_canh', () {
      // X ở giữa, lượt O. Không có thắng/chặn → Trung bình chọn ngẫu nhiên,
      // nên có lúc đi ô cạnh (Khó thì không: đi cạnh ở thế này là thua).
      final s = _board([
        [1, 1],
      ]);
      const edges = [(x: 1, y: 0), (x: 0, y: 1), (x: 2, y: 1), (x: 1, y: 2)];
      var edgeCount = 0;
      const n = 800;
      for (var seed = 0; seed < n; seed++) {
        if (edges.contains(_choose(Difficulty.medium, s, seed))) edgeCount++;
      }
      // 4/8 ô trống là cạnh → kỳ vọng 400.
      expect(edgeCount, inInclusiveRange(320, 480));
    });
  });

  group('FR-006 AC4 — Khó: không bao giờ thua (duyệt toàn bộ ván)', () {
    /// Duyệt mọi cách đi của người, máy cầm [aiMark] và đi theo AI Khó.
    /// Trả về (số ván kết thúc, số ván máy thua, ví dụ ván thua đầu tiên).
    (int, int, String?) exhaust(Mark aiMark, int seed) {
      var games = 0, losses = 0;
      String? example;
      // Mỗi nước của máy dùng Random(seed + số nước) nên kết quả lặp lại được.
      void go(GameState s, List<String> path) {
        switch (s.result) {
          case Win(:final winner):
            games++;
            if (winner != aiMark) {
              losses++;
              example ??= '${path.join(' ')} → ${_show(s)}';
            }
            return;
          case Draw():
            games++;
            return;
          case Ongoing():
        }
        if (s.turn == aiMark) {
          final ai = createAi(
            _type,
            Difficulty.hard,
            random: Random(seed * 31 + s.moves.length),
          );
          final c = ai.chooseMove(s);
          go(_play(s, c), [...path, 'máy(${c.x},${c.y})']);
        } else {
          for (final c in _empties(s)) {
            go(_play(s, c), [...path, 'người(${c.x},${c.y})']);
          }
        }
      }

      go(GameState.initial(_type), const []);
      return (games, losses, example);
    }

    for (final seed in [0, 1, 2]) {
      test('test_FR_006_AC4_kho_may_di_truoc_X_khong_thua_seed_$seed', () {
        final (games, losses, example) = exhaust(Mark.x, seed);
        expect(games, greaterThan(0));
        expect(losses, 0, reason: 'máy thua: $example');
      });

      test('test_FR_006_AC4_kho_may_di_sau_O_khong_thua_seed_$seed', () {
        final (games, losses, example) = exhaust(Mark.o, seed);
        // Người cầm X có 9 nước đầu → ít nhất 9 nhánh ván.
        expect(games, greaterThanOrEqualTo(9));
        expect(losses, 0, reason: 'máy thua: $example');
      });
    }

    test('test_FR_006_AC4_kho_moi_the_co_con_giu_duoc_hoa_thi_khong_di_nuoc_thua', () {
      // Với mọi thế cờ đạt được (kể cả thế máy chỉ gặp khi đối thủ đi trước
      // các nước lạ), nếu bên có lượt còn giữ được ít nhất hòa thì sau nước
      // của Khó vẫn giữ được ít nhất hòa.
      final memo = <String, int>{};
      // Giá trị với bên có lượt: 1 thắng, 0 hòa, -1 thua (chơi hoàn hảo).
      int value(GameState s) {
        final key = _show(s);
        final hit = memo[key];
        if (hit != null) return hit;
        int v;
        switch (s.result) {
          case Win():
            v = -1; // bên vừa đi đã thắng → bên có lượt thua.
          case Draw():
            v = 0;
          case Ongoing():
            v = -2;
            for (final c in _empties(s)) {
              final child = -value(_play(s, c));
              if (child > v) v = child;
            }
        }
        memo[key] = v;
        return v;
      }

      var checked = 0;
      for (final s in _positions) {
        final best = value(s);
        // Thế đã thua chắc: Khó không bao giờ tự đi vào, bỏ qua.
        if (best < 0) continue;
        final c = _choose(Difficulty.hard, s, 9);
        final after = -value(_play(s, c));
        expect(
          after,
          greaterThanOrEqualTo(0),
          reason:
              '${_show(s)}: Khó đi (${c.x},${c.y}) từ thế hòa/thắng thành thua',
        );
        checked++;
      }
      expect(checked, greaterThan(3000));
    });

    test('test_FR_006_AC4_kho_dau_voi_kho_luon_hoa', () {
      for (final seed in [0, 1, 2, 3, 4]) {
        var s = GameState.initial(_type);
        while (s.result is Ongoing) {
          s = _play(s, _choose(Difficulty.hard, s, seed + s.moves.length));
        }
        expect(s.result, isA<Draw>(), reason: 'seed $seed: ${_show(s)}');
      }
    });

    test('test_FR_006_AC4_kho_khong_thua_truoc_de_va_trung_binh', () {
      for (final opp in [Difficulty.easy, Difficulty.medium]) {
        for (final hardMark in Mark.values) {
          for (var seed = 0; seed < 100; seed++) {
            var s = GameState.initial(_type);
            while (s.result is Ongoing) {
              final level = s.turn == hardMark ? Difficulty.hard : opp;
              s = _play(s, _choose(level, s, seed * 13 + s.moves.length));
            }
            final r = s.result;
            if (r is Win) {
              expect(
                r.winner,
                hardMark,
                reason:
                    'Khó ($hardMark) thua ${opp.name}, seed $seed: ${_show(s)}',
              );
            }
          }
        }
      }
    });
  });

  group('FR-006 AC5 — máy tính nước đủ nhanh', () {
    test('test_FR_006_AC5_kho_ban_trong_lan_dau_tinh_duoi_300ms', () {
      // Máy phải đặt quân trong 0,8 s kể cả thời gian tính; thế khó nhất
      // của 3×3 là bàn trống ở mức Khó, gọi lần đầu (chưa có bộ nhớ đệm).
      final sw = Stopwatch()..start();
      final c = _choose(Difficulty.hard, GameState.initial(_type), 0);
      sw.stop();
      expect(_allCells, contains(c));
      expect(sw.elapsedMilliseconds, lessThan(300));
    });

    test('test_FR_006_AC5_moi_muc_moi_the_co_tinh_duoi_100ms', () {
      for (final level in Difficulty.values) {
        // Làm nóng.
        _choose(level, GameState.initial(_type), 0);
        var worst = 0;
        for (final s in _positions) {
          final sw = Stopwatch()..start();
          _choose(level, s, 0);
          sw.stop();
          if (sw.elapsedMilliseconds > worst) worst = sw.elapsedMilliseconds;
        }
        expect(worst, lessThan(100), reason: level.name);
      }
    });
  });

  group('NFR-006 — AI tách khỏi giao diện', () {
    test('test_NFR_006_ai_chay_khong_can_Flutter_binding', () {
      // test() thường, không testWidgets, không khởi tạo binding.
      final ai = createAi(_type, Difficulty.medium, random: Random(1));
      final s = _board([
        [0, 0],
        [1, 1],
        [1, 0],
      ]);
      // Lượt O, X dọa thắng ở (2,0) → Trung bình chặn.
      expect(ai.chooseMove(s), (x: 2, y: 0));
    });

    test('test_NFR_006_ai_khong_import_flutter_hay_module_ngoai_game_core', () {
      final dir = Directory('lib/modules/ai');
      final files = dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList();
      expect(files, isNotEmpty);
      final bad = RegExp(
        r'''^\s*(import|export)\s+['"](package:flutter|dart:ui|dart:io|package:flutter_riverpod|package:supabase_flutter|package:shared_preferences|package:audioplayers|package:material_ui|package:tic_tac_toe/(?!modules/(ai|game_core)/))''',
        multiLine: true,
      );
      for (final f in files) {
        expect(
          bad.hasMatch(f.readAsStringSync()),
          isFalse,
          reason: '${f.path} import Flutter/package UI/module khác game_core',
        );
      }
    });
  });
}
