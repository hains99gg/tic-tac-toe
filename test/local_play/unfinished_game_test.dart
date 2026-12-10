// Phase 2 — phần mới của spec v1.4 (G1, G2 của converge phase 1): chỉ hỏi
// xác nhận khi có "ván đang dở" (đã có ít nhất 1 quân và chưa kết thúc).
// Yêu cầu: FR-001 AC3 (offline: quay lại khi bàn trống hoặc ván đã kết thúc
// → về màn chính, không hỏi); FR-004 AC3 (Ván mới khi bàn trống → không hỏi,
// bàn vẫn trống).
// Ghi chú: code phase 1 đã làm đúng hai điểm này (converge-report mục 3.1),
// nên các test ở file này xanh ngay; chúng khoá lại hành vi đã chốt.
// Điểm bám: test/helpers/ui_hooks.dart.

import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/ui_hooks.dart';

const _xWinsRow0 = [
  [0, 0],
  [0, 1],
  [1, 0],
  [1, 1],
  [2, 0],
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

void main() {
  group('FR-004 AC3 — Ván mới khi bàn trống (G1)', () {
    testWidgets('test_FR_004_AC3_ban_trong_bam_van_moi_khong_hoi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isFalse, reason: 'bàn trống không hỏi');
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
      expect(find.byKey(cellKey(0, 0)), findsOneWidget, reason: 'vẫn ở ván');
    });

    testWidgets('test_FR_004_AC3_vua_dong_y_van_moi_bam_tiep_khong_hoi_lai', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      expect(boardSnapshot(), '.........');
      // Bàn đã trống lại: bấm Ván mới lần nữa không hỏi.
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isFalse);
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
    });

    testWidgets('test_FR_004_AC3_ban_trong_bam_van_moi_roi_choi_binh_thuong', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await tapCell(tester, 2, 2);
      expect(markAt(2, 2), kMarkX);
      expect(find.text(kTurnO), findsOneWidget);
    });

    testWidgets('test_FR_004_AC3_co_1_quan_la_van_dang_do_van_hoi', (
      tester,
    ) async {
      // Biên của định nghĩa "ván đang dở": đúng 1 quân thì phải hỏi.
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 0, 0);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      expect(isConfirmDialogOpen(), isTrue);
      expect(markAt(0, 0), kMarkX);
    });
  });

  group('FR-001 AC3 — quay lại khi không có ván đang dở (G2)', () {
    testWidgets('test_FR_001_AC3_ban_trong_quay_lai_ve_man_chinh_khong_hoi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isFalse);
      expect(isOnHomeScreen(), isTrue);
      expect(find.byKey(cellKey(0, 0)), findsNothing);
    });

    testWidgets('test_FR_001_AC3_da_thang_quay_lai_ve_man_chinh_khong_hoi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      expect(find.text(kXWins), findsOneWidget);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isFalse);
      expect(isOnHomeScreen(), isTrue);
      expect(find.text(kXWins), findsNothing);
    });

    testWidgets('test_FR_001_AC3_hoa_quay_lai_ve_man_chinh_khong_hoi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _draw);
      expect(find.text(kDraw), findsOneWidget);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isFalse);
      expect(isOnHomeScreen(), isTrue);
    });

    testWidgets(
      'test_FR_001_AC3_van_moi_sau_khi_thang_roi_quay_lai_khong_hoi',
      (tester) async {
        await pumpApp(tester);
        await openTwoPlayer3x3(tester);
        await playMoves(tester, _xWinsRow0);
        await tester.tap(find.text(kNewGame));
        await tester.pumpAndSettle();
        await pressSystemBack(tester);
        expect(isConfirmDialogOpen(), isFalse);
        expect(isOnHomeScreen(), isTrue);
      },
    );

    testWidgets('test_FR_001_AC3_thang_roi_quay_lai_vao_lai_la_van_moi', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      await pressSystemBack(tester);
      await openTwoPlayer3x3(tester);
      expect(boardSnapshot(), '.........');
      expect(find.text(kTurnX), findsOneWidget);
      expect(find.text(kXWins), findsNothing);
    });
  });
}
