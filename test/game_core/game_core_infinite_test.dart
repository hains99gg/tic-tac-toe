// Phase 4 — luật bàn vô hạn ở game_core (Dart thuần).
// Yêu cầu: FR-003 AC1 (lượt đầu X), AC2 (5 quân 4 hướng), AC3 (6+ quân vẫn
// thắng), AC4 (4 quân chưa thắng), AC8 (biên −10 000 … 10 000, tính cả biên);
// FR-004 AC1 (đường thắng đủ dãy để tô); bàn vô hạn không có hòa (spec §1.2b).
// API: contracts/game-core-api.md §1, data-model.md §1.1–1.2.
// Fixture: test/fixtures/win_cases.json phần `infinite`
// (contracts/test-fixtures.md §1).

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import '../helpers/win_cases.dart';

const BoardType inf = BoardType.infinite;

Cell cell(int x, int y) => (x: x, y: y);

GameState playOk(GameState s, int x, int y) {
  final out = s.play(cell(x, y));
  expect(out, isA<Accepted>(), reason: 'nước ($x,$y) phải được nhận');
  return (out as Accepted).next;
}

void expectRejected(GameState s, int x, int y, MoveRejection reason) {
  final out = s.play(cell(x, y));
  expect(out, isA<Rejected>(), reason: 'nước ($x,$y) phải bị từ chối');
  expect((out as Rejected).reason, reason, reason: 'lý do từ chối ($x,$y)');
}

GameState playAll(List<List<int>> moves) {
  var s = GameState.initial(inf);
  for (final m in moves) {
    s = playOk(s, m[0], m[1]);
  }
  return s;
}

/// Xen kẽ nước của X ([xs]) và O ([os]), X đi trước.
List<List<int>> interleave(List<List<int>> xs, List<List<int>> os) {
  final out = <List<int>>[];
  for (var i = 0; i < xs.length || i < os.length; i++) {
    if (i < xs.length) out.add(xs[i]);
    if (i < os.length) out.add(os[i]);
  }
  return out;
}

/// 4 hướng: ngang, dọc, chéo chính, chéo phụ.
const List<(int, int, String)> kDirs = [
  (1, 0, 'ngang'),
  (0, 1, 'doc'),
  (1, 1, 'cheo_chinh'),
  (1, -1, 'cheo_phu'),
];

/// Đường [n] quân của X theo hướng (dx, dy) bắt đầu ở (sx, sy); O đi các ô
/// lệch 2 hàng/cột (không cản, không tự thành hàng 5 trước X).
List<List<int>> lineGame(int n, int dx, int dy, {int sx = 0, int sy = 0}) {
  final xs = [
    for (var i = 0; i < n; i++) [sx + i * dx, sy + i * dy],
  ];
  // O đặt rải rác ở hàng y = 40 + 2i, không bao giờ liền nhau.
  final os = [
    for (var i = 0; i < n - 1; i++) [40 + 3 * i, 40],
  ];
  return interleave(xs, os);
}

