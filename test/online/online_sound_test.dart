// Phase 5 — âm thanh trong ván online (widget test qua app thật, đầu ra âm
// thanh giả và `OnlineRepository` giả).
// Yêu cầu: FR-012 AC1–AC5, AC9 (online); cách hiểu đã chốt ở checklist:
// F1 (rời bằng nút khi đang chơi: `lose` được gọi trước khi rời màn ván),
// F2 (đang mở Cài đặt từ ván online vẫn phát âm như ở màn ván).
// Điểm bám: test/helpers/ui_hooks_p2.dart, ui_hooks_p5.dart.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/online/online.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p2.dart';
import '../helpers/app_harness_p5.dart';
import '../helpers/online_fake.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p2.dart';
import '../helpers/ui_hooks_p5.dart';

List<String> _places(int n) => List.filled(n, 'play:place');

/// Chủ phòng thắng hàng trên: X (0,0) (1,0) (2,0); O (0,1) (1,1).
Future<void> _hostWinsTopRow(
  WidgetTester tester,
  FakeOnlineRepository repo,
) => playAlternating(tester, repo, mine: [
  [0, 0], [1, 0], [2, 0],
], theirs: [
  [0, 1], [1, 1],
]);

void main() {
  group('FR-012 AC1 — đặt quân thành công phát place đúng 1 lần', () {
    testWidgets('test_FR_012_AC1_quan_cua_minh_phat_place_khi_may_chu_nhan', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveGate = Completer<void>();
      await tester.tap(find.byKey(cellKey(1, 1)));
      await tester.pump();
      expect(sound.calls, isEmpty, reason: 'chưa được máy chủ chấp nhận');
      repo.makeMoveGate!.complete();
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:place']);
      await tester.pump(const Duration(seconds: 5));
      expect(sound.calls, ['play:place'], reason: 'sự kiện realtime không phát lặp');
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC1_quan_cua_doi_thu_phat_place', (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:place']);
      await onlineTap(tester, 1, 1);
      repo.opponentMoves(2, 2);
      await tester.pumpAndSettle();
      expect(sound.calls, _places(3));
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC1_nuoc_doi_thu_tai_lai_qua_heartbeat_phat_place',
        (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.emitRealtime = false;
      repo.opponentMoves(0, 0);
      await pumpHeartbeat(tester);
      await tester.pumpAndSettle();
      expect(markAt(0, 0), kMarkX);
      expect(sound.calls, ['play:place']);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC1_tat_am_thanh_thi_khong_phat', (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(
        tester,
        repo,
        prefs: {kPrefDisplayName: kMyName, kPrefSoundOn: false},
      );
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      repo.opponentMoves(1, 1);
      await tester.pumpAndSettle();
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });
  });

  group('FR-012 AC2 — nước không hợp lệ không phát âm', () {
    testWidgets('test_FR_012_AC2_cham_khi_khong_phai_luot_khong_phat', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      await onlineTap(tester, 1, 1);
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC2_cham_o_da_co_quan_khong_phat', (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(1, 1);
      await tester.pumpAndSettle();
      sound.clear();
      await onlineTap(tester, 1, 1);
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });

    for (final code in [
      AppErrorCode.notYourTurn,
      AppErrorCode.cellOccupied,
      AppErrorCode.staleState,
      AppErrorCode.network,
    ]) {
      testWidgets('test_FR_012_AC2_may_chu_tu_choi_${code.name}_khong_phat', (
        tester,
      ) async {
        final repo = FakeOnlineRepository();
        final sound = await pumpAppP5(tester, repo);
        await hostPlaying(tester, repo);
        repo.makeMoveErrors.add(AppError(code));
        await onlineTap(tester, 1, 1);
        expect(sound.calls, isEmpty);
        await closeApp(tester);
      });
    }
  });

  group('FR-012 AC3 — tôi thắng phát win', () {
    testWidgets('test_FR_012_AC3_AC9_nuoc_thang_cua_minh_place_roi_win', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await _hostWinsTopRow(tester, repo);
      expect(sound.calls, [..._places(4), 'seq:place,win']);
      await tester.pump(const Duration(seconds: 5));
      expect(sound.calls, [..._places(4), 'seq:place,win'],
          reason: 'không phát lặp khi sự kiện realtime tới sau');
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC3_doi_thu_dau_hang_phat_win', (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      sound.clear();
      repo.opponentResigns();
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:win']);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC3_doi_thu_roi_phong_phat_win', (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      sound.clear();
      repo.opponentLeaves();
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:win']);
      await closeApp(tester);
    });

    testWidgets(
      'test_FR_012_AC3_doi_thu_bi_tinh_roi_do_mat_ket_noi_biet_qua_heartbeat_phat_win',
      (tester) async {
        final repo = FakeOnlineRepository();
        final sound = await pumpAppP5(tester, repo);
        await guestPlaying(tester, repo);
        repo.opponentMoves(0, 0);
        await tester.pumpAndSettle();
        sound.clear();
        repo.emitRealtime = false;
        repo.opponentLeaves();
        await pumpHeartbeat(tester);
        await tester.pumpAndSettle();
        expectOnlineResult(kYouWin);
        expect(sound.calls, ['play:win']);
        await closeApp(tester);
      },
    );
  });

  group('FR-012 AC4 — tôi thua phát lose', () {
    testWidgets('test_FR_012_AC4_AC9_nuoc_thang_cua_doi_thu_place_roi_lose', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      await onlineTap(tester, 2, 2);
      repo.opponentMoves(0, 1);
      await tester.pumpAndSettle();
      await onlineTap(tester, 2, 1);
      repo.opponentMoves(0, 2);
      await tester.pumpAndSettle();
      expect(sound.calls, [..._places(4), 'seq:place,lose']);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC4_tu_dau_hang_phat_lose', (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      sound.clear();
      await tapButton(tester, kResign);
      await confirmDialog(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(sound.calls, ['play:lose']);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC4_F1_bam_roi_phong_lose_truoc_khi_roi_man_van', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = ProbeSoundPlayer(isOnlineBoardShown);
      await pumpAppP5(tester, repo, sound: sound);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      sound
        ..clear()
        ..probeAtCall.clear();
      await tapButton(tester, kLeaveRoom);
      await confirmDialog(tester);
      expect(sound.calls, ['play:lose']);
      expect(sound.probeAtCall, [true],
          reason: 'lose được gọi khi màn ván còn hiện (F1)');
      expect(isOnHomeScreen(), isTrue, reason: 'rồi về màn chính ngay');
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC4_F1_quay_lai_dong_y_lose_truoc_khi_roi_man_van',
        (tester) async {
      final repo = FakeOnlineRepository();
      final sound = ProbeSoundPlayer(isOnlineBoardShown);
      await pumpAppP5(tester, repo, sound: sound);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      sound
        ..clear()
        ..probeAtCall.clear();
      await pressSystemBack(tester);
      await confirmDialog(tester);
      expect(sound.calls, ['play:lose']);
      expect(sound.probeAtCall, [true]);
      expect(isOnHomeScreen(), isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC4_F1_ve_man_chinh_khong_cho_am_phat_het', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await tapButton(tester, kLeaveRoom);
      await tester.tap(find.text(kConfirm).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(sound.calls, ['play:lose']);
      expect(isOnHomeScreen(), isTrue,
          reason: 'chuyển màn ngay, không chờ âm 1–2 s');
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC4_bi_tinh_roi_do_mat_ket_noi_khong_phat_am', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      sound.clear();
      repo.expireMe();
      await pumpHeartbeat(tester);
      await tester.pumpAndSettle();
      expect(find.text(kLeftByTimeout), findsOneWidget);
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC4_roi_phong_khi_huy_khong_phat_am', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await tapButton(tester, kLeaveRoom);
      await cancelDialog(tester);
      await tapButton(tester, kResign);
      await cancelDialog(tester);
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });
  });

  group('FR-012 AC5 — hòa: cả 2 bên nghe draw', () {
    testWidgets('test_FR_012_AC5_AC9_nuoc_cuoi_cua_minh_hoa_place_roi_draw', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await playAlternating(tester, repo, mine: [
        [0, 0], [2, 0], [0, 1], [1, 2], [2, 2],
      ], theirs: [
        [1, 0], [1, 1], [2, 1], [0, 2],
      ]);
      expect(sound.calls, [..._places(8), 'seq:place,draw']);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC5_AC9_nuoc_cuoi_cua_doi_thu_hoa_place_roi_draw',
        (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      // Đối thủ (X): (0,0) (2,0) (0,1) (1,2) (2,2); mình (O): (1,0) (1,1)
      // (2,1) (0,2).
      const theirs = [
        [0, 0], [2, 0], [0, 1], [1, 2], [2, 2],
      ];
      const mine = [
        [1, 0], [1, 1], [2, 1], [0, 2],
      ];
      for (var i = 0; i < theirs.length; i++) {
        repo.opponentMoves(theirs[i][0], theirs[i][1]);
        await tester.pumpAndSettle();
        if (i < mine.length) await onlineTap(tester, mine[i][0], mine[i][1]);
      }
      expectOnlineResult(kDraw);
      expect(sound.calls, [..._places(8), 'seq:place,draw']);
      await closeApp(tester);
    });
  });

  group('F2 — đang mở Cài đặt từ ván online vẫn phát âm', () {
    testWidgets('test_FR_012_AC1_F2_doi_thu_di_khi_dang_o_cai_dat_phat_place', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      await tapSettingsButton(tester);
      expect(isOnSettingsScreen(), isTrue);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:place']);
      await pressSystemBack(tester);
      expect(markAt(0, 0), kMarkX);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC4_F2_thua_khi_dang_o_cai_dat_phat_place_lose', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      await onlineTap(tester, 2, 2);
      repo.opponentMoves(0, 1);
      await tester.pumpAndSettle();
      await onlineTap(tester, 2, 1);
      await tapSettingsButton(tester);
      sound.clear();
      repo.opponentMoves(0, 2);
      await tester.pumpAndSettle();
      expect(sound.calls, ['seq:place,lose']);
      await pressSystemBack(tester);
      expectOnlineResult(kYouLose);
      await closeApp(tester);
    });

    testWidgets('test_FR_012_AC3_F2_doi_thu_dau_hang_khi_dang_o_cai_dat_phat_win',
        (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await tapSettingsButton(tester);
      repo.opponentResigns();
      await tester.pumpAndSettle();
      expect(sound.calls, ['play:win']);
      await closeApp(tester);
    });

    testWidgets('test_FR_013_AC2_tat_am_trong_cai_dat_tu_van_online_co_hieu_luc_ngay',
        (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      await tapSettingsButton(tester);
      await toggleSound(tester);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });
  });
}
