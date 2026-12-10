// Phase 2 — âm thanh trong ván 2 người cùng máy (widget test qua app thật,
// đầu ra âm thanh giả).
// Yêu cầu: FR-012 AC1, AC2, AC3, AC5, AC7, AC9 (phần chung và 2 người cùng
// máy); FR-013 AC1 (mặc định bật). Quân của máy, đấu máy: phase 3; online:
// phase 5.
// Điểm bám: test/helpers/ui_hooks.dart, ui_hooks_p2.dart.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p2.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p2.dart';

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

List<String> _places(int n) => List.filled(n, 'play:place');

void main() {
  group('FR-012 AC1 / FR-013 AC1 — đặt quân thành công phát place 1 lần', () {
    testWidgets(
      'test_FR_012_AC1_moi_quan_dat_thanh_cong_phat_place_dung_1_lan',
      (tester) async {
        final sound = await pumpAppP2(tester);
        await openTwoPlayer3x3(tester);
        expect(sound.calls, isEmpty, reason: 'chưa đặt quân thì chưa có âm');
        await tapCell(tester, 1, 1);
        expect(sound.calls, ['play:place']);
        await tapCell(tester, 0, 0);
        expect(sound.calls, _places(2));
        await tapCell(tester, 2, 2);
        expect(sound.calls, _places(3));
      },
    );

    testWidgets('test_FR_013_AC1_mac_dinh_am_thanh_bat_khi_chua_co_cai_dat', (
      tester,
    ) async {
      // Máy mới cài: shared_preferences rỗng.
      final sound = await pumpAppP2(tester, prefs: const {});
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(sound.calls, ['play:place']);
    });

    testWidgets('test_FR_013_AC1_gia_tri_luu_sai_kieu_thi_dung_mac_dinh_bat', (
      tester,
    ) async {
      final sound = await pumpAppP2(
        tester,
        prefs: const {kPrefSoundOn: 'false'},
      );
      expect(tester.takeException(), isNull, reason: 'app không được lỗi');
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      expect(sound.calls, ['play:place']);
    });

    testWidgets('test_FR_012_AC1_cham_dup_nhanh_vao_o_trong_chi_1_place', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await tester.tap(find.byKey(cellKey(0, 0)));
      await tester.tap(find.byKey(cellKey(0, 0)));
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:place']);
    });

    testWidgets('test_FR_012_AC1_khong_phat_am_khi_dieu_huong_va_van_moi', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      sound.clear();
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      await tapSettingsButton(tester);
      await pressSystemBack(tester);
      expect(sound.calls, isEmpty);
    });
  });

  group('FR-012 AC2 — nước không hợp lệ không phát âm', () {
    testWidgets('test_FR_012_AC2_cham_o_da_co_quan_khong_phat_am', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await tapCell(tester, 1, 1);
      await tapCell(tester, 0, 0);
      sound.clear();
      await tapCell(tester, 1, 1); // ô của X
      await tapCell(tester, 0, 0); // ô của O
      expect(sound.calls, isEmpty);
      expect(boardSnapshot(), 'O...X....');
    });

    testWidgets('test_FR_012_AC2_van_da_ket_thuc_cham_o_trong_khong_phat_am', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      sound.clear();
      await tapCell(tester, 2, 2);
      await tapCell(tester, 0, 2);
      expect(sound.calls, isEmpty);
    });

    testWidgets('test_FR_012_AC2_sau_khi_hoa_cham_lai_o_khong_phat_am', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _draw);
      sound.clear();
      await tapCell(tester, 1, 1);
      expect(sound.calls, isEmpty);
    });
  });

  group('FR-012 AC3, AC5, AC9 — âm kết quả ở 2 người cùng máy', () {
    testWidgets('test_FR_012_AC9_X_thang_place_roi_win_trong_1_chuoi', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      expect(find.text(kXWins), findsOneWidget);
      // 4 nước thường + nước cuối: place rồi win, phát nối tiếp (không chồng)
      // bằng một lời gọi playSequence duy nhất.
      expect(sound.calls, [..._places(4), 'seq:place,win']);
    });

    testWidgets('test_FR_012_AC3_2_nguoi_O_thang_cung_phat_win', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _oWinsAntiDiag);
      expect(find.text(kOWins), findsOneWidget);
      expect(sound.calls, [..._places(5), 'seq:place,win']);
      expect(sound.calls.join(), isNot(contains('lose')));
    });

    testWidgets('test_FR_012_AC5_hoa_phat_place_roi_draw', (tester) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _draw);
      expect(find.text(kDraw), findsOneWidget);
      expect(sound.calls, [..._places(8), 'seq:place,draw']);
    });

    testWidgets('test_FR_012_AC9_thang_o_nuoc_thu_9_phat_win_khong_phat_draw', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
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
      expect(sound.calls, [..._places(8), 'seq:place,win']);
    });

    testWidgets('test_FR_012_AC9_van_moi_sau_khi_thang_am_lai_tu_dau', (
      tester,
    ) async {
      final sound = await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      sound.clear();
      await playMoves(tester, _draw);
      expect(sound.calls, [..._places(8), 'seq:place,draw']);
    });
  });

  group('FR-012 AC7 — không rung', () {
    testWidgets('test_FR_012_AC7_ca_van_khong_goi_rung', (tester) async {
      final platformCalls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          platformCalls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpAppP2(tester);
      await openTwoPlayer3x3(tester);
      await playMoves(tester, _xWinsRow0);
      await tester.tap(find.text(kNewGame));
      await tester.pumpAndSettle();
      await playMoves(tester, _draw);
      final vibrations = platformCalls
          .where(
            (c) =>
                c.method.startsWith('HapticFeedback') ||
                c.method.toLowerCase().contains('vibrat'),
          )
          .toList();
      expect(vibrations, isEmpty, reason: 'có lời gọi rung: $vibrations');
    });

    testWidgets('test_FR_012_AC7_cai_dat_khong_co_lua_chon_rung', (
      tester,
    ) async {
      await pumpAppP2(tester);
      await tapSettingsButton(tester);
      expect(isOnSettingsScreen(), isTrue);
      expect(
        find.textContaining(RegExp('rung|vibrat|haptic', caseSensitive: false)),
        findsNothing,
      );
    });
  });
}
