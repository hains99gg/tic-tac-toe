// Hàm dùng chung cho widget test: dựng app thật, đi tới ván, đọc bàn cờ.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tic_tac_toe/app/app.dart';

import 'ui_hooks.dart';

/// Dựng app như khi mở lần đầu, trên màn hình cỡ điện thoại dọc.
/// [prefs]: giá trị `shared_preferences` có sẵn; `null` = không đụng tới
/// (giữ dữ liệu của lần mở trước trong cùng test).
Future<void> pumpApp(
  WidgetTester tester, {
  Map<String, Object>? prefs = const {},
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  if (prefs != null) {
    SharedPreferences.setMockInitialValues(prefs);
  }
  await tester.pumpWidget(const ProviderScope(child: TicTacToeApp()));
  await tester.pumpAndSettle();
}

/// Từ màn hình chính: 2 người cùng máy → 3×3 → màn ván.
Future<void> openTwoPlayer3x3(WidgetTester tester) async {
  await tester.tap(find.text(kModeTwoPlayer));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining(kBoard3x3));
  await tester.pumpAndSettle();
}

Future<void> tapCell(WidgetTester tester, int x, int y) async {
  await tester.tap(find.byKey(cellKey(x, y)));
  await tester.pumpAndSettle();
}

/// Đặt lần lượt các nước `[x, y]`.
Future<void> playMoves(WidgetTester tester, List<List<int>> moves) async {
  for (final m in moves) {
    await tapCell(tester, m[0], m[1]);
  }
}

/// Quân đang hiện ở ô (x, y): `'X'`, `'O'` hoặc `null` nếu trống.
String? markAt(int x, int y) {
  final cell = find.byKey(cellKey(x, y));
  expect(cell, findsOneWidget, reason: 'phải có đúng 1 ô ($x,$y)');
  final hasX = find
      .descendant(of: cell, matching: find.text(kMarkX))
      .evaluate()
      .isNotEmpty;
  final hasO = find
      .descendant(of: cell, matching: find.text(kMarkO))
      .evaluate()
      .isNotEmpty;
  expect(hasX && hasO, isFalse, reason: 'ô ($x,$y) hiện cả X và O');
  if (hasX) return kMarkX;
  if (hasO) return kMarkO;
  return null;
}

/// Toàn bộ bàn 3×3 dạng chuỗi 9 ký tự theo hàng (`.` = trống), ví dụ
/// `"XO......."`. Dùng để so bàn trước/sau một thao tác.
String boardSnapshot() {
  final b = StringBuffer();
  for (var y = 0; y < 3; y++) {
    for (var x = 0; x < 3; x++) {
      b.write(markAt(x, y) ?? '.');
    }
  }
  return b.toString();
}

/// Giả lập nút quay lại của hệ thống (nút back Android / vuốt iOS).
Future<void> pressSystemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Đang ở màn hình chính?
bool isOnHomeScreen() =>
    find.text(kModeTwoPlayer).evaluate().isNotEmpty &&
    find.text(kModeVsAi).evaluate().isNotEmpty;

/// Hộp xác nhận đang mở?
bool isConfirmDialogOpen() =>
    find.text(kConfirm).evaluate().isNotEmpty &&
    find.text(kCancel).evaluate().isNotEmpty;
