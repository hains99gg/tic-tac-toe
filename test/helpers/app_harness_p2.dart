// Hàm dùng chung cho widget test phase 2: dựng app với bộ phát âm thanh giả,
// mở Cài đặt, đổi độ sáng hệ thống, khởi động lại app.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Switch, TextField, Theme;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tic_tac_toe/app/app.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'sound_fake.dart';
import 'ui_hooks.dart';
import 'ui_hooks_p2.dart';

/// Dựng app trên màn hình điện thoại dọc, đầu ra âm thanh là [sound]
/// (mặc định tạo mới). Trả về bộ phát giả để đọc lời gọi.
/// [prefs]: giá trị `shared_preferences` có sẵn; `null` = giữ dữ liệu của lần
/// mở trước trong cùng test.
Future<RecordingSoundPlayer> pumpAppP2(
  WidgetTester tester, {
  Map<String, Object>? prefs = const {},
  RecordingSoundPlayer? sound,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  if (prefs != null) {
    SharedPreferences.setMockInitialValues(prefs);
  }
  final player = sound ?? RecordingSoundPlayer();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [soundOutputProvider.overrideWithValue(player)],
      child: const TicTacToeApp(),
    ),
  );
  await tester.pumpAndSettle();
  return player;
}

/// "Tắt hẳn app" rồi mở lại: gỡ cả cây widget, giữ dữ liệu trên máy.
Future<RecordingSoundPlayer> restartApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  return pumpAppP2(tester, prefs: null);
}

/// Bấm nút Cài đặt trên màn hiện tại (màn chính hoặc màn ván).
Future<void> tapSettingsButton(WidgetTester tester) async {
  final byTooltip = find.byTooltip(kSettings);
  final target = byTooltip.evaluate().isNotEmpty
      ? byTooltip
      : find.text(kSettings);
  expect(target, findsOneWidget, reason: 'phải có đúng 1 nút Cài đặt');
  await tester.tap(target);
  await tester.pumpAndSettle();
}

bool isOnSettingsScreen() =>
    find.text(kSectionSound).evaluate().isNotEmpty &&
    find.text(kSectionTheme).evaluate().isNotEmpty &&
    find.text(kSectionDisplayName).evaluate().isNotEmpty;

/// Công tắc Âm thanh (đúng 1 `Switch` trên màn Cài đặt).
Finder soundSwitch() {
  final f = find.byType(Switch);
  expect(f, findsOneWidget, reason: 'màn Cài đặt phải có đúng 1 công tắc');
  return f;
}

bool soundSwitchValue(WidgetTester tester) =>
    tester.widget<Switch>(soundSwitch()).value;

Future<void> toggleSound(WidgetTester tester) async {
  await tester.tap(soundSwitch());
  await tester.pumpAndSettle();
}

/// Ô Tên hiển thị (đúng 1 `TextField` trên màn Cài đặt).
Finder displayNameField() {
  final f = find.byType(TextField);
  expect(f, findsOneWidget, reason: 'màn Cài đặt phải có đúng 1 ô nhập');
  return f;
}

Future<void> chooseTheme(WidgetTester tester, String option) async {
  final f = find.text(option);
  expect(f, findsOneWidget, reason: 'lựa chọn "$option"');
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Đổi chế độ sáng/tối của "điện thoại".
void setSystemBrightness(WidgetTester tester, Brightness b) {
  tester.platformDispatcher.platformBrightnessTestValue = b;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// Độ sáng theme đang áp dụng cho widget [anchor] (mặc định: phần tử đầu
/// tiên có chữ [text]).
Brightness appBrightness(WidgetTester tester, {Finder? anchor, String? text}) {
  final f = anchor ?? find.text(text ?? kModeVsAi).first;
  return Theme.of(tester.element(f)).brightness;
}
