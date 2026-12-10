// Phase 3 — âm thanh trong ván đấu với máy 3×3 (widget test qua app thật,
// đầu ra âm thanh và AI giả).
// Yêu cầu: FR-012 AC1 (quân của máy), AC2 (đấu máy), AC3–AC5 (đấu máy: thắng
// / thua / hòa theo bên của người chơi), AC9 (nước cuối của máy).
// Điểm bám: test/helpers/ui_hooks.dart, ui_hooks_p2.dart, ui_hooks_p3.dart.

import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p3.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p2.dart';
import '../helpers/ui_hooks_p3.dart';

List<String> _places(int n) => List.filled(n, 'play:place');

RecordingAiFactory _scripted(List<List<int>> script) =>
    RecordingAiFactory(() => ScriptedAi(script));

void main() {
  group('FR-012 AC1 — quân của máy phát place đúng 1 lần', () {
    testWidgets('test_FR_012_AC1_quan_cua_may_phat_place_dung_1_lan', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [2, 2],
        ]),
      );
      await openVsAi3x3(tester);
      expect(sound.calls, isEmpty);
      await rawTapCell(tester, 1, 1);
      expect(sound.calls, ['play:place'], reason: 'quân của người');
      await waitForAi(tester);
      expect(boardSnapshot(), '....X...O');
      expect(sound.calls, _places(2), reason: 'quân của máy: thêm đúng 1');
      await tester.pump(const Duration(seconds: 2));
      expect(sound.calls, _places(2), reason: 'không phát lặp');
    });

    testWidgets('test_FR_012_AC1_may_di_truoc_quan_dau_phat_place', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [0, 0],
        ]),
      );
      await openVsAi3x3(tester, side: kSideSecond);
      expect(boardSnapshot(), 'X........');
      expect(sound.calls, ['play:place']);
      await humanMove(tester, 1, 1);
      expect(sound.calls, _places(3));
    });

    testWidgets('test_FR_012_AC1_tat_am_thanh_thi_quan_may_khong_phat', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        prefs: const {kPrefSoundOn: false},
        aiFactory: _scripted([
          [0, 1],
          [1, 1],
          [2, 1],
        ]),
      );
      await openVsAi3x3(tester);
      await humanMoves(tester, const [
        [0, 0],
        [1, 0],
        [2, 2],
      ]);
      expectVsAiResult(kAiWins);
      expect(sound.calls, isEmpty);
    });
  });

  group('FR-012 AC2 — nước không hợp lệ ở chế độ đấu máy không phát âm', () {
    testWidgets('test_FR_012_AC2_cham_o_may_vua_dat_khong_phat_am', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [1, 1],
        ]),
      );
      await openVsAi3x3(tester);
      await humanMove(tester, 0, 0);
      expect(boardSnapshot(), 'X...O....');
      sound.clear();
      await tapCell(tester, 1, 1);
      await waitForAi(tester);
      expect(boardSnapshot(), 'X...O....');
      expect(sound.calls, isEmpty);
    });

    testWidgets('test_FR_012_AC2_cham_khi_van_da_xong_khong_phat_am', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [0, 1],
          [1, 1],
          [2, 1],
        ]),
      );
      await openVsAi3x3(tester);
      await humanMoves(tester, const [
        [0, 0],
        [1, 0],
        [2, 2],
      ]);
      expectVsAiResult(kAiWins);
      sound.clear();
      await tapCell(tester, 2, 0);
      await waitForAi(tester);
      expect(sound.calls, isEmpty);
      expect(markAt(2, 0), isNull);
    });
  });

  group('FR-012 AC3–AC5, AC9 — âm kết quả theo bên của người chơi', () {
    testWidgets('test_FR_012_AC3_nguoi_X_thang_phat_place_roi_win', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [0, 1],
          [1, 1],
        ]),
      );
      await openVsAi3x3(tester);
      await humanMoves(tester, const [
        [0, 0],
        [1, 0],
        [2, 0],
      ]);
      expectVsAiResult(kYouWin);
      expect(sound.calls, [..._places(4), 'seq:place,win']);
    });

    testWidgets('test_FR_012_AC3_nguoi_O_thang_phat_place_roi_win', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [0, 0],
          [1, 0],
          [2, 1],
        ]),
      );
      await openVsAi3x3(tester, side: kSideSecond);
      await humanMoves(tester, const [
        [2, 0],
        [1, 1],
        [0, 2],
      ]);
      expectVsAiResult(kYouWin);
      expect(sound.calls, [..._places(5), 'seq:place,win']);
    });

    testWidgets(
      'test_FR_012_AC4_AC9_may_O_thang_nuoc_cuoi_cua_may_place_roi_lose',
      (tester) async {
        final sound = await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [0, 1],
            [1, 1],
            [2, 1],
          ]),
        );
        await openVsAi3x3(tester);
        await humanMoves(tester, const [
          [0, 0],
          [1, 0],
          [2, 2],
        ]);
        expectVsAiResult(kAiWins);
        // 5 quân thường rồi nước thắng của máy: place rồi lose trong 1 lời gọi
        // nối tiếp, không có thêm play:place riêng cho nước đó.
        expect(sound.calls, [..._places(5), 'seq:place,lose']);
      },
    );

    testWidgets(
      'test_FR_012_AC4_AC9_may_X_thang_nuoc_cuoi_cua_may_place_roi_lose',
      (tester) async {
        final sound = await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [0, 0],
            [1, 0],
            [2, 0],
          ]),
        );
        await openVsAi3x3(tester, side: kSideSecond);
        await humanMoves(tester, const [
          [1, 1],
          [2, 2],
        ]);
        expectVsAiResult(kAiWins);
        expect(sound.calls, [..._places(4), 'seq:place,lose']);
      },
    );

    testWidgets('test_FR_012_AC5_hoa_nguoi_di_nuoc_cuoi_phat_place_roi_draw', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [1, 1],
          [0, 2],
          [1, 0],
          [2, 1],
        ]),
      );
      await openVsAi3x3(tester);
      await humanMoves(tester, const [
        [0, 0],
        [2, 2],
        [2, 0],
        [1, 2],
        [0, 1],
      ]);
      expectVsAiResult(kDraw);
      expect(sound.calls, [..._places(8), 'seq:place,draw']);
    });

    testWidgets(
      'test_FR_012_AC5_AC9_hoa_may_di_nuoc_cuoi_phat_place_roi_draw',
      (tester) async {
        final sound = await pumpAppP3(
          tester,
          aiFactory: _scripted([
            [0, 0],
            [2, 2],
            [2, 0],
            [1, 2],
            [0, 1],
          ]),
        );
        await openVsAi3x3(tester, side: kSideSecond);
        await humanMoves(tester, const [
          [1, 1],
          [0, 2],
          [1, 0],
          [2, 1],
        ]);
        expectVsAiResult(kDraw);
        expect(sound.calls, [..._places(8), 'seq:place,draw']);
      },
    );

    testWidgets('test_FR_012_AC9_am_ket_qua_chi_phat_1_lan_sau_khi_van_xong', (
      tester,
    ) async {
      final sound = await pumpAppP3(
        tester,
        aiFactory: _scripted([
          [0, 1],
          [1, 1],
          [2, 1],
        ]),
      );
      await openVsAi3x3(tester);
      await humanMoves(tester, const [
        [0, 0],
        [1, 0],
        [2, 2],
      ]);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      final outcome = sound.calls.where((c) => c.startsWith('seq:')).toList();
      expect(outcome, ['seq:place,lose']);
      expect(sound.calls.last, 'seq:place,lose');
    });
  });
}
