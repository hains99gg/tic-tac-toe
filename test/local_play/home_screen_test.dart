// Phase 1 — màn hình chính, chọn loại bàn, quay lại khi đang trong ván.
// Yêu cầu: FR-001 AC1, AC2 (đấu máy và 2 người; vào ván 3×3), AC3 (offline).
// Điểm bám UI: test/helpers/ui_hooks.dart.

import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/ui_hooks.dart';

void main() {
  group('FR-001 AC1 — màn hình chính', () {
    testWidgets('test_FR_001_AC1_man_chinh_co_3_che_do_va_nut_cai_dat', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.text(kModeVsAi), findsOneWidget);
      expect(find.text(kModeTwoPlayer), findsOneWidget);
      expect(find.text(kModeOnline), findsOneWidget);
      final settings =
          find.text(kSettings).evaluate().length +
          find.byTooltip(kSettings).evaluate().length;
      expect(settings, greaterThanOrEqualTo(1), reason: 'thiếu nút Cài đặt');
      // Màn chính chưa có bàn cờ.
      expect(find.byKey(cellKey(0, 0)), findsNothing);
    });
  });

  group('FR-001 AC2 — chọn loại bàn trước khi vào ván', () {
    testWidgets(
      'test_FR_001_AC2_2_nguoi_cung_may_hien_lua_chon_3x3_va_vo_han',
      (tester) async {
        await pumpApp(tester);
        await tester.tap(find.text(kModeTwoPlayer));
        await tester.pumpAndSettle();
        expect(find.textContaining(kBoard3x3), findsOneWidget);
        expect(find.textContaining(kBoardInfinite), findsOneWidget);
        // Chưa vào ván khi chưa chọn bàn.
        expect(find.byKey(cellKey(0, 0)), findsNothing);
      },
    );

    testWidgets('test_FR_001_AC2_dau_voi_may_hien_lua_chon_3x3_va_vo_han', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text(kModeVsAi));
      await tester.pumpAndSettle();
      expect(find.textContaining(kBoard3x3), findsOneWidget);
      expect(find.textContaining(kBoardInfinite), findsOneWidget);
      expect(find.byKey(cellKey(0, 0)), findsNothing);
    });

    testWidgets('test_FR_001_AC2_chon_3x3_vao_van_co_dung_9_o', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          expect(find.byKey(cellKey(x, y)), findsOneWidget, reason: '($x,$y)');
        }
      }
      expect(find.byKey(cellKey(3, 0)), findsNothing);
      expect(find.byKey(cellKey(0, 3)), findsNothing);
      expect(find.byKey(cellKey(-1, 0)), findsNothing);
      expect(boardSnapshot(), '.........');
    });
  });

  group('FR-001 AC3 — quay lại khi đang trong ván (offline)', () {
    testWidgets('test_FR_001_AC3_quay_lai_trong_van_hoi_xac_nhan', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isTrue, reason: 'phải hỏi xác nhận');
      // Vẫn chưa rời màn ván.
      expect(find.byKey(cellKey(1, 1)), findsOneWidget);
    });

    testWidgets('test_FR_001_AC3_huy_thi_o_lai_van_khong_doi_gi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, [
        [1, 1],
        [0, 0],
        [2, 2],
      ]);
      final before = boardSnapshot();
      expect(before, 'O...X...X');
      expect(find.text(kTurnO), findsOneWidget);

      await pressSystemBack(tester);
      await tester.tap(find.text(kCancel));
      await tester.pumpAndSettle();

      expect(isConfirmDialogOpen(), isFalse);
      expect(isOnHomeScreen(), isFalse);
      expect(boardSnapshot(), before);
      expect(find.text(kTurnO), findsOneWidget);
      // Vẫn chơi tiếp được: lượt O.
      await tapCell(tester, 2, 0);
      expect(markAt(2, 0), kMarkO);
    });

    testWidgets('test_FR_001_AC3_dong_y_thi_ve_man_hinh_chinh', (tester) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      await pressSystemBack(tester);
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();

      expect(isOnHomeScreen(), isTrue);
      expect(find.text(kModeOnline), findsOneWidget);
      expect(find.byKey(cellKey(1, 1)), findsNothing);
    });

    testWidgets('test_FR_001_AC3_dong_y_roi_vao_lai_la_van_moi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, [
        [1, 1],
        [0, 0],
      ]);
      await pressSystemBack(tester);
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      await openTwoPlayer3x3(tester);
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
    });
  });
}
