// Phase 1 — ván 2 người cùng máy trên bàn 3×3 (widget test qua app thật).
// Yêu cầu: FR-002 AC1–AC6 (trên màn ván), FR-004 AC1 (2 người cùng máy),
// AC2–AC4, AC6; FR-005 AC1–AC2.
// Điểm bám UI: test/helpers/ui_hooks.dart.

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/app_harness.dart';
import '../helpers/ui_hooks.dart';

const _xWinsRow0 = [
  [0, 0],
  [0, 1],
  [1, 0],
  [1, 1],
  [2, 0],
];

const _oWinsAntiDiag = [
  [0, 0],
  [2, 0],
  [1, 0],
  [1, 1],
  [0, 1],
  [0, 2],
];

const _draw = [
  [0, 0],
  [1, 1],
  [2, 2],
  [0, 2],
  [2, 0],
  [1, 0],
  [1, 2],
  [2, 1],
  [0, 1],
];

const _allResultTexts = [kXWins, kOWins, kDraw, kYouWin, kAiWins, kYouLose];

/// Đúng một thông báo kết quả [only] hiện ra, các thông báo khác không có.
void expectOnlyResult(String only) {
  for (final t in _allResultTexts) {
    expect(
      find.text(t),
      t == only ? findsOneWidget : findsNothing,
      reason: 'thông báo "$t"',
    );
  }
}

/// Các ô được tô nổi bật đúng bằng [line].
void expectHighlighted(List<List<int>> line) {
  for (var y = 0; y < 3; y++) {
    for (var x = 0; x < 3; x++) {
      final inLine = line.any((p) => p[0] == x && p[1] == y);
      expect(
        find.byKey(winCellKey(x, y)),
        inLine ? findsOneWidget : findsNothing,
        reason: 'ô ($x,$y) ${inLine ? "phải" : "không được"} tô nổi bật',
      );
    }
  }
}

/// Ghi lại mọi lần app cố mở kết nối HTTP.
class _NoNetworkOverrides extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw const SocketException('Không có mạng (test FR-005 AC2)');
  }
}

