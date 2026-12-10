// Phase 4 — bàn vô hạn ở chế độ 2 người cùng máy (widget test qua app thật).
// Yêu cầu: FR-001 AC2 (chọn Vô hạn → vào ván vô hạn); FR-003 AC1 (lượt X,
// căn giữa (0,0)), AC2–AC4 (thắng 5, 6+, 4 chưa thắng — trên giao diện), AC5
// (vuốt cuộn, chụm phóng trong 20–80 điểm ảnh), AC6 (vuốt không đặt quân), AC7
// (nút "Về nước cuối"), AC8 (không cuộn ra ngoài biên, đặt được ở biên), AC9
// (nút ẩn/tắt khi bàn trống); FR-004 AC1 (tô đường thắng, "X thắng" /
// "O thắng"), AC2 (Ván mới giữ bàn vô hạn), AC3 (bàn trống không hỏi); FR-005
// AC1 (hiện lượt), AC2 (không mạng); NFR-005 (300 quân vẫn vẽ và cuộn được —
// phần đo khung hình chạy ở integration_test tag `perf`).
// Điểm bám: test/helpers/ui_hooks.dart, ui_hooks_p4.dart.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p3.dart';
import '../helpers/app_harness_p4.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p4.dart';

Cell c(int x, int y) => (x: x, y: y);

/// Xen kẽ X, O.
List<List<int>> interleave(List<List<int>> xs, List<List<int>> os) => [
  for (var i = 0; i < xs.length || i < os.length; i++) ...[
    if (i < xs.length) xs[i],
    if (i < os.length) os[i],
  ],
];

Future<void> openTwoPlayerInf(WidgetTester tester) async {
  await pumpAppP3(tester);
  await openTwoPlayerInfinite(tester);
  expectInfiniteBoardShown();
}

/// Chỉ có đúng [text] trong 2 thông báo thắng của chế độ 2 người, không có
/// "Hòa" và không có dòng lượt.
void expectTwoPlayerResult(String text) {
  for (final t in [kXWins, kOWins]) {
    expect(find.text(t), t == text ? findsOneWidget : findsNothing);
  }
  expect(find.text(kDraw), findsNothing);
  expect(find.text(kTurnX), findsNothing);
  expect(find.text(kTurnO), findsNothing);
}

/// Đường thắng [line] được tô (nền ô khác nền ô thường), các ô [others]
/// không. So bằng ảnh chụp.
Future<void> expectInfWinLine(
  WidgetTester tester,
  List<List<int>> line,
  List<List<int>> others,
) async {
  final board = infiniteBoard(tester);
  expect(board.winLine.toSet(), {
    for (final p in line) c(p[0], p[1]),
  }, reason: 'winLine của bàn');
  final shot = await captureBoard(tester);
  // Nền ô trống bình thường: lấy 1 ô trống xa đường thắng.
  final emptyBg = shot.background(cellRectOnScreen(tester, -3, -3));
  for (final p in line) {
    final bg = shot.background(cellRectOnScreen(tester, p[0], p[1]));
    expect(
      clearlyDifferent(bg, emptyBg),
      isTrue,
      reason: 'ô (${p[0]},${p[1]}) thuộc đường thắng phải tô nổi bật',
    );
  }
  for (final p in others) {
    final bg = shot.background(cellRectOnScreen(tester, p[0], p[1]));
    expect(
      clearlyDifferent(bg, emptyBg),
      isFalse,
      reason: 'ô (${p[0]},${p[1]}) không thuộc đường thắng',
    );
  }
}

class _NoNetworkOverrides extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw const SocketException('Không có mạng (test FR-005 AC2)');
  }
}

