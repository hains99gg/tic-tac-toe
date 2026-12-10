// Phase 1 — luật bàn 3×3 ở game_core (Dart thuần).
// Yêu cầu: FR-002 AC1–AC6, FR-004 AC1 (đường thắng), NFR-006.
// API: contracts/game-core-api.md §1, data-model.md §1.1–1.2.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import '../helpers/win_cases.dart';

const BoardType c3 = BoardType.classic3x3;

Cell cell(int x, int y) => (x: x, y: y);

/// Đặt quân, bắt buộc phải được nhận.
GameState playOk(GameState s, int x, int y) {
  final out = s.play(cell(x, y));
  expect(out, isA<Accepted>(), reason: 'nước ($x,$y) phải được nhận');
  return (out as Accepted).next;
}

/// Đặt quân, bắt buộc phải bị từ chối với [reason].
void expectRejected(GameState s, int x, int y, MoveRejection reason) {
  final out = s.play(cell(x, y));
  expect(out, isA<Rejected>(), reason: 'nước ($x,$y) phải bị từ chối');
  expect((out as Rejected).reason, reason);
}

GameState playAll(List<List<int>> moves) {
  var s = GameState.initial(c3);
  for (final m in moves) {
    s = playOk(s, m[0], m[1]);
  }
  return s;
}

/// 8 đường thắng 3×3.
const List<List<List<int>>> kLines = [
  [
    [0, 0],
    [1, 0],
    [2, 0],
  ],
  [
    [0, 1],
    [1, 1],
    [2, 1],
  ],
  [
    [0, 2],
    [1, 2],
    [2, 2],
  ],
  [
    [0, 0],
    [0, 1],
    [0, 2],
  ],
  [
    [1, 0],
    [1, 1],
    [1, 2],
  ],
  [
    [2, 0],
    [2, 1],
    [2, 2],
  ],
  [
    [0, 0],
    [1, 1],
    [2, 2],
  ],
  [
    [2, 0],
    [1, 1],
    [0, 2],
  ],
];