void main() {
  group('FR-003 AC1 — lượt đầu là X', () {
    test('test_FR_003_AC1_ban_vo_han_moi_luot_X_ban_trong', () {
      final s = GameState.initial(inf);
      expect(s.boardType, inf);
      expect(s.turn, Mark.x);
      expect(s.cells, isEmpty);
      expect(s.moves, isEmpty);
      expect(s.lastMove, isNull);
      expect(s.result, isA<Ongoing>());
    });

    test('test_FR_003_AC1_nuoc_dau_dat_o_dau_cung_duoc_va_la_X', () {
      for (final c in [
        cell(0, 0),
        cell(-7, 12),
        cell(9999, -9999),
        cell(-10000, 10000),
      ]) {
        final out = GameState.initial(inf).play(c);
        expect(out, isA<Accepted>(), reason: 'nước đầu ở $c');
        final next = (out as Accepted).next;
        expect(next.cells, {c: Mark.x});
        expect(next.turn, Mark.o);
        expect(next.lastMove, (cell: c, mark: Mark.x));
      }
    });

    test('test_FR_003_AC1_winLength_ban_vo_han_la_5', () {
      expect(BoardType.infinite.winLength, 5);
    });
  });

  group('FR-003 AC2 — 5 quân liền nhau theo 4 hướng thì thắng', () {
    for (final (dx, dy, name) in kDirs) {
      test('test_FR_003_AC2_5_quan_${name}_thang', () {
        final s = playAll(lineGame(5, dx, dy));
        expect(s.result, isA<Win>());
        final win = s.result as Win;
        expect(win.winner, Mark.x);
        expect(win.reason, EndReason.line);
        expect(
          win.line,
          unorderedEquals([for (var i = 0; i < 5; i++) cell(i * dx, i * dy)]),
        );
      });

      test('test_FR_003_AC2_5_quan_${name}_quan_cuoi_o_giua_van_thang', () {
        // Quân thứ 5 lấp ô giữa: X X _ X X → X X X X X.
        final xs = [
          [0 * dx, 0 * dy],
          [1 * dx, 1 * dy],
          [3 * dx, 3 * dy],
          [4 * dx, 4 * dy],
          [2 * dx, 2 * dy],
        ];
        final os = [
          for (var i = 0; i < 4; i++) [40 + 3 * i, 40],
        ];
        final s = playAll(interleave(xs, os));
        final win = s.result as Win;
        expect(win.winner, Mark.x);
        expect(win.line.length, 5);
        expect(s.lastMove!.cell, cell(2 * dx, 2 * dy));
      });
    }

    test('test_FR_003_AC2_O_thang_5_quan_toa_do_am', () {
      final xs = [
        for (var i = 0; i < 5; i++) [40 + 3 * i, 40],
      ];
      final os = [
        for (var i = 0; i < 5; i++) [-20 - i, -30 + i],
      ];
      final s = playAll(interleave(xs, os));
      final win = s.result as Win;
      expect(win.winner, Mark.o);
      expect(win.line.length, 5);
      expect(s.moves.length, 10);
    });

    test(
      'test_FR_003_AC2_5_quan_bi_chan_2_dau_van_thang_khong_co_luat_chan',
      () {
        // O X X X X X O: luật tự do, không có "chặn 2 đầu" (spec §1.2b, §6).
        final s = playAll(
          interleave(
            [
              [1, 0],
              [2, 0],
              [3, 0],
              [4, 0],
              [5, 0],
            ],
            [
              [0, 0],
              [6, 0],
              [1, 1],
              [2, 1],
            ],
          ),
        );
        expect((s.result as Win).winner, Mark.x);
      },
    );

    test('test_FR_003_AC2_van_da_thang_khong_nhan_them_nuoc', () {
      final s = playAll(lineGame(5, 1, 0));
      expectRejected(s, 100, 100, MoveRejection.gameOver);
      // gameOver được kiểm tra trước outOfBounds và occupied (data-model §1.2).
      expectRejected(s, 10001, 0, MoveRejection.gameOver);
      expectRejected(s, 0, 0, MoveRejection.gameOver);
    });
  });

  group('FR-003 AC3 — 6+ quân liền nhau vẫn thắng', () {
    for (final (dx, dy, name) in kDirs) {
      test('test_FR_003_AC3_6_quan_${name}_lap_cho_trong_van_thang', () {
        // X X X _ X X rồi lấp ô trống → 6 quân.
        final xs = [
          for (final i in [0, 1, 2, 4, 5]) [i * dx, i * dy],
          [3 * dx, 3 * dy],
        ];
        final os = [
          for (var i = 0; i < 5; i++) [40 + 3 * i, 40],
        ];
        final s = playAll(interleave(xs, os));
        final win = s.result as Win;
        expect(win.winner, Mark.x);
        expect(win.line.length, 6, reason: 'đường thắng phải đủ 6 ô');
        expect(
          win.line,
          unorderedEquals([for (var i = 0; i < 6; i++) cell(i * dx, i * dy)]),
        );
      });
    }

    test('test_FR_003_AC3_7_quan_ngang_van_thang_duong_du_7_o', () {
      final xs = [
        for (final i in [0, 1, 2, 4, 5, 6]) [i, 0],
        [3, 0],
      ];
      final os = [
        for (var i = 0; i < 6; i++) [40 + 3 * i, 40],
      ];
      final s = playAll(interleave(xs, os));
      expect((s.result as Win).line.length, 7);
    });

    test('test_FR_003_AC3_findWinLine_tra_toan_bo_day_khi_dai_hon_5', () {
      final cells = <Cell, Mark>{
        for (var i = -3; i <= 3; i++) cell(i, i): Mark.o,
        cell(4, 4): Mark.x,
        cell(-4, -4): Mark.x,
      };
      final line = findWinLine(cells, cell(0, 0), 5);
      expect(line, isNotNull);
      expect(line, unorderedEquals([for (var i = -3; i <= 3; i++) cell(i, i)]));
    });
  });

  group('FR-003 AC4 — 4 quân liền nhau chưa thắng', () {
    for (final (dx, dy, name) in kDirs) {
      test('test_FR_003_AC4_4_quan_${name}_chua_thang', () {
        final s = playAll(lineGame(4, dx, dy));
        expect(s.result, isA<Ongoing>());
        expect(s.turn, Mark.o);
      });
    }

    test('test_FR_003_AC4_ba_cong_hai_cach_1_o_chua_thang', () {
      // X X X _ X X: 2 đoạn 3 và 2, không liền nhau.
      final s = playAll(
        interleave(
          [
            for (final i in [0, 1, 2, 4, 5]) [i, 0],
          ],
          [
            for (var i = 0; i < 5; i++) [40 + 3 * i, 40],
          ],
        ),
      );
      expect(s.result, isA<Ongoing>());
    });

    test('test_FR_003_AC4_findWinLine_4_quan_tra_null', () {
      final cells = <Cell, Mark>{
        for (var i = 0; i < 4; i++) cell(0, i): Mark.x,
      };
      expect(findWinLine(cells, cell(0, 3), 5), isNull);
    });

    test(
      'test_FR_003_AC4_4_quan_cung_4_quan_khac_huong_qua_1_o_chua_thang',
      () {
        // Ngang 4 + dọc 4 chung ô (0,0): không hướng nào đủ 5.
        final cells = <Cell, Mark>{
          for (var i = 0; i < 4; i++) cell(i, 0): Mark.x,
          for (var i = 1; i < 4; i++) cell(0, i): Mark.x,
        };
        expect(findWinLine(cells, cell(0, 0), 5), isNull);
      },
    );
  });

  group('Bàn vô hạn không có hòa (spec §1.2b)', () {
    test('test_FR_003_khong_hoa_80_nuoc_khong_ai_thang_van_dang_choi', () {
      // Mẫu ((x + 2y) mod 4 < 2) không có quá 2 quân liền theo hướng nào.
      final xs = <List<int>>[], os = <List<int>>[];
      for (var y = -5; y < 5; y++) {
        for (var x = -4; x < 4; x++) {
          ((x + 2 * y) % 4 < 2 ? xs : os).add([x, y]);
        }
      }
      final s = playAll(interleave(xs, os));
      expect(s.moves.length, 80);
      expect(s.result, isA<Ongoing>());
      expect(s.result, isNot(isA<Draw>()));
      expect(s.turn, Mark.x);
    });
  });

  group('FR-003 AC8 — biên −10 000 … 10 000 tính cả biên', () {
    test('test_FR_003_AC8_isInBounds_bien_dung_bang_10000_la_trong', () {
      for (final c in [
        cell(10000, 0),
        cell(-10000, 0),
        cell(0, 10000),
        cell(0, -10000),
        cell(10000, 10000),
        cell(-10000, -10000),
        cell(10000, -10000),
        cell(-10000, 10000),
        cell(0, 0),
      ]) {
        expect(isInBounds(inf, c), isTrue, reason: '$c phải trong biên');
      }
    });

    test('test_FR_003_AC8_isInBounds_10001_la_ngoai', () {
      for (final c in [
        cell(10001, 0),
        cell(-10001, 0),
        cell(0, 10001),
        cell(0, -10001),
        cell(10001, 10001),
        cell(-10001, 5),
        cell(1 << 40, 0),
        cell(0, -(1 << 40)),
      ]) {
        expect(isInBounds(inf, c), isFalse, reason: '$c phải ngoài biên');
      }
    });

    test('test_FR_003_AC8_dat_quan_ngoai_bien_bi_tu_choi_khong_doi_gi', () {
      final s = playAll([
        [0, 0],
      ]);
      for (final (x, y) in [(10001, 0), (-10001, 0), (0, 10001), (0, -10001)]) {
        expectRejected(s, x, y, MoveRejection.outOfBounds);
      }
      // Trạng thái gốc không đổi.
      expect(s.cells, {cell(0, 0): Mark.x});
      expect(s.turn, Mark.o);
      expect(s.moves.length, 1);
    });

    test('test_FR_003_AC8_dat_quan_dung_bien_duoc_nhan', () {
      var s = GameState.initial(inf);
      for (final (x, y) in [
        (10000, 10000),
        (-10000, -10000),
        (10000, -10000),
        (-10000, 10000),
      ]) {
        s = playOk(s, x, y);
      }
      expect(s.cells.length, 4);
      expect(s.result, isA<Ongoing>());
    });

    test('test_FR_003_AC8_thang_sat_bien_phai_10000', () {
      final s = playAll(lineGame(5, -1, 0, sx: 10000, sy: 3));
      final win = s.result as Win;
      expect(win.line, contains(cell(10000, 3)));
      expect(win.line.length, 5);
    });

    test('test_FR_003_AC8_o_ngoai_bien_kiem_tra_truoc_o_da_co_quan', () {
      // Thứ tự: gameOver → outOfBounds → occupied (data-model §1.2).
      final s = playAll([
        [10000, 0],
      ]);
      expectRejected(s, 10000, 0, MoveRejection.occupied);
      expectRejected(s, 10001, 0, MoveRejection.outOfBounds);
    });

    test('test_FR_003_AC8_replay_tu_choi_nuoc_ngoai_bien', () {
      expect(
        () => replay(inf, [
          (cell: cell(0, 0), mark: Mark.x),
          (cell: cell(0, 10001), mark: Mark.o),
        ]),
        throwsArgumentError,
      );
      final ok = replay(inf, [
        (cell: cell(0, 0), mark: Mark.x),
        (cell: cell(0, 10000), mark: Mark.o),
      ]);
      expect(ok.cells[cell(0, 10000)], Mark.o);
    });
  });

  group('FR-004 AC1 — đường thắng bàn vô hạn', () {
    test(
      'test_FR_004_AC1_vo_han_duong_thang_chi_gom_quan_cung_loai_lien_nhau',
      () {
        // X: (0..4, 0) thắng; X lẻ ở (6,0) cách 1 ô không thuộc đường.
        final s = playAll(
          interleave(
            [
              [6, 0],
              [0, 0],
              [1, 0],
              [2, 0],
              [3, 0],
              [4, 0],
            ],
            [
              [0, 1],
              [1, 1],
              [2, 1],
              [3, 1],
              [9, 9],
            ],
          ),
        );
        final win = s.result as Win;
        expect(
          win.line,
          unorderedEquals([for (var i = 0; i < 5; i++) cell(i, 0)]),
        );
        expect(win.line, isNot(contains(cell(6, 0))));
      },
    );
  });

  group('win_cases.json phần vô hạn (contracts/test-fixtures.md §1)', () {
    final cases = loadWinCases(boardType: 'infinite');

    test('test_FR_003_fixture_win_cases_vo_han_du_noi_dung_toi_thieu', () {
      // 4 hướng với 4 / 5 / 6 quân, sát biên ±10 000, ngoài biên.
      final wins = cases.where((c) => c.result == 'X' || c.result == 'O');
      expect(
        wins.where((c) => c.winLineLen == 5).length,
        greaterThanOrEqualTo(4),
      );
      expect(
        wins.where((c) => c.winLineLen! >= 6).length,
        greaterThanOrEqualTo(4),
      );
      expect(
        cases.where((c) => c.id.contains('4_ongoing')).length,
        greaterThanOrEqualTo(4),
      );
      expect(
        cases.where(
          (c) => c.moves.any((m) => m[0].abs() == 10000 || m[1].abs() == 10000),
        ),
        isNotEmpty,
      );
      expect(
        cases.where((c) => c.rejectReason == 'outOfBounds').length,
        greaterThanOrEqualTo(4),
      );
      expect(cases.where((c) => c.rejectReason == 'occupied'), isNotEmpty);
      expect(GameState.initial(inf).turn, Mark.x);
    });

    for (final c in cases) {
      final String ac;
      if (c.rejectReason == 'outOfBounds') {
        ac = 'AC8';
      } else if (c.rejectReason == 'occupied') {
        ac = 'o_da_co_quan';
      } else if ((c.winLineLen ?? 0) >= 6) {
        ac = 'AC3';
      } else if (c.result == 'X' || c.result == 'O') {
        ac = c.moves.any((m) => m[0].abs() == 10000 || m[1].abs() == 10000)
            ? 'AC2_AC8'
            : 'AC2';
      } else if (c.moves.any(
        (m) => m[0].abs() == 10000 || m[1].abs() == 10000,
      )) {
        ac = 'AC8';
      } else {
        ac = 'AC4';
      }

      test('test_FR_003_${ac}_fixture_${c.id}', () {
        var s = GameState.initial(inf);
        for (var i = 0; i < c.moves.length; i++) {
          final m = c.moves[i];
          final out = s.play(cell(m[0], m[1]));
          final MoveRejection? expected;
          if (c.rejectIndex == i) {
            expected = switch (c.rejectReason) {
              'occupied' => MoveRejection.occupied,
              'outOfBounds' => MoveRejection.outOfBounds,
              _ => throw StateError('reason lạ: ${c.rejectReason}'),
            };
          } else if (c.endsAtMove != null && i >= c.endsAtMove!) {
            expected = MoveRejection.gameOver;
          } else {
            expected = null;
          }
          if (expected == null) {
            expect(out, isA<Accepted>(), reason: '${c.id}: nước $i ($m)');
            s = (out as Accepted).next;
          } else {
            expect(out, isA<Rejected>(), reason: '${c.id}: nước $i ($m)');
            expect((out as Rejected).reason, expected, reason: '${c.id}: $i');
          }
        }
        switch (c.result) {
          case 'X' || 'O':
            expect(s.result, isA<Win>(), reason: c.id);
            final win = s.result as Win;
            expect(win.winner, c.result == 'X' ? Mark.x : Mark.o);
            expect(win.line.length, c.winLineLen);
            expect(win.reason, EndReason.line);
            expect(s.moves.length, c.endsAtMove);
          case 'ongoing':
            expect(s.result, isA<Ongoing>(), reason: c.id);
          default:
            fail('result lạ ở bàn vô hạn: ${c.result} (không có hòa)');
        }
      });
    }
  });
}