void main() {
  group('FR-001 AC2 — chọn Vô hạn thì vào ván vô hạn', () {
    testWidgets('test_FR_001_AC2_2_nguoi_chon_vo_han_vao_ban_vo_han', (
      tester,
    ) async {
      await pumpAppP3(tester);
      await openTwoPlayerInfinite(tester);
      expectInfiniteBoardShown();
      expect(infCells(tester), isEmpty);
      expect(find.text(kTurnX), findsOneWidget);
      expect(find.text(kNewGame), findsOneWidget);
    });

    testWidgets('test_FR_001_AC2_vo_han_quay_lai_khi_ban_trong_ve_man_chinh', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isFalse);
      expect(isOnHomeScreen(), isTrue);
    });

    testWidgets('test_FR_001_AC3_vo_han_van_dang_do_quay_lai_hoi_xac_nhan', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await tapInfCell(tester, 0, 0);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isTrue);
      await tester.tap(find.text(kCancel));
      await tester.pumpAndSettle();
      expect(infCells(tester), {c(0, 0): Mark.x});
      await pressSystemBack(tester);
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      expect(isOnHomeScreen(), isTrue);
    });
  });

  group('FR-003 AC1 — lượt X, căn giữa (0,0)', () {
    testWidgets('test_FR_003_AC1_mo_van_luot_X_va_o_0_0_o_giua_man_hinh', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      expect(find.text(kTurnX), findsOneWidget);
      expect(originOffsetFromCenter(tester), lessThanOrEqualTo(1.0));
      // Đủ thấy các ô −3 … 3 quanh (0,0) (ui_hooks_p4.dart).
      for (final (x, y) in [(-3, -3), (3, 3), (-3, 3), (3, -3)]) {
        expect(isCellFullyVisible(tester, x, y), isTrue, reason: 'ô ($x,$y)');
      }
    });

    testWidgets('test_FR_003_AC1_cham_o_0_0_dat_X_vao_dung_o_0_0', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await tester.tapAt(viewportRect(tester).center);
      await tester.pumpAndSettle();
      expect(infCells(tester), {c(0, 0): Mark.x});
      expect(infiniteBoard(tester).lastMove, c(0, 0));
      expect(find.text(kTurnO), findsOneWidget);
    });

    testWidgets('test_FR_003_AC1_cham_dung_toa_do_o_bat_ky_dat_vao_o_do', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(tester, const [
        [2, -1],
        [-3, 3],
        [0, 1],
      ]);
      expect(infCells(tester), {
        c(2, -1): Mark.x,
        c(-3, 3): Mark.o,
        c(0, 1): Mark.x,
      });
    });

    testWidgets('test_FR_003_AC1_quan_duoc_ve_ra_trong_o', (tester) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(tester, const [
        [0, 0],
        [1, 0],
      ]);
      final shot = await captureBoard(tester);
      expect(
        shot.markColor(cellRectOnScreen(tester, 0, 0)),
        isNotNull,
        reason: 'ô (0,0) phải có nét vẽ quân X',
      );
      expect(shot.markColor(cellRectOnScreen(tester, 1, 0)), isNotNull);
      expect(
        shot.markColor(cellRectOnScreen(tester, 2, 2)),
        isNull,
        reason: 'ô trống phải một màu',
      );
    });
  });

  group('FR-003 AC2–AC4 — thắng 5, 6+, 4 chưa thắng (giao diện)', () {
    testWidgets('test_FR_003_AC2_FR_004_AC1_X_5_ngang_thang_to_duong_thang', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      const line = [
        [-2, 0],
        [-1, 0],
        [0, 0],
        [1, 0],
        [2, 0],
      ];
      await playInfMoves(
        tester,
        interleave(line, const [
          [-2, 1],
          [-1, 1],
          [0, 1],
          [1, 1],
        ]),
      );
      expectTwoPlayerResult(kXWins);
      await expectInfWinLine(tester, line, const [
        [-2, 1],
        [0, 1],
        [3, 0],
      ]);
    });

    testWidgets('test_FR_003_AC2_FR_004_AC1_O_5_cheo_thang_hien_O_thang', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      const line = [
        [-2, -2],
        [-1, -1],
        [0, 0],
        [1, 1],
        [2, 2],
      ];
      await playInfMoves(
        tester,
        interleave(const [
          [3, -3],
          [3, -2],
          [-3, 2],
          [-3, 0],
          [3, 0],
        ], line),
      );
      expectTwoPlayerResult(kOWins);
      await expectInfWinLine(tester, line, const [
        [3, -3],
        [-3, 2],
      ]);
    });

    testWidgets('test_FR_003_AC3_FR_004_AC1_6_quan_doc_thang_to_du_6_o', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(
        tester,
        interleave(
          const [
            [0, -3],
            [0, -2],
            [0, -1],
            [0, 1],
            [0, 2],
            [0, 0],
          ],
          const [
            [2, -3],
            [2, -2],
            [2, -1],
            [2, 1],
            [2, 2],
          ],
        ),
      );
      expectTwoPlayerResult(kXWins);
      await expectInfWinLine(
        tester,
        const [
          [0, -3],
          [0, -2],
          [0, -1],
          [0, 0],
          [0, 1],
          [0, 2],
        ],
        const [
          [2, 0],
          [2, 1],
        ],
      );
    });

    testWidgets('test_FR_003_AC4_4_quan_lien_chua_thang_van_den_luot_O', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(
        tester,
        interleave(
          const [
            [-1, 0],
            [0, 0],
            [1, 0],
            [2, 0],
          ],
          const [
            [-1, 2],
            [0, 2],
            [1, 2],
          ],
        ),
      );
      expect(find.text(kTurnO), findsOneWidget);
      expect(find.text(kXWins), findsNothing);
      expect(infiniteBoard(tester).winLine, isEmpty);
    });

    testWidgets('test_FR_004_AC1_vo_han_van_xong_cham_o_trong_khong_dat', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(
        tester,
        interleave(
          const [
            [-2, 0],
            [-1, 0],
            [0, 0],
            [1, 0],
            [2, 0],
          ],
          const [
            [-2, 1],
            [-1, 1],
            [0, 1],
            [1, 1],
          ],
        ),
      );
      final before = Map.of(infCells(tester));
      await tapInfCell(tester, 0, -2);
      expect(infCells(tester), before);
      expectTwoPlayerResult(kXWins);
    });
  });

  group('FR-005 AC1 — luôn hiện lượt X / O', () {
    testWidgets('test_FR_005_AC1_vo_han_luot_doi_sau_moi_nuoc', (tester) async {
      await openTwoPlayerInf(tester);
      expect(find.text(kTurnX), findsOneWidget);
      expect(find.text(kTurnO), findsNothing);
      await tapInfCell(tester, 0, 0);
      expect(find.text(kTurnO), findsOneWidget);
      expect(find.text(kTurnX), findsNothing);
      await tapInfCell(tester, 1, 1);
      expect(find.text(kTurnX), findsOneWidget);
      // Chạm ô đã có quân: không đổi lượt, không đổi bàn.
      await tapInfCell(tester, 1, 1);
      expect(find.text(kTurnX), findsOneWidget);
      expect(infCells(tester).length, 2);
    });

    testWidgets('test_FR_005_AC2_vo_han_khong_mang_choi_tron_van', (
      tester,
    ) async {
      final net = _NoNetworkOverrides();
      await HttpOverrides.runZoned(() async {
        await openTwoPlayerInf(tester);
        await playInfMoves(
          tester,
          interleave(
            const [
              [0, -2],
              [0, -1],
              [0, 0],
              [0, 1],
              [0, 2],
            ],
            const [
              [1, -2],
              [1, -1],
              [1, 0],
              [1, 1],
            ],
          ),
        );
      }, createHttpClient: net.createHttpClient);
      expectTwoPlayerResult(kXWins);
      expect(net.attempts, 0, reason: 'không được gọi mạng');
    });
  });

  group('FR-003 AC5 — vuốt cuộn, chụm phóng trong giới hạn', () {
    testWidgets('test_FR_003_AC5_vuot_1_ngon_bang_cuon_theo_tay', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      final before = cellRectOnScreen(tester, 0, 0).center;
      await dragBoard(tester, const Offset(-150, 0));
      final after = cellRectOnScreen(tester, 0, 0).center;
      expect(after.dx, lessThan(before.dx - 100), reason: 'bàn phải cuộn trái');
      expect((after.dy - before.dy).abs(), lessThan(5));
      await dragBoard(tester, const Offset(0, 160));
      final after2 = cellRectOnScreen(tester, 0, 0).center;
      expect(after2.dy, greaterThan(after.dy + 100), reason: 'cuộn xuống');
      expect(infCells(tester), isEmpty, reason: 'vuốt không đặt quân');
    });

    testWidgets('test_FR_003_AC5_co_o_luc_mo_van_trong_khoang_20_80', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      expect(displayedCellSize(tester), inInclusiveRange(20, 80));
    });

    testWidgets('test_FR_003_AC5_mo_2_ngon_phong_to_toi_da_80_diem_anh', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      final start = displayedCellSize(tester);
      await pinchBoard(tester, 120);
      expect(displayedCellSize(tester), greaterThan(start), reason: 'to hơn');
      for (var i = 0; i < 6; i++) {
        await pinchBoard(tester, 250);
        expect(displayedCellSize(tester), lessThanOrEqualTo(80.5));
      }
      expect(
        displayedCellSize(tester),
        greaterThanOrEqualTo(75),
        reason: 'phóng hết mức phải tới gần 80 điểm ảnh',
      );
    });

    testWidgets('test_FR_003_AC5_chum_2_ngon_thu_nho_toi_thieu_20_diem_anh', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      final start = displayedCellSize(tester);
      await pinchBoard(tester, -40);
      expect(displayedCellSize(tester), lessThan(start), reason: 'nhỏ hơn');
      for (var i = 0; i < 6; i++) {
        await pinchBoard(tester, -50);
        expect(displayedCellSize(tester), greaterThanOrEqualTo(19.5));
      }
      expect(
        displayedCellSize(tester),
        lessThanOrEqualTo(25),
        reason: 'thu hết mức phải tới gần 20 điểm ảnh',
      );
    });

    testWidgets('test_FR_003_AC5_chum_khong_dat_quan_va_van_cham_dung_o', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await pinchBoard(tester, 200);
      expect(infCells(tester), isEmpty, reason: 'chụm/mở không đặt quân');
      // Sau khi phóng, chạm vẫn trúng đúng ô.
      await tapInfCell(tester, 1, -1);
      expect(infCells(tester), {c(1, -1): Mark.x});
      await pinchBoard(tester, -120);
      await tapInfCell(tester, -2, 2);
      expect(infCells(tester)[c(-2, 2)], Mark.o);
    });
  });

  group('FR-003 AC6 — vuốt không đặt quân', () {
    testWidgets('test_FR_003_AC6_vuot_bat_dau_tren_o_trong_khong_dat_quan', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      final start = cellRectOnScreen(tester, 1, 1).center;
      for (final d in const [
        Offset(0, 120),
        Offset(-120, 0),
        Offset(80, -80),
        Offset(40, 0),
      ]) {
        await tester.dragFrom(start, d);
        await tester.pumpAndSettle();
      }
      expect(infCells(tester), isEmpty);
      expect(find.text(kTurnX), findsOneWidget);
    });

    testWidgets('test_FR_003_AC6_vuot_nhanh_fling_khong_dat_quan', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await tester.flingFrom(
        viewportRect(tester).center,
        const Offset(-200, 50),
        2000,
      );
      await tester.pumpAndSettle();
      expect(infCells(tester), isEmpty);
    });

    testWidgets('test_FR_003_AC6_cham_sau_khi_vuot_van_dat_dung_1_quan', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await dragBoard(tester, const Offset(60, 90));
      await tapInfCell(tester, 0, 0);
      expect(infCells(tester), {c(0, 0): Mark.x});
    });
  });

  group('FR-003 AC7, AC9 — nút "Về nước cuối"', () {
    testWidgets('test_FR_003_AC9_ban_trong_nut_an_hoac_tat', (tester) async {
      await openTwoPlayerInf(tester);
      expect(isLastMoveButtonHiddenOrDisabled(tester), isTrue);
    });

    testWidgets('test_FR_003_AC9_ban_trong_bam_nut_khong_co_tac_dung', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await dragBoard(tester, const Offset(-300, 200));
      final before = boardMatrix(tester);
      if (lastMoveButton.evaluate().isNotEmpty) {
        await tester.tap(lastMoveButton, warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(boardMatrix(tester), before, reason: 'bàn không được cuộn');
      expect(infCells(tester), isEmpty);
    });

    testWidgets('test_FR_003_AC9_van_moi_ban_trong_lai_nut_an_hoac_tat', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await tapInfCell(tester, 0, 0);
      expect(isLastMoveButtonEnabled(tester), isTrue);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      expect(infCells(tester), isEmpty);
      expect(isLastMoveButtonHiddenOrDisabled(tester), isTrue);
    });

    testWidgets('test_FR_003_AC7_co_quan_nut_bat_va_cuon_toi_quan_vua_dat', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(tester, const [
        [0, 0],
        [2, -1],
      ]);
      expect(isLastMoveButtonEnabled(tester), isTrue);
      // Cuộn thật xa để quân vừa đặt ra khỏi màn hình.
      for (var i = 0; i < 4; i++) {
        await dragBoard(tester, const Offset(-300, -300));
      }
      expect(isCellFullyVisible(tester, 2, -1), isFalse);
      await tester.tap(lastMoveButton);
      await tester.pumpAndSettle();
      expect(
        isCellFullyVisible(tester, 2, -1),
        isTrue,
        reason: 'phải cuộn tới quân vừa đặt (2,-1)',
      );
      expect(infCells(tester).length, 2, reason: 'bấm nút không đặt quân');
    });

    testWidgets('test_FR_003_AC7_nut_di_toi_nuoc_cuoi_khong_phai_nuoc_dau', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(tester, const [
        [0, 0],
        [1, 0],
        [-3, 3],
      ]);
      // Đi xa về phía đối diện quân cuối (−3,3).
      for (var i = 0; i < 4; i++) {
        await dragBoard(tester, const Offset(300, -300));
      }
      await ensureCellVisible(tester, 40, -10);
      expect(isCellFullyVisible(tester, -3, 3), isFalse);
      await tester.tap(lastMoveButton);
      await tester.pumpAndSettle();
      expect(isCellFullyVisible(tester, -3, 3), isTrue);
    });

    testWidgets('test_FR_003_AC7_nut_van_dung_duoc_khi_van_da_ket_thuc', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(
        tester,
        interleave(
          const [
            [-2, 0],
            [-1, 0],
            [0, 0],
            [1, 0],
            [2, 0],
          ],
          const [
            [-2, 1],
            [-1, 1],
            [0, 1],
            [1, 1],
          ],
        ),
      );
      await dragBoard(tester, const Offset(-300, 300));
      await dragBoard(tester, const Offset(-300, 300));
      await tester.tap(lastMoveButton);
      await tester.pumpAndSettle();
      expect(isCellFullyVisible(tester, 2, 0), isTrue);
    });
  });

  group('FR-003 AC8 — không cuộn ra ngoài vùng −10 000 … 10 000', () {
    Future<void> pushTowards(WidgetTester tester, Offset dir) async {
      // Thu nhỏ hết mức rồi vuốt rất mạnh nhiều lần về một phía.
      for (var i = 0; i < 4; i++) {
        await pinchBoard(tester, -60);
      }
      for (var i = 0; i < 6; i++) {
        await dragBoard(tester, dir * 1e6);
        final v = visibleSceneRect(tester);
        expect(v.left, greaterThanOrEqualTo(kSceneRect.left - 0.5));
        expect(v.top, greaterThanOrEqualTo(kSceneRect.top - 0.5));
        expect(v.right, lessThanOrEqualTo(kSceneRect.right + 0.5));
        expect(v.bottom, lessThanOrEqualTo(kSceneRect.bottom + 0.5));
      }
    }

    testWidgets('test_FR_003_AC8_keo_manh_sang_phai_dung_o_bien_10000', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      // Ngón tay kéo sang trái → nhìn về phía x dương.
      await pushTowards(tester, const Offset(-1, 0));
      final v = visibleSceneRect(tester);
      expect(
        (v.right - kSceneRect.right).abs(),
        lessThanOrEqualTo(1),
        reason: 'mép phải vùng nhìn phải chạm biên x = 10 000',
      );
      // Ô biên x = 10 000 đặt được, nằm sát mép phải.
      final y =
          ((v.center.dy / kInfiniteCellExtent).floor()) - kInfiniteMaxCoord;
      await tapInfCell(tester, kInfiniteMaxCoord, y);
      expect(infCells(tester), {c(kInfiniteMaxCoord, y): Mark.x});
      expect(
        (cellRectOnScreen(tester, kInfiniteMaxCoord, y).right -
                viewportRect(tester).right)
            .abs(),
        lessThanOrEqualTo(1),
      );
    });

    testWidgets('test_FR_003_AC8_keo_manh_len_tren_trai_dung_o_goc_am', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      // Ngón tay kéo xuống-phải → nhìn về góc (−10 000, −10 000).
      await pushTowards(tester, const Offset(0.7, 0.7));
      final v = visibleSceneRect(tester);
      expect(v.left.abs(), lessThanOrEqualTo(1));
      expect(v.top.abs(), lessThanOrEqualTo(1));
      await tapInfCell(tester, -kInfiniteMaxCoord, -kInfiniteMaxCoord);
      expect(infCells(tester), {
        c(-kInfiniteMaxCoord, -kInfiniteMaxCoord): Mark.x,
      });
    });

    testWidgets('test_FR_003_AC8_keo_manh_xuong_duoi_dung_o_bien_y_10000', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await pushTowards(tester, const Offset(0, -1));
      final v = visibleSceneRect(tester);
      expect((v.bottom - kSceneRect.bottom).abs(), lessThanOrEqualTo(1));
    });

    testWidgets('test_FR_003_AC8_chum_khi_dang_o_bien_van_khong_vuot_bien', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await pushTowards(tester, const Offset(-1, -1));
      await pinchBoard(tester, 200);
      await pinchBoard(tester, -200);
      final v = visibleSceneRect(tester);
      expect(v.right, lessThanOrEqualTo(kSceneRect.right + 0.5));
      expect(v.bottom, lessThanOrEqualTo(kSceneRect.bottom + 0.5));
    });
  });

  group('FR-004 AC2, AC3 — Ván mới trên bàn vô hạn', () {
    testWidgets('test_FR_004_AC2_vo_han_van_moi_giu_ban_vo_han_va_can_giua', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(
        tester,
        interleave(
          const [
            [-2, 0],
            [-1, 0],
            [0, 0],
            [1, 0],
            [2, 0],
          ],
          const [
            [-2, 1],
            [-1, 1],
            [0, 1],
            [1, 1],
          ],
        ),
      );
      expectTwoPlayerResult(kXWins);
      await dragBoard(tester, const Offset(-200, 120));
      // Ván đã kết thúc → Ván mới không hỏi.
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isFalse);
      expectInfiniteBoardShown();
      expect(infCells(tester), isEmpty);
      expect(infiniteBoard(tester).winLine, isEmpty);
      expect(find.text(kTurnX), findsOneWidget);
      expect(find.text(kXWins), findsNothing);
      expect(
        originOffsetFromCenter(tester),
        lessThanOrEqualTo(1.0),
        reason: 'ván mới bắt đầu căn giữa (0,0) (FR-003 AC1)',
      );
      // Ván mới chơi được bình thường.
      await tapInfCell(tester, 5, 5);
      expect(infCells(tester), {c(5, 5): Mark.x});
    });

    testWidgets('test_FR_004_AC3_vo_han_van_dang_do_van_moi_hoi_huy_giu_ban', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await playInfMoves(tester, const [
        [0, 0],
        [1, 1],
      ]);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isTrue);
      await tester.tap(find.text(kCancel));
      await tester.pumpAndSettle();
      expect(infCells(tester), {c(0, 0): Mark.x, c(1, 1): Mark.o});
    });

    testWidgets('test_FR_004_AC3_vo_han_ban_trong_van_moi_khong_hoi', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isFalse);
      expect(infCells(tester), isEmpty);
    });
  });

  group('NFR-005 — bàn 300 quân (phần chạy được trong CI)', () {
    testWidgets('test_NFR_005_ban_300_quan_van_ve_cuon_phong_va_cham_dung', (
      tester,
    ) async {
      await openTwoPlayerInf(tester);
      // Mẫu ((x + 2y) mod 4 < 2) không có quá 2 quân liền → ván không kết
      // thúc trong 300 nước.
      final xs = <List<int>>[], os = <List<int>>[];
      for (var y = -7; y < 8; y++) {
        for (var x = -10; x < 10; x++) {
          ((x + 2 * y) % 4 < 2 ? xs : os).add([x, y]);
        }
      }
      expect(xs.length + os.length, 300);
      await playInfMoves(tester, interleave(xs, os));
      expect(infCells(tester).length, 300);
      expect(find.text(kTurnX), findsOneWidget);
      await dragBoard(tester, const Offset(-250, 120));
      await pinchBoard(tester, -100);
      await pinchBoard(tester, 150);
      expect(tester.takeException(), isNull);
      await tapInfCell(tester, 12, 0);
      expect(infCells(tester)[c(12, 0)], Mark.x);
      expect(infCells(tester).length, 301);
    });
  });
}