void main() {
  group('FR-002 AC1 — lượt đầu là X', () {
    test('test_FR_002_AC1_van_moi_luot_X_ban_trong', () {
      final s = GameState.initial(c3);
      expect(s.boardType, c3);
      expect(s.turn, Mark.x);
      expect(s.cells, isEmpty);
      expect(s.moves, isEmpty);
      expect(s.lastMove, isNull);
      expect(s.result, isA<Ongoing>());
    });

    test('test_FR_002_AC1_ban_3x3_can_3_quan_de_thang', () {
      expect(BoardType.classic3x3.winLength, 3);
    });

    test('test_FR_002_AC1_quan_dau_la_X_sau_do_luan_phien', () {
      var s = GameState.initial(c3);
      s = playOk(s, 1, 1);
      expect(s.cells[cell(1, 1)], Mark.x);
      expect(s.turn, Mark.o);
      s = playOk(s, 0, 0);
      expect(s.cells[cell(0, 0)], Mark.o);
      expect(s.turn, Mark.x);
      s = playOk(s, 2, 2);
      expect(s.cells[cell(2, 2)], Mark.x);
      expect(s.turn, Mark.o);
    });

    test('test_FR_002_AC1_mark_other', () {
      expect(Mark.x.other, Mark.o);
      expect(Mark.o.other, Mark.x);
    });

    test('test_FR_002_AC1_moves_va_lastMove_dung_thu_tu', () {
      final s = playAll([
        [1, 1],
        [0, 2],
        [2, 0],
      ]);
      expect(s.moves.length, 3);
      expect(s.moves.length, s.cells.length);
      expect(s.moves[0].cell, cell(1, 1));
      expect(s.moves[0].mark, Mark.x);
      expect(s.moves[1].cell, cell(0, 2));
      expect(s.moves[1].mark, Mark.o);
      expect(s.moves[2].cell, cell(2, 0));
      expect(s.moves[2].mark, Mark.x);
      expect(s.lastMove, isNotNull);
      expect(s.lastMove!.cell, cell(2, 0));
      expect(s.lastMove!.mark, Mark.x);
    });
  });

  group('FR-002 AC2 — ô đã có quân', () {
    test('test_FR_002_AC2_o_cua_doi_thu_bi_tu_choi_occupied', () {
      final s = playAll([
        [1, 1],
      ]);
      expectRejected(s, 1, 1, MoveRejection.occupied);
    });

    test('test_FR_002_AC2_o_cua_chinh_minh_bi_tu_choi_occupied', () {
      final s = playAll([
        [1, 1],
        [0, 0],
      ]);
      expectRejected(s, 1, 1, MoveRejection.occupied);
    });

    test('test_FR_002_AC2_bi_tu_choi_thi_khong_doi_gi', () {
      final s = playAll([
        [1, 1],
        [0, 0],
      ]);
      final cellsBefore = Map<Cell, Mark>.of(s.cells);
      final movesBefore = List<Move>.of(s.moves);
      s.play(cell(0, 0));
      expect(s.turn, Mark.x, reason: 'không đổi lượt');
      expect(s.cells, cellsBefore);
      expect(s.moves, movesBefore);
      expect(s.lastMove!.cell, cell(0, 0));
      expect(s.result, isA<Ongoing>());
      // Lượt vẫn là X: nước hợp lệ kế tiếp phải là X.
      final next = playOk(s, 2, 2);
      expect(next.cells[cell(2, 2)], Mark.x);
    });
  });

  group('FR-002 AC3 — 8 đường thắng', () {
    for (var i = 0; i < kLines.length; i++) {
      final line = kLines[i];
      test('test_FR_002_AC3_duong_thang_${i}_findWinLine', () {
        // X chiếm cả đường, last = ô thứ 3 (ô cuối trong danh sách).
        final cells = <Cell, Mark>{
          for (final p in line) cell(p[0], p[1]): Mark.x,
        };
        final last = cell(line[2][0], line[2][1]);
        final found = findWinLine(cells, last, 3);
        expect(found, isNotNull);
        expect(found, unorderedEquals(line.map((p) => cell(p[0], p[1]))));
      });
    }

    test('test_FR_002_AC3_findWinLine_2_quan_chua_thang_tra_null', () {
      final cells = <Cell, Mark>{cell(0, 0): Mark.x, cell(1, 0): Mark.x};
      expect(findWinLine(cells, cell(1, 0), 3), isNull);
    });

    test('test_FR_002_AC3_findWinLine_3_quan_khac_loai_khong_thang', () {
      final cells = <Cell, Mark>{
        cell(0, 0): Mark.x,
        cell(1, 0): Mark.o,
        cell(2, 0): Mark.x,
      };
      expect(findWinLine(cells, cell(2, 0), 3), isNull);
    });

    test('test_FR_002_AC3_thang_ket_thuc_van_ghi_nguoi_thang_va_duong', () {
      final s = playAll([
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
      ]);
      final r = s.result;
      expect(r, isA<Win>());
      final win = r as Win;
      expect(win.winner, Mark.x);
      expect(win.reason, EndReason.line);
      expect(win.line, unorderedEquals([cell(0, 0), cell(1, 0), cell(2, 0)]));
    });

    test('test_FR_002_AC3_O_thang', () {
      final s = playAll([
        [0, 0],
        [2, 0],
        [1, 0],
        [1, 1],
        [0, 1],
        [0, 2],
      ]);
      final win = s.result as Win;
      expect(win.winner, Mark.o);
      expect(win.line, unorderedEquals([cell(2, 0), cell(1, 1), cell(0, 2)]));
    });

    test('test_FR_002_AC3_quan_thu_3_dat_o_giua_duong_van_thang', () {
      // Quân hoàn thành đường nằm ở giữa, không phải ở đầu.
      final s = playAll([
        [0, 0],
        [0, 1],
        [2, 0],
        [1, 1],
        [1, 0],
      ]);
      final win = s.result as Win;
      expect(win.winner, Mark.x);
      expect(win.line, unorderedEquals([cell(0, 0), cell(1, 0), cell(2, 0)]));
    });

    test('test_FR_002_AC3_thang_o_nuoc_thu_9_la_thang_khong_phai_hoa', () {
      final s = playAll([
        [0, 0],
        [2, 0],
        [1, 0],
        [0, 1],
        [1, 1],
        [2, 1],
        [0, 2],
        [1, 2],
        [2, 2],
      ]);
      expect(s.cells.length, 9);
      expect(s.result, isA<Win>());
      expect((s.result as Win).winner, Mark.x);
    });
  });

  group('FR-002 AC4 — hòa', () {
    test('test_FR_002_AC4_du_9_o_khong_ai_thang_la_hoa', () {
      final s = playAll([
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
      expect(s.cells.length, 9);
      expect(s.result, isA<Draw>());
    });

    test('test_FR_002_AC4_8_o_chua_ai_thang_van_dang_choi', () {
      final s = playAll([
        [0, 0],
        [1, 1],
        [2, 2],
        [0, 2],
        [2, 0],
        [1, 0],
        [1, 2],
        [2, 1],
      ]);
      expect(s.cells.length, 8);
      expect(s.result, isA<Ongoing>());
    });
  });

  group('FR-002 AC5 — ván đã kết thúc', () {
    final wonMoves = [
      [0, 0],
      [0, 1],
      [1, 0],
      [1, 1],
      [2, 0],
    ];

    test('test_FR_002_AC5_sau_khi_thang_o_trong_bi_tu_choi_gameOver', () {
      final s = playAll(wonMoves);
      expectRejected(s, 2, 2, MoveRejection.gameOver);
      expectRejected(s, 2, 1, MoveRejection.gameOver);
    });

    test('test_FR_002_AC5_sau_khi_hoa_moi_nuoc_bi_tu_choi_gameOver', () {
      final s = playAll([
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
      expectRejected(s, 1, 1, MoveRejection.gameOver);
    });

    test(
      'test_FR_002_AC5_thu_tu_kiem_tra_gameOver_truoc_outOfBounds_occupied',
      () {
        final s = playAll(wonMoves);
        expectRejected(s, 0, 0, MoveRejection.gameOver);
        expectRejected(s, 3, 3, MoveRejection.gameOver);
      },
    );

    test('test_FR_002_AC5_bi_tu_choi_thi_ket_qua_va_ban_giu_nguyen', () {
      final s = playAll(wonMoves);
      final cellsBefore = Map<Cell, Mark>.of(s.cells);
      s.play(cell(2, 2));
      expect(s.cells, cellsBefore);
      expect((s.result as Win).winner, Mark.x);
    });
  });

  group('FR-002 AC6 — không có đi lại', () {
    test('test_FR_002_AC6_GameState_khong_co_api_di_lai', () {
      final dynamic s = playAll([
        [1, 1],
      ]);
      expect(() => s.undo(), throwsNoSuchMethodError);
      expect(() => s.takeBack(), throwsNoSuchMethodError);
      expect(() => s.revert(), throwsNoSuchMethodError);
      expect(() => s.undoMove(), throwsNoSuchMethodError);
    });

    test('test_FR_002_AC6_play_khong_sua_state_goc', () {
      final s0 = GameState.initial(c3);
      final s1 = playOk(s0, 1, 1);
      expect(s0.cells, isEmpty);
      expect(s0.moves, isEmpty);
      expect(s0.turn, Mark.x);
      expect(s1.cells.length, 1);
    });

    test('test_FR_002_AC6_cells_va_moves_khong_sua_duoc_tu_ngoai', () {
      final s = playAll([
        [1, 1],
      ]);
      expect(() => s.cells.remove(cell(1, 1)), throwsUnsupportedError);
      expect(() => s.moves.removeLast(), throwsUnsupportedError);
      expect(s.cells[cell(1, 1)], Mark.x);
    });
  });

  group('FR-002 biên toạ độ 3×3', () {
    test('test_FR_002_bien_isInBounds_3x3', () {
      for (var x = 0; x <= 2; x++) {
        for (var y = 0; y <= 2; y++) {
          expect(isInBounds(c3, cell(x, y)), isTrue, reason: '($x,$y)');
        }
      }
      for (final p in const [
        [-1, 0],
        [0, -1],
        [3, 0],
        [0, 3],
        [3, 3],
        [-1, -1],
        [10000, 0],
        [-10000, 0],
      ]) {
        expect(isInBounds(c3, cell(p[0], p[1])), isFalse, reason: '$p');
      }
    });

    test('test_FR_002_bien_ngoai_ban_bi_tu_choi_outOfBounds', () {
      final s = GameState.initial(c3);
      expectRejected(s, 3, 0, MoveRejection.outOfBounds);
      expectRejected(s, 0, 3, MoveRejection.outOfBounds);
      expectRejected(s, -1, 0, MoveRejection.outOfBounds);
      expectRejected(s, 0, -1, MoveRejection.outOfBounds);
      expect(s.turn, Mark.x);
      expect(s.cells, isEmpty);
    });
  });

  group('FR-002 replay', () {
    test('test_FR_002_AC3_replay_dung_lai_van_giong_play_tung_nuoc', () {
      final seq = [
        [0, 0],
        [2, 0],
        [1, 0],
        [1, 1],
        [0, 1],
        [0, 2],
      ];
      final byPlay = playAll(seq);
      final moves = <Move>[];
      var mark = Mark.x;
      for (final m in seq) {
        moves.add((cell: cell(m[0], m[1]), mark: mark));
        mark = mark.other;
      }
      final byReplay = replay(c3, moves);
      expect(byReplay.cells, byPlay.cells);
      expect(byReplay.moves, byPlay.moves);
      expect(byReplay.turn, byPlay.turn);
      expect(byReplay.lastMove, byPlay.lastMove);
      expect(byReplay.result, isA<Win>());
      expect((byReplay.result as Win).winner, Mark.o);
      expect(
        (byReplay.result as Win).line,
        unorderedEquals([cell(2, 0), cell(1, 1), cell(0, 2)]),
      );
    });

    test('test_FR_002_AC1_replay_danh_sach_rong_la_van_moi', () {
      final s = replay(c3, const []);
      expect(s.turn, Mark.x);
      expect(s.cells, isEmpty);
      expect(s.result, isA<Ongoing>());
    });
  });

  group('win_cases.json phần 3×3 (contracts/test-fixtures.md §1)', () {
    final cases = loadWinCases(boardType: 'classic3x3');

    test('test_FR_002_fixture_win_cases_3x3_du_noi_dung_toi_thieu', () {
      // 8 đường thắng + hòa + nước ngoài biên (test-fixtures.md §1).
      expect(
        cases.where((c) => c.result == 'X' || c.result == 'O').length,
        greaterThanOrEqualTo(8),
      );
      expect(cases.where((c) => c.result == 'draw'), isNotEmpty);
      expect(cases.where((c) => c.rejectReason == 'outOfBounds'), isNotEmpty);
      // Gọi game_core để test này đỏ khi chưa có code.
      expect(GameState.initial(c3).turn, Mark.x);
    });

    for (final c in cases) {
      final String ac;
      if (c.rejectReason == 'occupied') {
        ac = 'AC2';
      } else if (c.rejectReason == 'outOfBounds') {
        ac = 'bien';
      } else if (c.endsAtMove != null && c.moves.length > c.endsAtMove!) {
        ac = 'AC5';
      } else if (c.result == 'draw') {
        ac = 'AC4';
      } else if (c.result == 'X' || c.result == 'O') {
        ac = 'AC3';
      } else {
        ac = 'AC1';
      }

      test('test_FR_002_${ac}_fixture_${c.id}', () {
        var s = GameState.initial(c3);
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
          case 'draw':
            expect(s.result, isA<Draw>(), reason: c.id);
            expect(s.moves.length, c.endsAtMove);
          case 'ongoing':
            expect(s.result, isA<Ongoing>(), reason: c.id);
          default:
            fail('result lạ: ${c.result}');
        }
      });
    }
  });

  group('FR-004 AC1 — đường thắng để tô nổi bật', () {
    test('test_FR_004_AC1_duong_thang_3x3_dung_3_o', () {
      final s = playAll([
        [2, 0],
        [0, 0],
        [1, 1],
        [1, 0],
        [0, 2],
      ]);
      final win = s.result as Win;
      expect(win.line.length, 3);
      expect(win.line, unorderedEquals([cell(2, 0), cell(1, 1), cell(0, 2)]));
    });

    test('test_FR_004_AC1_hoa_khong_co_duong_thang', () {
      final s = playAll([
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
      expect(s.result, isA<Draw>());
      expect(s.result, isNot(isA<Win>()));
    });
  });

  group('NFR-006 — luật chơi tách khỏi giao diện', () {
    test('test_NFR_006_game_core_chay_khong_can_Flutter_binding', () {
      // test() thường, không testWidgets, không khởi tạo binding.
      final s = playAll([
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
      ]);
      expect((s.result as Win).winner, Mark.x);
    });

    test('test_NFR_006_game_core_khong_import_flutter_hay_module_khac', () {
      final dir = Directory('lib/modules/game_core');
      final files = dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList();
      expect(files, isNotEmpty);
      final bad = RegExp(
        r'''^\s*(import|export)\s+['"](package:flutter|dart:ui|package:flutter_riverpod|package:supabase_flutter|package:shared_preferences|package:audioplayers|package:material_ui|package:tic_tac_toe/(?!modules/game_core/))''',
        multiLine: true,
      );
      for (final f in files) {
        expect(
          bad.hasMatch(f.readAsStringSync()),
          isFalse,
          reason: '${f.path} import Flutter/package UI/module khác',
        );
      }
    });
  });
}
