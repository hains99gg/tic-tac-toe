// Phase 4 — AI bàn vô hạn (Dart thuần, không cần app).
// Yêu cầu: FR-007 AC2 (mọi mức đi nước thắng ngay), AC3 (Dễ: ô cách quân gần
// nhất ≤ 1, chặn 4 liền 35–65% trong 200 lần), AC4 (Trung bình: luôn chặn 4
// liền và "ba thoáng", không tính "ba gãy"), AC5 (Khó: ≥ 90% thế cờ mẫu,
// thắng Trung bình ≥ 80% trong 50 ván, độ sâu cố định), AC6 (Khó với giới hạn
// thời gian thật trả nước ≤ 1,5 s), AC7 (không cần mạng), AC8 (bàn trống →
// (0,0)); NFR-006 (AI chạy độc lập không cần app).
// API: contracts/game-core-api.md §2. Fixture: test/fixtures/ai_config.json,
// test/fixtures/infinite_puzzles.json (contracts/test-fixtures.md §2, §4).

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

const BoardType inf = BoardType.infinite;

Cell cell(int x, int y) => (x: x, y: y);

final Map<String, dynamic> aiConfig = jsonDecode(
  File('test/fixtures/ai_config.json').readAsStringSync(),
) as Map<String, dynamic>;

int get hardDepth => aiConfig['hard_test_depth'] as int;
int get seed => aiConfig['seed'] as int;

/// AI bàn vô hạn ở [level]. Mức Khó chạy ở độ sâu cố định của `ai_config`
/// (contracts §2), trừ khi truyền [limits].
AiPlayer ai(Difficulty level, int s, {AiLimits? limits}) => createAi(
  inf,
  level,
  random: Random(s),
  limits:
      limits ??
      (level == Difficulty.hard
          ? AiLimits.depth(hardDepth)
          : const AiLimits.time(Duration(milliseconds: 1000))),
);

/// Dựng thế cờ có quân X ở [xs], O ở [os], đến lượt [toMove]. Thứ tự đặt:
/// xen kẽ X, O (X trước). Số quân phải khớp lượt.
GameState position(List<List<int>> xs, List<List<int>> os, Mark toMove) {
  if (toMove == Mark.x) {
    expect(xs.length, os.length, reason: 'lượt X: số quân X phải bằng O');
  } else {
    expect(xs.length, os.length + 1, reason: 'lượt O: X hơn O 1 quân');
  }
  var s = GameState.initial(inf);
  for (var i = 0; i < xs.length || i < os.length; i++) {
    for (final list in [xs, os]) {
      if (i < list.length) {
        final out = s.play(cell(list[i][0], list[i][1]));
        expect(out, isA<Accepted>(), reason: 'dựng thế cờ: ${list[i]}');
        s = (out as Accepted).next;
      }
    }
  }
  expect(s.result, isA<Ongoing>(), reason: 'thế cờ phải đang chơi');
  expect(s.turn, toMove);
  return s;
}

/// Khoảng cách tới quân gần nhất (Chebyshev: 8 ô quanh = 1).
int distanceToNearest(GameState s, Cell c) => s.cells.keys
    .map((p) => max((p.x - c.x).abs(), (p.y - c.y).abs()))
    .reduce(min);

void expectLegal(GameState s, Cell c) {
  expect(s.cells.containsKey(c), isFalse, reason: '$c đã có quân');
  expect(isInBounds(inf, c), isTrue, reason: '$c ngoài biên');
}

const levels = Difficulty.values;
const seeds = [1, 2, 3, 42, 20261208];

// --- Thế cờ dùng nhiều lần (máy là O khi lượt O) ---------------------------

/// X có 4 liền ngang (0..3, 0), đầu trái bị O chặn ở (-1,0); chặn duy nhất
/// tại (4,0). O rải rác, không có đe doạ.
GameState xBlockedFour() => position(
  [
    [0, 0],
    [1, 0],
    [2, 0],
    [3, 0],
    [6, 6],
  ],
  [
    [-1, 0],
    [3, -4],
    [-4, 4],
    [7, -2],
  ],
  Mark.o,
);