void main() {
  group('FR-002 AC1 / FR-005 AC1 — lượt và hiển thị lượt', () {
    testWidgets('test_FR_002_AC1_van_moi_ban_trong_luot_X', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
      expect(find.text(kTurnO), findsNothing);
    });

    testWidgets('test_FR_002_AC1_quan_dau_tien_la_X', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(markAt(1, 1), kMarkX);
      expect(boardSnapshot(), '....X....');
    });

    testWidgets('test_FR_005_AC1_luon_hien_luot_X_hay_O_sau_moi_nuoc', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      final moves = [
        [1, 1],
        [0, 0],
        [2, 2],
        [0, 2],
        [0, 1],
      ];
      var expectX = true;
      for (final m in moves) {
        expect(find.text(expectX ? kTurnX : kTurnO), findsOneWidget);
        expect(find.text(expectX ? kTurnO : kTurnX), findsNothing);
        await tapCell(tester, m[0], m[1]);
        expect(markAt(m[0], m[1]), expectX ? kMarkX : kMarkO);
        expectX = !expectX;
      }
      // Sau 5 nước chưa ai thắng: lượt O.
      expect(find.text(kTurnO), findsOneWidget);
      expect(find.text(kTurnX), findsNothing);
    });
  });

  group('FR-002 AC2 — chạm ô đã có quân', () {
    testWidgets('test_FR_002_AC2_cham_o_da_co_quan_khong_doi_gi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(find.text(kTurnO), findsOneWidget);
      await tapCell(tester, 1, 1);
      expect(markAt(1, 1), kMarkX, reason: 'quân X giữ nguyên');
      expect(boardSnapshot(), '....X....');
      expect(find.text(kTurnO), findsOneWidget, reason: 'không đổi lượt');
      expect(find.text(kTurnX), findsNothing);
    });

    testWidgets(
      'test_FR_002_AC2_cham_2_lan_lien_tiep_vao_o_trong_chi_dat_1_quan',
      (tester) async {
        // Biên: chạm đúp thật nhanh, không chờ khung hình giữa 2 lần chạm.
        await pumpApp(tester);
        await openTwoPlayer3x3(tester);
        await tester.tap(find.byKey(cellKey(0, 0)));
        await tester.tap(find.byKey(cellKey(0, 0)));
        await tester.pumpAndSettle();
        expect(markAt(0, 0), kMarkX);
        expect(boardSnapshot(), 'X........');
        expect(find.text(kTurnO), findsOneWidget);
      },
    );
  });

  group('FR-002 AC3, AC4 / FR-004 AC1 — kết thúc ván 2 người cùng máy', () {
    testWidgets('test_FR_004_AC1_X_thang_hien_X_thang_va_to_duong_thang', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      expectOnlyResult(kXWins);
      expectHighlighted(const [
        [0, 0],
        [1, 0],
        [2, 0],
      ]);
    });

    testWidgets('test_FR_004_AC1_O_thang_hien_O_thang_va_to_duong_thang', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _oWinsAntiDiag);
      expectOnlyResult(kOWins);
      expectHighlighted(const [
        [2, 0],
        [1, 1],
        [0, 2],
      ]);
    });

    testWidgets('test_FR_004_AC1_hoa_hien_Hoa_khong_to_o_nao', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _draw);
      expectOnlyResult(kDraw);
      expectHighlighted(const []);
    });

    testWidgets('test_FR_002_AC3_ca_8_duong_thang_tren_man_van', (
      tester,
    ) async {
      const lines = [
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
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      for (final line in lines) {
        // O đi vào 2 ô ngoài đường thắng, không tạo đường của O.
        final free = <List<int>>[
          for (var y = 0; y < 3; y++)
            for (var x = 0; x < 3; x++)
              if (!line.any((p) => p[0] == x && p[1] == y)) [x, y],
        ];
        final oMoves = _pickTwoNonWinning(free);
        await playMoves(tester, [
          line[0],
          oMoves[0],
          line[1],
          oMoves[1],
          line[2],
        ]);
        expectOnlyResult(kXWins);
        expectHighlighted(line);
        await tester.tap(find.text(kNewGame));
        await tester.pumpAndSettle();
        expect(boardSnapshot(), '.........');
      }
    });

    testWidgets('test_FR_002_AC4_du_9_o_khong_ai_thang_la_hoa', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _draw);
      expect(boardSnapshot(), 'XOXXOOOXX');
      expectOnlyResult(kDraw);
    });

    testWidgets(
      'test_FR_002_AC3_thang_o_nuoc_thu_9_hien_X_thang_khong_phai_Hoa',
      (tester) async {
        await pumpApp(tester);
        await openTwoPlayer3x3(tester);
        await playMoves(tester, const [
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
        expectOnlyResult(kXWins);
        expectHighlighted(const [
          [0, 0],
          [1, 1],
          [2, 2],
        ]);
      },
    );
  });

  group('FR-002 AC5 — ván đã kết thúc', () {
    testWidgets('test_FR_002_AC5_sau_khi_thang_cham_o_trong_khong_dat_duoc', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      final before = boardSnapshot();
      await tapCell(tester, 2, 2);
      await tapCell(tester, 0, 2);
      expect(markAt(2, 2), isNull);
      expect(markAt(0, 2), isNull);
      expect(boardSnapshot(), before);
      expectOnlyResult(kXWins);
    });
  });

  group('FR-002 AC6 — không có đi lại', () {
    testWidgets('test_FR_002_AC6_man_van_khong_co_nut_di_lai', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
      ]);
      expect(
        find.textContaining(
          RegExp('đi lại|undo|hoàn tác', caseSensitive: false),
        ),
        findsNothing,
      );
      expect(find.byIcon(Icons.undo), findsNothing);
      expect(find.byIcon(Icons.undo_rounded), findsNothing);
      expect(find.byIcon(Icons.undo_outlined), findsNothing);
      expect(find.byTooltip('Đi lại'), findsNothing);
    });

    testWidgets('test_FR_002_AC6_nhan_giu_hoac_cham_lai_khong_go_quan', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      await tester.longPress(find.byKey(cellKey(1, 1)));
      await tester.pumpAndSettle();
      await tapCell(tester, 1, 1);
      expect(markAt(1, 1), kMarkX);
      expect(find.text(kTurnO), findsOneWidget);
    });
  });

  group('FR-004 AC2 — Ván mới sau khi kết thúc', () {
    testWidgets('test_FR_004_AC2_van_moi_xoa_ban_luot_X_khong_hoi_xac_nhan', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(
        isConfirmDialogOpen(),
        isFalse,
        reason: 'ván đã xong thì không cần xác nhận',
      );
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
      for (final t in _allResultTexts) {
        expect(find.text(t), findsNothing, reason: 'còn thông báo "$t"');
      }
      expectHighlighted(const []);
    });

    testWidgets('test_FR_004_AC2_van_moi_cung_che_do_cung_loai_ban', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _draw);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      // Cùng loại bàn: đúng 9 ô 3×3.
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          expect(find.byKey(cellKey(x, y)), findsOneWidget);
        }
      }
      expect(find.byKey(cellKey(3, 0)), findsNothing);
      // Cùng chế độ 2 người: X vẫn đi trước, thông báo kiểu "X thắng".
      await playMoves(tester, _oWinsAntiDiag);
      expectOnlyResult(kOWins);
    });
  });

  group('FR-004 AC3 — Ván mới giữa chừng', () {
    testWidgets('test_FR_004_AC3_van_moi_giua_chung_hoi_xac_nhan', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
      ]);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isTrue);
      // Chưa xoá bàn khi chưa xác nhận.
      expect(markAt(1, 1), kMarkX);
      expect(markAt(0, 0), kMarkO);
    });

    testWidgets('test_FR_004_AC3_huy_thi_ban_giu_nguyen', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
        [2, 2],
      ]);
      final before = boardSnapshot();
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kCancel));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isFalse);
      expect(boardSnapshot(), before);
      expect(find.text(kTurnO), findsOneWidget);
    });

    testWidgets('test_FR_004_AC3_dong_y_thi_xoa_ban_luot_X', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
        [2, 2],
      ]);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isFalse);
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
      expect(
        find.byKey(cellKey(0, 0)),
        findsOneWidget,
        reason: 'vẫn ở màn ván',
      );
    });
  });

  group('FR-004 AC4 — chỉ hiện kết quả ván vừa xong', () {
    testWidgets('test_FR_004_AC4_khong_dem_ti_so_khong_giu_ket_qua_van_cu', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      expectOnlyResult(kXWins);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await playMoves(tester, _oWinsAntiDiag);
      expectOnlyResult(kOWins);
      expect(find.text(kXWins), findsNothing, reason: 'không giữ kết quả cũ');
      expect(
        find.textContaining(
          RegExp(
            r'tỉ số|tỷ số|lịch sử|\d+\s*[-:–]\s*\d+|thắng\s*:?\s*\d',
            caseSensitive: false,
          ),
        ),
        findsNothing,
        reason: 'không đếm số ván thắng, không có lịch sử',
      );
    });
  });

  group('FR-004 AC6 — không khôi phục ván offline', () {
    testWidgets('test_FR_004_AC6_mo_lai_app_vao_man_chinh_van_cu_mat', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
      ]);
      // "Tắt hẳn app": gỡ toàn bộ cây widget rồi dựng lại từ đầu, giữ nguyên
      // dữ liệu shared_preferences.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await pumpApp(tester, prefs: null);
      expect(isOnHomeScreen(), isTrue);
      expect(find.byKey(cellKey(1, 1)), findsNothing);
      // Vào lại 2 người cùng máy là ván mới.
      await openTwoPlayer3x3(tester);
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
    });

    testWidgets('test_FR_004_AC6_choi_offline_khong_luu_gi_ngoai_cai_dat', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
        [2, 2],
      ]);
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final keys = prefs.getKeys();
      expect(
        keys.where((k) => !k.startsWith('settings.')),
        isEmpty,
        reason: 'chỉ được có khoá settings.* (data-model §1.4), có: $keys',
      );
      // Vẫn ở ván để chắc test chạy qua màn ván thật.
      expect(markAt(2, 2), kMarkX);
    });
  });

  group('FR-005 AC2 — không có mạng', () {
    testWidgets('test_FR_005_AC2_khong_mang_van_choi_tron_van', (tester) async {
      final previous = HttpOverrides.current;
      final noNet = _NoNetworkOverrides();
      HttpOverrides.global = noNet;
      addTearDown(() => HttpOverrides.global = previous);

      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      expectOnlyResult(kXWins);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await playMoves(tester, _draw);
      expectOnlyResult(kDraw);
      expect(noNet.attempts, 0, reason: 'chế độ offline không được gọi mạng');
      expect(tester.takeException(), isNull);
    });
  });
}

/// 2 ô cho O ngoài đường thắng của X. O chỉ có 2 quân nên không thể thắng
/// trước khi X đặt quân thứ 3.
List<List<int>> _pickTwoNonWinning(List<List<int>> free) => [free[0], free[1]];
