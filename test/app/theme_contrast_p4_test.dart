// Phase 4 — mọi chữ đọc rõ ở cả 2 chế độ sáng và tối (FR-014 AC4), cho các
// màn chưa được đo: màn thiết lập đấu máy và màn ván đấu máy 3×3 (chuyển từ
// converge phase 3), màn ván bàn vô hạn (2 người và đấu máy), quân X/O và lớp
// tô đường thắng vẽ trên bàn vô hạn.
// Cách đo chữ: dùng lại `lowContrastTexts` của app/theme_contrast_test.dart
// (đã khoá ở phase 2). Quân trên bàn vô hạn vẽ bằng `CustomPainter` nên đo
// bằng ảnh chụp (app_harness_p4.dart).

import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness_p3.dart';
import '../helpers/app_harness_p4.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p2.dart';
import '../helpers/ui_hooks_p3.dart';
import '../helpers/ui_hooks_p4.dart';
import 'theme_contrast_test.dart' show lowContrastTexts;

const themes = ['light', 'dark'];

/// Chữ tương phản thấp, bỏ chữ của nút "Về nước cuối" khi nút đang tắt (WCAG
/// không tính thành phần giao diện đang tắt).
List<String> _bad(WidgetTester tester) {
  final disabled = isLastMoveButtonHiddenOrDisabled(tester);
  return lowContrastTexts(tester)
      .where((s) => !(disabled && s.startsWith('"$kGoToLastMove"')))
      .toList();
}

void _check(WidgetTester tester, String theme, String screen) {
  expect(_bad(tester), isEmpty, reason: '[$theme] $screen: chữ < 4.5:1');
}

void main() {
  for (final theme in themes) {
    testWidgets('test_FR_014_AC4_${theme}_man_thiet_lap_dau_may', (
      tester,
    ) async {
      await pumpAppP3(tester, prefs: {kPrefTheme: theme});
      await openVsAiSetup(tester);
      _check(tester, theme, 'thiết lập đấu máy (mặc định)');
      await tapOption(tester, kLevelHard);
      await tapOption(tester, kSideSecond);
      _check(tester, theme, 'thiết lập đấu máy (Khó, Đi sau)');
      await tapOption(tester, kLevelEasy);
      _check(tester, theme, 'thiết lập đấu máy (Dễ)');
    });

    testWidgets('test_FR_014_AC4_${theme}_man_van_dau_may_3x3', (tester) async {
      await pumpAppP3(
        tester,
        prefs: {kPrefTheme: theme},
        aiFactory: RecordingAiFactory(
          () => ScriptedAi(const [
            [0, 1],
            [1, 1],
            [2, 2],
          ]),
        ),
      );
      await openVsAi3x3(tester);
      _check(tester, theme, 'ván đấu máy 3×3 trống ("Bạn: X · Máy: O")');
      await humanMoves(tester, const [
        [0, 0],
        [1, 0],
        [2, 0],
      ]);
      expect(find.text(kYouWin), findsOneWidget);
      _check(tester, theme, 'ván đấu máy 3×3 "Bạn thắng"');
    });

    testWidgets('test_FR_014_AC4_${theme}_man_van_dau_may_3x3_may_thang', (
      tester,
    ) async {
      await pumpAppP3(
        tester,
        prefs: {kPrefTheme: theme},
        aiFactory: RecordingAiFactory(
          () => ScriptedAi(const [
            [0, 0],
            [1, 0],
            [2, 0],
          ]),
        ),
      );
      await openVsAi3x3(tester, side: kSideSecond);
      _check(tester, theme, 'ván đấu máy 3×3, người cầm O');
      await humanMoves(tester, const [
        [1, 1],
        [2, 2],
      ]);
      expect(find.text(kAiWins), findsOneWidget);
      _check(tester, theme, 'ván đấu máy 3×3 "Máy thắng"');
    });

    testWidgets('test_FR_014_AC4_${theme}_ban_vo_han_2_nguoi_chu', (
      tester,
    ) async {
      await pumpAppP3(tester, prefs: {kPrefTheme: theme});
      await openTwoPlayerInfinite(tester);
      _check(tester, theme, 'bàn vô hạn trống');
      await playInfMoves(tester, const [
        [0, 0],
        [0, 1],
      ]);
      _check(tester, theme, 'bàn vô hạn có quân');
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      _check(tester, theme, 'hộp xác nhận trên bàn vô hạn');
      await tester.tap(find.text(kConfirm));
      await tester.pumpAndSettle();
      await playInfMoves(tester, const [
        [-2, 0],
        [-2, 1],
        [-1, 0],
        [-1, 1],
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
      ]);
      expect(find.text(kXWins), findsOneWidget);
      _check(tester, theme, 'bàn vô hạn "X thắng"');
    });

    testWidgets('test_FR_014_AC4_${theme}_ban_vo_han_dau_may_chu', (
      tester,
    ) async {
      await pumpAppP3(
        tester,
        prefs: {kPrefTheme: theme},
        aiFactory: infScripted(const [
          [-2, 2],
          [-1, 2],
          [0, 2],
          [1, 2],
        ]),
      );
      await openVsAiInfiniteSetup(tester);
      _check(tester, theme, 'thiết lập đấu máy bàn vô hạn');
      await pressStart(tester);
      await waitForAi(tester);
      _check(tester, theme, 'ván đấu máy bàn vô hạn');
      for (var x = -2; x <= 2; x++) {
        await humanInfMove(tester, x, 0);
      }
      expect(find.text(kYouWin), findsOneWidget);
      _check(tester, theme, 'ván đấu máy bàn vô hạn "Bạn thắng"');
    });

    testWidgets('test_FR_014_AC4_${theme}_quan_X_O_tren_ban_vo_han', (
      tester,
    ) async {
      await pumpAppP3(tester, prefs: {kPrefTheme: theme});
      await openTwoPlayerInfinite(tester);
      await playInfMoves(tester, const [
        [-2, 0],
        [-2, 1],
        [-1, 0],
        [-1, 1],
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
      ]);
      final shot = await captureBoard(tester);
      // Quân X trên nền tô đường thắng, quân O trên nền ô thường.
      for (final (x, y, what) in [
        (0, 0, 'X trên đường thắng'),
        (-2, 0, 'X trên đường thắng'),
        (0, 1, 'O trên ô thường'),
        (1, 1, 'O trên ô thường'),
      ]) {
        final r = cellRectOnScreen(tester, x, y);
        final bg = shot.background(r);
        final mark = shot.markColor(r);
        expect(mark, isNotNull, reason: '[$theme] ($x,$y) phải có quân');
        expect(
          contrastOf(mark!, bg),
          greaterThanOrEqualTo(4.5),
          reason: '[$theme] $what ($x,$y)',
        );
      }
    });
  }
}