/// X có 4 liền dọc mở 2 đầu (0, 0..3); chặn tại (0,-1) hoặc (0,4).
GameState xOpenFour() => position(
  [
    [0, 0],
    [0, 1],
    [0, 2],
    [0, 3],
    [6, 6],
  ],
  [
    [3, -4],
    [-4, 4],
    [7, -2],
    [-6, -1],
  ],
  Mark.o,
);

void main() {
  group('FR-007 AC8 — bàn trống, máy đi (0,0)', () {
    for (final level in levels) {
      test('test_FR_007_AC8_ban_trong_muc_${level.name}_di_0_0', () {
        for (final s in seeds) {
          expect(
            ai(level, s).chooseMove(GameState.initial(inf)),
            cell(0, 0),
            reason: 'seed $s',
          );
        }
      });
    }

    test('test_FR_007_AC8_kho_gioi_han_thoi_gian_ban_trong_van_0_0', () {
      final a = ai(
        Difficulty.hard,
        seed,
        limits: const AiLimits.time(Duration(milliseconds: 1000)),
      );
      expect(a.chooseMove(GameState.initial(inf)), cell(0, 0));
    });
  });

  group('FR-007 AC2 — mọi mức: có nước thắng ngay thì đi', () {
    // (tên, thế cờ, các ô thắng)
    final cases = <(String, GameState Function(), List<Cell>)>[
      (
        'O_bon_mo_ngang',
        () => position(
          [
            [0, 1],
            [1, 1],
            [5, 5],
            [6, -3],
            [-5, 4],
          ],
          [
            [0, 0],
            [1, 0],
            [2, 0],
            [3, 0],
          ],
          Mark.o,
        ),
        [cell(-1, 0), cell(4, 0)],
      ),
      (
        'O_bon_bi_chan_doc',
        () => position(
          [
            [0, -1],
            [2, 2],
            [3, 3],
            [-2, 4],
            [5, 0],
          ],
          [
            [0, 0],
            [0, 1],
            [0, 2],
            [0, 3],
          ],
          Mark.o,
        ),
        [cell(0, 4)],
      ),
      (
        'O_bon_gay_cheo_chinh',
        () => position(
          [
            [5, 5],
            [-1, -1],
            [2, 0],
            [0, 3],
            [6, 1],
          ],
          [
            [0, 0],
            [1, 1],
            [3, 3],
            [4, 4],
          ],
          Mark.o,
        ),
        [cell(2, 2)],
      ),
      (
        'O_bon_cheo_phu_thang_truoc_khi_chan',
        // X cũng có 4 mở ở hàng y = 2, nhưng thắng ngay quan trọng hơn chặn.
        () => position(
          [
            [0, 2],
            [1, 2],
            [2, 2],
            [3, 2],
            [4, -4],
          ],
          [
            [0, 0],
            [1, -1],
            [2, -2],
            [3, -3],
          ],
          Mark.o,
        ),
        [cell(-1, 1)],
      ),
      (
        'X_bon_gay_ngang',
        () => position(
          [
            [0, 0],
            [1, 0],
            [3, 0],
            [4, 0],
          ],
          [
            [2, 1],
            [5, 1],
            [-1, 0],
            [2, -1],
          ],
          Mark.x,
        ),
        [cell(2, 0)],
      ),
      (
        'X_bon_thanh_6_quan',
        // X X X X _ X: ô trống thành 6 quân liền, vẫn là thắng.
        () => position(
          [
            [0, 0],
            [1, 0],
            [2, 0],
            [3, 0],
            [5, 0],
          ],
          [
            [-1, 0],
            [0, 1],
            [1, 1],
            [2, 1],
            [9, 9],
          ],
          Mark.x,
        ),
        [cell(4, 0)],
      ),
    ];

    for (final level in levels) {
      for (final (name, build, winning) in cases) {
        test('test_FR_007_AC2_${level.name}_$name', () {
          final s = build();
          for (final sd in seeds) {
            final c = ai(level, sd).chooseMove(s);
            expect(winning, contains(c), reason: 'seed $sd chọn $c');
            final next = (s.play(c) as Accepted).next;
            expect((next.result as Win).winner, s.turn);
          }
        });
      }
    }
  });

  group('FR-007 AC3 — mức Dễ', () {
    test('test_FR_007_AC3_de_luon_di_o_cach_quan_gan_nhat_toi_da_1', () {
      // Thế cờ không có thắng ngay, không có 4 liền.
      final s = position(
        [
          [0, 0],
          [2, 1],
          [-3, 4],
        ],
        [
          [1, 1],
          [5, -2],
        ],
        Mark.o,
      );
      final picks = <Cell>{};
      for (var sd = 0; sd < 100; sd++) {
        final c = ai(Difficulty.easy, sd).chooseMove(s);
        expectLegal(s, c);
        expect(distanceToNearest(s, c), 1, reason: 'seed $sd chọn $c');
        picks.add(c);
      }
      // Ngẫu nhiên thật sự: 100 seed phải cho nhiều ô khác nhau.
      expect(
        picks.length,
        greaterThanOrEqualTo(10),
        reason: 'ô đã chọn: $picks',
      );
    });

    test('test_FR_007_AC3_de_1_quan_tren_ban_di_1_trong_8_o_quanh', () {
      final s = position(
        [
          [7, -3],
        ],
        [],
        Mark.o,
      );
      final picks = <Cell>{};
      for (var sd = 0; sd < 200; sd++) {
        final c = ai(Difficulty.easy, sd).chooseMove(s);
        expect(distanceToNearest(s, c), 1, reason: 'seed $sd chọn $c');
        picks.add(c);
      }
      expect(picks.length, 8, reason: 'cả 8 ô quanh đều phải có thể được chọn');
    });

    test('test_FR_007_AC3_de_khong_dung_uu_tien_chan_ba_thoang', () {
      // X có ba thoáng; Dễ không bắt buộc chặn → 100 seed phải có nước không
      // chặn (Trung bình thì luôn chặn, xem AC4).
      final s = position(
        [
          [0, 0],
          [1, 0],
          [2, 0],
        ],
        [
          [0, 3],
          [5, 5],
        ],
        Mark.o,
      );
      final blocks = {cell(-1, 0), cell(3, 0)};
      var notBlock = 0;
      for (var sd = 0; sd < 100; sd++) {
        final c = ai(Difficulty.easy, sd).chooseMove(s);
        expect(distanceToNearest(s, c), 1);
        if (!blocks.contains(c)) notBlock++;
      }
      expect(notBlock, greaterThan(30));
    });

    double blockRate(GameState s, Set<Cell> blocks) {
      final runs = aiConfig['easy_block_runs'] as int;
      final a = ai(Difficulty.easy, seed);
      var blocked = 0;
      for (var i = 0; i < runs; i++) {
        final c = a.chooseMove(s);
        expectLegal(s, c);
        expect(distanceToNearest(s, c), 1, reason: 'lần $i chọn $c');
        if (blocks.contains(c)) blocked++;
      }
      return blocked / runs;
    }

    test('test_FR_007_AC3_ai_config_dung_200_lan_khoang_35_65', () {
      expect(aiConfig['easy_block_runs'], 200);
      expect(aiConfig['easy_block_range'], [0.35, 0.65]);
      expect(aiConfig['seed'], isA<int>());
    });

    test('test_FR_007_AC3_de_nguoi_co_4_lien_bi_chan_1_dau_chan_35_65', () {
      final range = (aiConfig['easy_block_range'] as List).cast<num>();
      final rate = blockRate(xBlockedFour(), {cell(4, 0)});
      expect(rate, inInclusiveRange(range[0], range[1]), reason: 'tỉ lệ $rate');
    });

    test('test_FR_007_AC3_de_nguoi_co_4_lien_mo_2_dau_chan_35_65', () {
      final range = (aiConfig['easy_block_range'] as List).cast<num>();
      final rate = blockRate(xOpenFour(), {cell(0, -1), cell(0, 4)});
      expect(rate, inInclusiveRange(range[0], range[1]), reason: 'tỉ lệ $rate');
    });

    test('test_FR_007_AC3_de_cung_seed_cung_ket_qua', () {
      final s = xBlockedFour();
      final a = [for (var i = 0; i < 20; i++) ai(Difficulty.easy, 99)];
      final first = a.first.chooseMove(s);
      for (final x in a) {
        expect(x.chooseMove(s), first);
      }
    });
  });

  group('FR-007 AC4 — mức Trung bình', () {
    AiPlayer medium(int s) => ai(Difficulty.medium, s);

    void expectAlwaysIn(GameState s, Set<Cell> accept, String why) {
      for (final sd in seeds) {
        final c = medium(sd).chooseMove(s);
        expect(accept, contains(c), reason: '$why — seed $sd chọn $c');
      }
    }

    test('test_FR_007_AC4_trung_binh_chan_4_lien_bi_chan_1_dau', () {
      expectAlwaysIn(xBlockedFour(), {cell(4, 0)}, 'chặn 4 liền');
    });

    test('test_FR_007_AC4_trung_binh_chan_4_lien_mo_2_dau_o_1_dau', () {
      expectAlwaysIn(xOpenFour(), {cell(0, -1), cell(0, 4)}, 'chặn 4 mở');
    });

    test('test_FR_007_AC4_trung_binh_chan_4_gay_X_X_trong_X_X', () {
      final s = position(
        [
          [0, 0],
          [1, -1],
          [3, -3],
          [4, -4],
          [-6, -6],
        ],
        [
          [-1, 1],
          [5, 5],
          [-5, 3],
          [6, 2],
        ],
        Mark.o,
      );
      expectAlwaysIn(s, {cell(2, -2)}, 'chặn 4 gãy chéo phụ');
    });

    // Ba thoáng 4 hướng: X ở 3 ô liền, 2 đầu trống.
    for (final (dx, dy, name) in [
      (1, 0, 'ngang'),
      (0, 1, 'doc'),
      (1, 1, 'cheo_chinh'),
      (1, -1, 'cheo_phu'),
    ]) {
      test('test_FR_007_AC4_trung_binh_chan_ba_thoang_$name', () {
        final s = position(
          [
            [0, 0],
            [dx, dy],
            [2 * dx, 2 * dy],
          ],
          [
            [8, -8],
            [-8, 8],
          ],
          Mark.o,
        );
        expectAlwaysIn(s, {cell(-dx, -dy), cell(3 * dx, 3 * dy)}, 'ba thoáng');
      });
    }

    test(
      'test_FR_007_AC4_trung_binh_ba_thoang_bi_chan_xa_van_la_ba_thoang',
      () {
        // O _ X X X _ : 2 ô sát 2 đầu trống → vẫn là ba thoáng, phải chặn.
        final s = position(
          [
            [0, 0],
            [1, 0],
            [2, 0],
          ],
          [
            [-2, 0],
            [8, 8],
          ],
          Mark.o,
        );
        expectAlwaysIn(s, {cell(-1, 0), cell(3, 0)}, 'ba thoáng');
      },
    );

    test(
      'test_FR_007_AC4_trung_binh_chan_ba_thoang_truoc_ca_khi_tu_tao_duoc_bon',
      () {
        // Máy O có ba thoáng của mình (hàng y = 5) nhưng spec: "luôn chặn" ba
        // thoáng của người chơi (khi không thắng ngay được).
        final s = position(
          [
            [0, 0],
            [1, 0],
            [2, 0],
            [9, -9],
          ],
          [
            [0, 5],
            [1, 5],
            [2, 5],
          ],
          Mark.o,
        );
        expectAlwaysIn(s, {cell(-1, 0), cell(3, 0)}, 'phải chặn ba thoáng');
      },
    );

    test('test_FR_007_AC4_trung_binh_co_4_lien_va_ba_thoang_thi_chan_4', () {
      final s = position(
        [
          [0, 0],
          [1, 0],
          [2, 0],
          [3, 0],
          [0, 4],
          [1, 4],
          [2, 4],
        ],
        [
          [-1, 0],
          [9, 9],
          [-9, 9],
          [9, -9],
          [-9, -9],
          [12, 0],
        ],
        Mark.o,
      );
      expectAlwaysIn(s, {cell(4, 0)}, '4 liền phải chặn trước');
    });

    test('test_FR_007_AC4_trung_binh_ba_gay_khong_bat_buoc_chan', () {
      // X có "ba gãy" X·XX (không phải ba thoáng). Máy O có ba thoáng của
      // mình → nước điểm cao nhất là tạo 4 mở (thắng chắc), không phải chặn.
      final s = position(
        [
          [0, 0],
          [2, 0],
          [3, 0],
          [9, -9],
        ],
        [
          [0, 5],
          [1, 5],
          [2, 5],
        ],
        Mark.o,
      );
      expectAlwaysIn(s, {
        cell(-1, 5),
        cell(3, 5),
      }, 'ba gãy không bắt buộc chặn');
    });

    test('test_FR_007_AC4_trung_binh_ba_bi_chan_1_dau_khong_bat_buoc_chan', () {
      // O X X X _ : một đầu bị chặn → không phải ba thoáng. Máy O có ba
      // thoáng của mình → tạo 4 mở thay vì bị ép chặn.
      final s2 = position(
        [
          [0, 0],
          [1, 0],
          [2, 0],
          [9, -9],
          [-9, 9],
        ],
        [
          [-1, 0],
          [0, 5],
          [1, 5],
          [2, 5],
        ],
        Mark.o,
      );
      expectAlwaysIn(s2, {cell(-1, 5), cell(3, 5)}, 'ba bị chặn 1 đầu');
    });

    test('test_FR_007_AC4_trung_binh_khong_co_de_doa_thi_tu_tao_bon_mo', () {
      // Nhìn 1 nước: máy có ba thoáng, người không có gì → tạo 4 mở.
      final s = position(
        [
          [0, 0],
          [5, -5],
          [-6, 3],
          [7, 7],
        ],
        [
          [0, 3],
          [1, 3],
          [2, 3],
        ],
        Mark.o,
      );
      expectAlwaysIn(s, {cell(-1, 3), cell(3, 3)}, 'tạo 4 mở');
    });

    test('test_FR_007_AC4_trung_binh_nuoc_hop_le_va_gan_quan', () {
      final s = position(
        [
          [0, 0],
          [1, 1],
        ],
        [
          [1, 0],
        ],
        Mark.o,
      );
      for (final sd in seeds) {
        final c = medium(sd).chooseMove(s);
        expectLegal(s, c);
        expect(distanceToNearest(s, c), lessThanOrEqualTo(2));
      }
    });
  });

  group('FR-007 AC5 — mức Khó (độ sâu cố định)', () {
    final puzzles = (jsonDecode(
      File('test/fixtures/infinite_puzzles.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();

    GameState puzzleState(Map<String, dynamic> p) {
      var s = GameState.initial(inf);
      for (final m in (p['moves'] as List).cast<List>()) {
        s = (s.play(cell(m[0] as int, m[1] as int)) as Accepted).next;
      }
      return s;
    }

    Set<Cell> accept(Map<String, dynamic> p) => {
      for (final a in (p['accept'] as List).cast<List>())
        cell(a[0] as int, a[1] as int),
    };

    test('test_FR_007_AC5_bo_the_co_du_20_va_hop_le', () {
      expect(puzzles.length, greaterThanOrEqualTo(20));
      expect(puzzles.map((p) => p['id']).toSet().length, puzzles.length);
      final kinds = puzzles.map((p) => p['kind']).toSet();
      expect(
        kinds,
        containsAll(['win_in_1', 'win_in_2', 'win_in_3', 'must_block']),
      );
      for (final p in puzzles) {
        final s = puzzleState(p);
        expect(s.result, isA<Ongoing>(), reason: p['id'] as String);
        expect(
          s.turn.name.toUpperCase(),
          p['to_move'],
          reason: '${p['id']}: lượt',
        );
        for (final c in accept(p)) {
          expectLegal(s, c);
        }
        expect(accept(p), isNotEmpty);
      }
    });

    test('test_FR_007_AC5_the_thang_1_nuoc_accept_dung_moi_o_thang', () {
      for (final p in puzzles.where((p) => p['kind'] == 'win_in_1')) {
        final s = puzzleState(p);
        final wins = <Cell>{};
        for (final c in _near(s)) {
          final out = s.play(c);
          if (out is Accepted && out.next.result is Win) wins.add(c);
        }
        expect(accept(p), wins, reason: p['id'] as String);
      }
    });

    test('test_FR_007_AC5_the_chan_4_accept_dung_moi_o_chan', () {
      // must_block mà đối thủ có ô thắng ngay: accept = đúng các ô đó.
      for (final p in puzzles.where((p) => p['kind'] == 'must_block')) {
        final s = puzzleState(p);
        final oppWins = <Cell>{};
        for (final c in _near(s)) {
          final cells = Map<Cell, Mark>.of(s.cells)..[c] = s.turn.other;
          if (findWinLine(cells, c, 5) != null) oppWins.add(c);
        }
        if (oppWins.isNotEmpty) {
          expect(accept(p), oppWins, reason: p['id'] as String);
        }
      }
    });

    test('test_FR_007_AC5_kho_giai_dung_it_nhat_90_phan_tram_the_co', () {
      var solved = 0;
      final failed = <String>[];
      for (final p in puzzles) {
        final s = puzzleState(p);
        final c = ai(Difficulty.hard, seed).chooseMove(s);
        expectLegal(s, c);
        if (accept(p).contains(c)) {
          solved++;
        } else {
          failed.add('${p['id']} → $c');
        }
      }
      final rate = solved / puzzles.length;
      expect(
        rate,
        greaterThanOrEqualTo(0.9),
        reason: 'giải $solved/${puzzles.length}; sai: $failed',
      );
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('test_FR_007_AC5_kho_cung_seed_cung_do_sau_cung_nuoc', () {
      final p = puzzles.firstWhere((p) => p['kind'] == 'win_in_3');
      final s = puzzleState(p);
      final a = ai(Difficulty.hard, 5).chooseMove(s);
      final b = ai(Difficulty.hard, 5).chooseMove(s);
      expect(a, b);
    });

    test(
      'test_FR_007_AC5_kho_thang_trung_binh_it_nhat_80_phan_tram_50_van',
      () {
        final games = aiConfig['self_play_games'] as int;
        expect(games, 50);
        var hardWins = 0;
        final results = <String>[];
        for (var g = 0; g < games; g++) {
          // Đổi bên mỗi ván: ván chẵn Khó cầm X (đi trước).
          final hardMark = g.isEven ? Mark.x : Mark.o;
          final hard = ai(Difficulty.hard, seed + g);
          final medium = ai(Difficulty.medium, seed + 1000 + g);
          var s = GameState.initial(inf);
          // Mở đầu ngẫu nhiên có seed để các ván khác nhau.
          final rnd = Random(seed + g);
          s = (s.play(cell(0, 0)) as Accepted).next;
          s = (s.play(
            cell(rnd.nextInt(3) - 1, rnd.nextInt(2) == 0 ? 1 : -1),
          ) as Accepted).next;
          var moves = 2;
          while (s.result is Ongoing && moves < 200) {
            final p = s.turn == hardMark ? hard : medium;
            final c = p.chooseMove(s);
            final out = s.play(c);
            expect(out, isA<Accepted>(), reason: 'ván $g nước $moves: $c');
            s = (out as Accepted).next;
            moves++;
          }
          final r = s.result;
          if (r is Win && r.winner == hardMark) {
            hardWins++;
            results.add('W');
          } else {
            results.add(r is Win ? 'L' : '-');
          }
        }
        expect(
          hardWins / games,
          greaterThanOrEqualTo(0.8),
          reason: 'Khó thắng $hardWins/$games: ${results.join()}',
        );
      },
      timeout: const Timeout(Duration(minutes: 15)),
    );
  });

  group('FR-007 AC6 — Khó với giới hạn thời gian thật', () {
    test('test_FR_007_AC6_kho_1000ms_tra_nuoc_trong_1_5_s_giua_van', () {
      // Thế cờ giữa ván ~24 quân, nhiều ứng viên.
      final xs = <List<int>>[], os = <List<int>>[];
      for (var y = -3; y < 3; y++) {
        for (var x = -2; x < 2; x++) {
          ((x + 2 * y) % 4 < 2 ? xs : os).add([x, y]);
        }
      }
      final s = position(xs, os, Mark.x);
      final a = ai(
        Difficulty.hard,
        seed,
        limits: const AiLimits.time(Duration(milliseconds: 1000)),
      );
      final sw = Stopwatch()..start();
      final c = a.chooseMove(s);
      sw.stop();
      expectLegal(s, c);
      expect(sw.elapsedMilliseconds, lessThanOrEqualTo(1500));
    });

    test('test_FR_007_AC6_kho_gioi_han_thoi_gian_van_thang_ngay_va_chan', () {
      final a = ai(
        Difficulty.hard,
        seed,
        limits: const AiLimits.time(Duration(milliseconds: 1000)),
      );
      expect(a.chooseMove(xBlockedFour()), cell(4, 0));
    });
  });

  group('Hợp đồng chung của AI bàn vô hạn', () {
    test('test_FR_007_AC2_moi_muc_goi_khi_van_da_xong_nem_StateError', () {
      var s = GameState.initial(inf);
      for (final m in [
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
        [2, 1],
        [3, 0],
        [3, 1],
        [4, 0],
      ]) {
        s = (s.play(cell(m[0], m[1])) as Accepted).next;
      }
      expect(s.result, isA<Win>());
      for (final level in levels) {
        expect(() => ai(level, 1).chooseMove(s), throwsStateError);
      }
    });

    test(
      'test_FR_007_AC2_FR_003_AC8_moi_muc_nuoc_sat_bien_khong_ra_ngoai_bien',
      () {
        // Quân ở góc (10000, 10000): ứng viên ngoài biên không được chọn.
        final s = position(
          [
            [10000, 10000],
            [9999, 10000],
          ],
          [
            [9999, 9999],
          ],
          Mark.o,
        );
        for (final level in levels) {
          for (final sd in seeds) {
            final c = ai(level, sd).chooseMove(s);
            expectLegal(s, c);
          }
        }
      },
    );
  });

  group('FR-007 AC7 / NFR-006 — AI không cần mạng, không cần app', () {
    test(
      'test_FR_007_AC7_NFR_006_module_ai_chi_dung_dart_math_va_game_core',
      () {
        final files = Directory('lib/modules/ai')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'));
        expect(files, isNotEmpty);
        final import = RegExp(
          r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
          multiLine: true,
        );
        for (final f in files) {
          for (final m in import.allMatches(f.readAsStringSync())) {
            final uri = m.group(1)!;
            final ok =
                uri == 'dart:math' ||
                uri == 'dart:collection' ||
                uri == 'dart:core' ||
                uri.startsWith('package:tic_tac_toe/modules/game_core/') ||
                !uri.contains(':');
            expect(ok, isTrue, reason: '${f.path} import $uri');
          }
        }
      },
    );
  });
}

/// Các ô trống trong vòng 2 ô quanh mọi quân.
Iterable<Cell> _near(GameState s) sync* {
  final seen = <Cell>{};
  for (final p in s.cells.keys) {
    for (var dy = -2; dy <= 2; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        final c = (x: p.x + dx, y: p.y + dy);
        if (!s.cells.containsKey(c) && seen.add(c)) yield c;
      }
    }
  }
}
