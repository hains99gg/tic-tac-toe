// Phase 2 — màn Cài đặt, công tắc Âm thanh, giao diện sáng/tối, tên hiển thị.
// Yêu cầu: FR-013 AC1–AC3; FR-014 AC1–AC3; FR-015 AC1, AC2 (từ màn chính và
// ván offline). Online (FR-015 AC2 phần online, AC3): phase 5.
// Điểm bám: test/helpers/ui_hooks.dart, ui_hooks_p2.dart.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p2.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p2.dart';

Future<Map<String, Object?>> _storedPrefs() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return {for (final k in p.getKeys()) k: p.get(k)};
}

Future<void> _openSettingsFromHome(WidgetTester tester) async {
  expect(isOnHomeScreen(), isTrue);
  await tapSettingsButton(tester);
  expect(isOnSettingsScreen(), isTrue, reason: 'chưa mở được màn Cài đặt');
}

void main() {
  group('FR-015 AC1 — màn Cài đặt gồm 3 mục', () {
    testWidgets('test_FR_015_AC1_co_am_thanh_giao_dien_ten_hien_thi', (
      tester,
    ) async {
      await pumpAppP2(tester);
      await _openSettingsFromHome(tester);
      expect(find.text(kSectionSound), findsOneWidget);
      expect(find.text(kSectionTheme), findsOneWidget);
      expect(find.text(kSectionDisplayName), findsOneWidget);
      soundSwitch();
      displayNameField();
      for (final o in [kThemeSystem, kThemeLight, kThemeDark]) {
        expect(find.text(o), findsOneWidget, reason: 'thiếu lựa chọn "$o"');
      }
    });

    testWidgets('test_FR_015_AC1_ten_hien_thi_luu_va_con_sau_khi_mo_lai_app', (
      tester,
    ) async {
      await pumpAppP2(tester);
      await _openSettingsFromHome(tester);
      await tester.enterText(displayNameField(), 'Mon');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      expect(isOnHomeScreen(), isTrue);
      expect((await _storedPrefs())[kPrefDisplayName], 'Mon');

      await restartApp(tester);
      await _openSettingsFromHome(tester);
      expect(
        find.descendant(of: displayNameField(), matching: find.text('Mon')),
        findsOneWidget,
      );
    });

    testWidgets('test_FR_015_AC1_ten_da_luu_hien_san_trong_o_nhap', (
      tester,
    ) async {
      await pumpAppP2(tester, prefs: const {kPrefDisplayName: 'Bảo An'});
      await _openSettingsFromHome(tester);
      expect(
        find.descendant(of: displayNameField(), matching: find.text('Bảo An')),
        findsOneWidget,
      );
    });
  });

  group('FR-015 AC2 — mở Cài đặt từ màn chính và từ ván', () {
    testWidgets('test_FR_015_AC2_mo_tu_man_chinh_quay_lai_ve_man_chinh', (
      tester,
    ) async {
      await pumpAppP2(tester);
      await _openSettingsFromHome(tester);
      await pressSystemBack(tester);
      expect(isOnSettingsScreen(), isFalse);
      expect(isOnHomeScreen(), isTrue);
    });

    testWidgets('test_FR_015_AC2_mo_tu_van_dang_do_khong_mat_van', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
        [2, 2],
      ]);
      final before = boardSnapshot();
      sound.clear();

      await tapSettingsButton(tester);
      expect(isOnSettingsScreen(), isTrue);
      expect(isConfirmDialogOpen(), isFalse, reason: 'mở Cài đặt không hỏi');
      await pressSystemBack(tester);

      expect(isConfirmDialogOpen(), isFalse);
      expect(isOnSettingsScreen(), isFalse);
      expect(boardSnapshot(), before);
      expect(find.text(kTurnO), findsOneWidget);
      expect(sound.calls, isEmpty);
      // Chơi tiếp được: lượt O.
      await tapCell(tester, 2, 0);
      expect(markAt(2, 0), kMarkO);
    });

    testWidgets('test_FR_015_AC2_mo_tu_van_da_ket_thuc_giu_ket_qua', (
      tester,
    ) async {
      await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
      ]);
      final before = boardSnapshot();
      await tapSettingsButton(tester);
      expect(isOnSettingsScreen(), isTrue);
      await pressSystemBack(tester);
      expect(boardSnapshot(), before);
      expect(find.text(kXWins), findsOneWidget);
      expect(find.byKey(winCellKey(1, 0)), findsOneWidget);
    });

    testWidgets('test_FR_015_AC2_doi_giao_dien_trong_luc_choi_khong_mat_van', (
      tester,
    ) async {
      await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
      ]);
      final before = boardSnapshot();
      await tapSettingsButton(tester);
      await chooseTheme(tester, kThemeDark);
      await toggleSound(tester);
      await pressSystemBack(tester);
      expect(boardSnapshot(), before);
      expect(find.text(kTurnX), findsOneWidget);
      expect(
        appBrightness(tester, anchor: find.byKey(cellKey(0, 0))),
        Brightness.dark,
      );
    });
  });

  group('FR-013 AC1 — một công tắc cho mọi âm thanh', () {
    testWidgets('test_FR_013_AC1_cong_tac_mac_dinh_bat', (tester) async {
      await pumpAppP2(tester, prefs: const {});
      await _openSettingsFromHome(tester);
      expect(soundSwitchValue(tester), isTrue);
    });

    testWidgets('test_FR_013_AC1_tat_thi_ca_place_va_am_ket_qua_deu_im', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await _openSettingsFromHome(tester);
      await toggleSound(tester);
      expect(soundSwitchValue(tester), isFalse);
      await pressSystemBack(tester);
      await openTwoPlayer3x3(tester);
      // X thắng: 4 nước thường + nước thắng.
      await playMoves(tester, const [
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
      ]);
      expect(find.text(kXWins), findsOneWidget);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      // Hòa.
      await playMoves(tester, const [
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
      expect(find.text(kDraw), findsOneWidget);
      expect(sound.calls, isEmpty);
    });
  });

  group('FR-013 AC2 — gạt công tắc có hiệu lực ngay', () {
    testWidgets('test_FR_013_AC2_tat_giua_van_nuoc_tiep_theo_khong_co_am', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(sound.calls, ['play:place']);
      await tapSettingsButton(tester);
      await toggleSound(tester);
      await pressSystemBack(tester);
      sound.clear();
      await tapCell(tester, 0, 0);
      expect(markAt(0, 0), kMarkO);
      expect(sound.calls, isEmpty);
    });

    testWidgets('test_FR_013_AC2_bat_lai_giua_van_nuoc_tiep_theo_co_am', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester, prefs: const {kPrefSoundOn: false});
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(sound.calls, isEmpty);
      await tapSettingsButton(tester);
      expect(soundSwitchValue(tester), isFalse);
      await toggleSound(tester);
      expect(soundSwitchValue(tester), isTrue);
      await pressSystemBack(tester);
      await tapCell(tester, 0, 0);
      expect(sound.calls, ['play:place']);
    });

    testWidgets(
      'test_FR_013_AC2_gat_nhieu_lan_lien_tiep_trang_thai_cuoi_thang',
      (tester) async {
        final sound = await pumpAppP2(tester);
        await _openSettingsFromHome(tester);
        for (var i = 0; i < 5; i++) {
          await toggleSound(tester);
        }
        // 5 lần gạt từ bật → tắt.
        expect(soundSwitchValue(tester), isFalse);
        await pressSystemBack(tester);
        await openTwoPlayer3x3(tester);
        await tapCell(tester, 1, 1);
        expect(sound.calls, isEmpty);
        expect((await _storedPrefs())[kPrefSoundOn], false);
      },
    );
  });

  group('FR-013 AC3 — nhớ trạng thái tắt sau khi mở lại app', () {
    testWidgets('test_FR_013_AC3_tat_roi_mo_lai_app_van_tat', (tester) async {
      await pumpAppP2(tester);
      await _openSettingsFromHome(tester);
      await toggleSound(tester);
      await pressSystemBack(tester);
      expect((await _storedPrefs())[kPrefSoundOn], false);

      final sound = await restartApp(tester);
      await _openSettingsFromHome(tester);
      expect(soundSwitchValue(tester), isFalse);
      await pressSystemBack(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(sound.calls, isEmpty);
    });

    testWidgets('test_FR_013_AC3_bat_lai_roi_mo_lai_app_van_bat', (
      tester,
    ) async {
      await pumpAppP2(tester, prefs: const {kPrefSoundOn: false});
      await _openSettingsFromHome(tester);
      await toggleSound(tester);
      await pressSystemBack(tester);
      expect((await _storedPrefs())[kPrefSoundOn], true);

      final sound = await restartApp(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(sound.calls, ['play:place']);
    });
  });

  group('FR-014 AC1 — 3 lựa chọn, mặc định Theo hệ thống', () {
    testWidgets('test_FR_014_AC1_mac_dinh_theo_he_thong_toi', (tester) async {
      setSystemBrightness(tester, Brightness.dark);
      await pumpAppP2(tester, prefs: const {});
      expect(appBrightness(tester), Brightness.dark);
    });

    testWidgets('test_FR_014_AC1_mac_dinh_theo_he_thong_sang', (tester) async {
      setSystemBrightness(tester, Brightness.light);
      await pumpAppP2(tester, prefs: const {});
      expect(appBrightness(tester), Brightness.light);
    });

    testWidgets('test_FR_014_AC1_gia_tri_luu_la_thi_dung_theo_he_thong', (
      tester,
    ) async {
      setSystemBrightness(tester, Brightness.dark);
      await pumpAppP2(tester, prefs: const {kPrefTheme: 'tim'});
      expect(tester.takeException(), isNull);
      expect(appBrightness(tester), Brightness.dark);
      // Đổi hệ thống: vẫn theo hệ thống.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(appBrightness(tester), Brightness.light);
    });

    testWidgets('test_FR_014_AC1_gia_tri_luu_sai_kieu_thi_dung_theo_he_thong', (
      tester,
    ) async {
      setSystemBrightness(tester, Brightness.dark);
      await pumpAppP2(tester, prefs: const {kPrefTheme: 2});
      expect(tester.takeException(), isNull);
      expect(appBrightness(tester), Brightness.dark);
    });
  });

  group('FR-014 AC2 — Theo hệ thống đổi ngay khi đang mở', () {
    testWidgets('test_FR_014_AC2_doi_he_thong_sang_toi_app_doi_theo_ngay', (
      tester,
    ) async {
      setSystemBrightness(tester, Brightness.light);
      await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      final cell = find.byKey(cellKey(0, 0));
      expect(appBrightness(tester, anchor: cell), Brightness.light);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(appBrightness(tester, anchor: cell), Brightness.dark);
      expect(markAt(1, 1), kMarkX, reason: 'đổi giao diện không mất ván');

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(appBrightness(tester, anchor: cell), Brightness.light);
    });

    testWidgets('test_FR_014_AC2_chon_lai_Theo_he_thong_sau_khi_chon_Toi', (
      tester,
    ) async {
      setSystemBrightness(tester, Brightness.light);
      await pumpAppP2(tester, prefs: const {kPrefTheme: 'dark'});
      expect(appBrightness(tester), Brightness.dark);
      await tapSettingsButton(tester);
      await chooseTheme(tester, kThemeSystem);
      await pressSystemBack(tester);
      expect(appBrightness(tester), Brightness.light);
      expect((await _storedPrefs())[kPrefTheme], 'system');
    });
  });

  group('FR-014 AC3 — Sáng/Tối cố định và nhớ sau khi mở lại', () {
    testWidgets('test_FR_014_AC3_chon_Toi_khi_he_thong_sang', (tester) async {
      setSystemBrightness(tester, Brightness.light);
      await pumpAppP2(tester);
      await tapSettingsButton(tester);
      await chooseTheme(tester, kThemeDark);
      expect(
        appBrightness(tester, text: kSectionSound),
        Brightness.dark,
        reason: 'đổi ngay trên màn Cài đặt',
      );
      await pressSystemBack(tester);
      expect(appBrightness(tester), Brightness.dark);
      // Hệ thống đổi qua lại: app vẫn tối.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(appBrightness(tester), Brightness.dark);
    });

    testWidgets('test_FR_014_AC3_chon_Sang_khi_he_thong_toi', (tester) async {
      setSystemBrightness(tester, Brightness.dark);
      await pumpAppP2(tester);
      expect(appBrightness(tester), Brightness.dark);
      await tapSettingsButton(tester);
      await chooseTheme(tester, kThemeLight);
      await pressSystemBack(tester);
      expect(appBrightness(tester), Brightness.light);
    });

    testWidgets('test_FR_014_AC3_chon_Toi_mo_lai_app_van_toi', (tester) async {
      setSystemBrightness(tester, Brightness.light);
      await pumpAppP2(tester);
      await tapSettingsButton(tester);
      await chooseTheme(tester, kThemeDark);
      await pressSystemBack(tester);
      expect((await _storedPrefs())[kPrefTheme], 'dark');

      await restartApp(tester);
      expect(appBrightness(tester), Brightness.dark);
    });

    testWidgets('test_FR_014_AC3_chon_Sang_mo_lai_app_van_sang', (
      tester,
    ) async {
      setSystemBrightness(tester, Brightness.dark);
      await pumpAppP2(tester);
      await tapSettingsButton(tester);
      await chooseTheme(tester, kThemeLight);
      await pressSystemBack(tester);
      expect((await _storedPrefs())[kPrefTheme], 'light');

      await restartApp(tester);
      expect(appBrightness(tester), Brightness.light);
    });
  });

  group('Cài đặt — chỉ lưu khoá settings.*', () {
    testWidgets('test_FR_013_AC3_chi_luu_dung_khoa_settings', (tester) async {
      await pumpAppP2(tester);
      await _openSettingsFromHome(tester);
      await toggleSound(tester);
      await chooseTheme(tester, kThemeDark);
      await tester.enterText(displayNameField(), 'An');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      final stored = await _storedPrefs();
      expect(stored, {
        kPrefSoundOn: false,
        kPrefTheme: 'dark',
        kPrefDisplayName: 'An',
      });
    });
  });
}
