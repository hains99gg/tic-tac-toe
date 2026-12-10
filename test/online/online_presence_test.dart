// Phase 5 — heartbeat, đối thủ offline, nền/foreground, rời phòng do mất kết
// nối, Cài đặt trong ván online (widget test qua app thật, đồng hồ giả của
// flutter_test, `OnlineRepository` giả).
// Yêu cầu: FR-010 AC1, AC6–AC8 (phía app; ngưỡng 9 s / 64 s của máy chủ test
// ở test/server/presence_server_test.dart), F3, FR-015 AC2 (online), AC3,
// FR-004 AC6 / FR-010 AC8 (mở lại app luôn ở màn chính).
// Điểm bám: test/helpers/ui_hooks_p5.dart (heartbeat 4 s, vòng đời).

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/online/online.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p2.dart';
import '../helpers/app_harness_p5.dart';
import '../helpers/online_fake.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p5.dart';

/// Số giây (đồng hồ giả) tới khi [cond] đúng, bước 1 s, tối đa [max] giây.
Future<int?> _secondsUntil(
  WidgetTester tester,
  bool Function() cond, {
  int max = 30,
}) async {
  for (var s = 0; s <= max; s++) {
    if (cond()) return s;
    await tester.pump(const Duration(seconds: 1));
  }
  return null;
}

bool _offlineShown() => find.text(kOpponentOffline).evaluate().isNotEmpty;

void main() {
  group('Heartbeat 4 s (realtime.md §3.1)', () {
    testWidgets('test_FR_010_AC1_heartbeat_ngay_khi_vao_phong_roi_moi_4_giay', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(repo.heartbeatCount, greaterThanOrEqualTo(1),
          reason: 'gọi ngay khi vào màn chờ');
      final iHb = repo.calls.indexOf('heartbeat');
      final iWatch = repo.calls.indexOf('watchRoom');
      expect(iHb, lessThan(iWatch), reason: 'heartbeat trước khi mở kênh');
      final start = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 20));
      final n = repo.heartbeatCount - start;
      expect(n, inInclusiveRange(4, 6), reason: '20 s / 4 s ≈ 5 lần');
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC1_heartbeat_treo_khong_lam_dung_vong_heartbeat', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.heartbeatHangs = true;
      final start = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 24));
      final n = repo.heartbeatCount - start;
      expect(n, inInclusiveRange(5, 7),
          reason: 'mỗi lần chờ tối đa 3 s rồi vẫn gọi tiếp mỗi 4 s');
      expect(find.text(kLeftByTimeout), findsNothing);
      expectOnlineGameScreen();
      repo.heartbeatHangs = false;
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC1_loi_mang_cua_heartbeat_bi_bo_qua', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.heartbeatErrors.addAll(const [
        AppError(AppErrorCode.network),
        AppError(AppErrorCode.serverUnavailable),
      ]);
      await pumpHeartbeat(tester);
      await pumpHeartbeat(tester);
      await pumpHeartbeat(tester);
      expectOnlineGameScreen();
      expect(_offlineShown(), isFalse);
      expect(find.text(kLeftByTimeout), findsNothing);
      expect(find.text(kNoNetwork), findsNothing,
          reason: 'mất kết nối của chính mình không có thông báo (mục 6)');
      await closeApp(tester);
    });
  });

  group('FR-010 AC1 — "Đối thủ đang offline"', () {
    testWidgets('test_FR_010_AC1_doi_thu_offline_hien_trong_5_giay', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      expect(_offlineShown(), isFalse);
      repo.opponentOnline = false;
      final s = await _secondsUntil(tester, _offlineShown);
      expect(s, isNotNull);
      // Máy chủ báo offline sau T_off = 9 s (test máy chủ); app hiện trong
      // ≤ 5 s sau đó → tổng ≤ 14 s ≤ 15 s.
      expect(s, lessThanOrEqualTo(5));
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC1_doi_thu_ket_noi_lai_tu_an_trong_5_giay', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.opponentOnline = false;
      await _secondsUntil(tester, _offlineShown);
      expect(_offlineShown(), isTrue);
      repo.opponentOnline = true;
      final s = await _secondsUntil(tester, () => !_offlineShown());
      expect(s, isNotNull);
      expect(s, lessThanOrEqualTo(5));
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC1_doi_thu_offline_minh_van_dat_quan_duoc', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.opponentOnline = false;
      await _secondsUntil(tester, _offlineShown);
      await onlineTap(tester, 1, 1);
      expect(repo.calls, contains('makeMove:1,1:seq1'));
      expect(markAt(1, 1), kMarkX);
      expect(repo.serverMoves, hasLength(1));
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC1_van_da_ket_thuc_van_hien_doi_thu_offline', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.opponentResigns();
      await tester.pumpAndSettle();
      expectOnlineResult(kYouWin);
      repo.opponentOnline = false;
      final s = await _secondsUntil(tester, _offlineShown);
      expect(s, isNotNull);
      expect(s, lessThanOrEqualTo(5));
      expect(find.text(kRematch), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC1_doi_thu_bi_tinh_roi_chuyen_sang_da_roi_phong',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.opponentOnline = false;
      await _secondsUntil(tester, _offlineShown);
      repo.opponentLeaves();
      await tester.pumpAndSettle();
      await pumpHeartbeat(tester);
      expect(find.text(kOpponentLeft), findsOneWidget);
      expect(_offlineShown(), isFalse);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC1_man_cho_khong_hien_doi_thu_offline', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()..opponentOnline = false;
      await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      await tester.pump(const Duration(seconds: 12));
      expect(_offlineShown(), isFalse);
      await closeApp(tester);
    });
  });

  group('FR-010 AC6 — đối thủ bị tính rời (phía app)', () {
    testWidgets('test_FR_010_AC6_lo_su_kien_heartbeat_bao_doi_thu_da_roi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      repo.emitRealtime = false;
      repo.opponentLeaves();
      final s = await _secondsUntil(
        tester,
        () => find.text(kOpponentLeft).evaluate().isNotEmpty,
      );
      expect(s, isNotNull);
      // Máy chủ gỡ sau T_leave = 64 s; app biết trong ≤ 5 s → ≤ 69 s ≤ 75 s.
      expect(s, lessThanOrEqualTo(5));
      expectOnlineResult(kYouWin);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC6_chu_phong_bi_xoa_phong_khi_cho_khong_lam_khach_loi',
        (tester) async {
      final repo = FakeOnlineRepository()
        ..joinError = const AppError(AppErrorCode.roomNotFound);
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapJoinRoom(tester, 'K7M2QX');
      expect(find.text(kRoomNotFound), findsOneWidget);
      expect(isOnLobby(), isTrue);
      await closeApp(tester);
    });
  });

  group('FR-010 AC7 — nền dưới 60 giây vẫn ở trong ván', () {
    testWidgets('test_FR_010_AC7_xuong_nen_dung_heartbeat_dong_kenh_khong_roi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await goBackground(tester);
      final n = repo.heartbeatCount;
      expect(repo.calls, contains('closeRoomChannel'));
      await tester.pump(const Duration(seconds: 50));
      expect(repo.heartbeatCount, n, reason: 'ở nền không gửi heartbeat');
      expect(repo.calls, isNot(contains('leaveRoom')));
      expect(repo.channelOpen, isFalse);
      await goForeground(tester);
      await tester.pumpAndSettle();
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC7_quay_lai_heartbeat_truoc_roi_tai_lai_roi_mo_kenh',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await goBackground(tester);
      await tester.pump(const Duration(seconds: 30));
      final mark = repo.calls.length;
      await goForeground(tester);
      await tester.pumpAndSettle();
      final after = repo.calls.sublist(mark);
      expect(after.first, 'heartbeat', reason: 'heartbeat ngay khi quay lại');
      final iRoom = after.indexOf('fetchRoom');
      final iMoves = after.indexWhere((c) => c.startsWith('fetchMoves'));
      final iWatch = after.indexOf('watchRoom');
      expect(iRoom, greaterThan(0));
      expect(iMoves, greaterThan(0));
      expect(iWatch, greaterThan(iRoom));
      expect(iWatch, greaterThan(iMoves));
      expect(repo.channelOpen, isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC7_quay_lai_thay_dung_ban_hien_tai_va_choi_tiep', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await goBackground(tester);
      repo.opponentMoves(1, 1);
      await tester.pump(const Duration(seconds: 50));
      await goForeground(tester);
      await tester.pumpAndSettle();
      expect(boardSnapshot(), 'X...O....');
      await onlineTap(tester, 2, 2);
      expect(repo.calls.last, 'makeMove:2,2:seq3');
      expect(markAt(2, 2), kMarkX);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC7_inactive_khong_tinh_la_nen', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      final n = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 12));
      expect(repo.heartbeatCount, greaterThan(n));
      expect(repo.calls, isNot(contains('closeRoomChannel')));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC7_man_cho_xuong_nen_cung_dung_heartbeat', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      await goBackground(tester);
      final n = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 40));
      expect(repo.heartbeatCount, n);
      expect(repo.calls, isNot(contains('leaveRoom')));
      repo.opponentJoins();
      await goForeground(tester);
      await tester.pumpAndSettle();
      expectOnlineGameScreen();
      await closeApp(tester);
    });
  });

  group('FR-010 AC8, F3 — bị tính rời do mất kết nối', () {
    for (final code in [AppErrorCode.notAPlayer, AppErrorCode.roomNotFound]) {
      testWidgets('test_FR_010_AC8_heartbeat_bao_${code.name}_thi_bao_va_ve_man_chinh',
          (tester) async {
        final repo = FakeOnlineRepository();
        final sound = await pumpAppP5(tester, repo);
        await hostPlaying(tester, repo);
        await onlineTap(tester, 0, 0);
        sound.clear();
        repo.heartbeatErrors.add(AppError(code));
        await pumpHeartbeat(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(kLeftByTimeout), findsOneWidget);
        expect(isOnHomeScreen(), isTrue);
        expect(sound.calls, isEmpty);
        expect(repo.calls, isNot(contains('leaveRoom')));
        await closeApp(tester);
      });
    }

    testWidgets('test_FR_010_AC8_quay_lai_tu_nen_sau_70_giay_thi_bao_va_ve_man_chinh',
        (tester) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      sound.clear();
      await goBackground(tester);
      await tester.pump(const Duration(seconds: 70));
      repo.expireMe();
      await goForeground(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(kLeftByTimeout), findsOneWidget);
      expect(isOnHomeScreen(), isTrue);
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC8_F3_van_da_ket_thuc_van_bao_va_ve_man_chinh', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.opponentResigns();
      await tester.pumpAndSettle();
      expectOnlineResult(kYouWin);
      sound.clear();
      await goBackground(tester);
      await tester.pump(const Duration(seconds: 70));
      repo.expireMe();
      await goForeground(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(kLeftByTimeout), findsOneWidget);
      expect(isOnHomeScreen(), isTrue);
      expect(sound.calls, isEmpty);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC8_F3_dang_cho_dong_y_choi_lai_van_bao', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.opponentResigns();
      await tester.pumpAndSettle();
      await tapButton(tester, kRematch);
      expect(find.text(kWaitingRematch), findsOneWidget);
      repo.expireMe();
      await pumpHeartbeat(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(kLeftByTimeout), findsOneWidget);
      expect(isOnHomeScreen(), isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC8_chu_phong_o_man_cho_bi_xoa_phong_thi_bao', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      await goBackground(tester);
      await tester.pump(const Duration(seconds: 70));
      repo.expireMe();
      expect(repo.hasRoom, isFalse);
      await goForeground(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(kLeftByTimeout), findsOneWidget);
      expect(isOnHomeScreen(), isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC8_sau_khi_bi_tinh_roi_khong_con_heartbeat', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.expireMe();
      await pumpHeartbeat(tester);
      await tester.pump(const Duration(seconds: 1));
      final n = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 20));
      expect(repo.heartbeatCount, n);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC8_tat_app_mo_lai_luon_o_man_chinh', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
      final n = repo.calls.length;
      await pumpAppP5(tester, repo, prefs: null);
      expect(isOnHomeScreen(), isTrue);
      expect(isOnlineBoardShown(), isFalse);
      await tester.pump(const Duration(seconds: 10));
      expect(repo.calls.length, n, reason: 'không tự vào lại phòng cũ');
      await closeApp(tester);
    });
  });

  group('FR-015 AC2 (online) — mở Cài đặt từ ván không tính là rời', () {
    testWidgets('test_FR_015_AC2_cai_dat_tu_van_online_heartbeat_van_chay', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await tapSettingsButton(tester);
      expect(isOnSettingsScreen(), isTrue);
      final n = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 70));
      expect(repo.heartbeatCount - n, greaterThanOrEqualTo(15));
      expect(repo.calls, isNot(contains('leaveRoom')));
      expect(repo.calls, isNot(contains('closeRoomChannel')));
      await pressSystemBack(tester);
      expectOnlineGameScreen();
      expect(boardSnapshot(), 'X........');
      expect(repo.meInRoom, isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_015_AC2_cai_dat_tu_van_online_van_nhan_nuoc_doi_thu', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await tapSettingsButton(tester);
      repo.opponentMoves(1, 1);
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      expect(boardSnapshot(), 'X...O....');
      await onlineTap(tester, 2, 2);
      expect(repo.calls.last, 'makeMove:2,2:seq3');
      await closeApp(tester);
    });

    testWidgets('test_FR_015_AC2_cai_dat_tu_man_cho_khong_roi_phong', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      await tapSettingsButton(tester);
      final n = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 12));
      expect(repo.heartbeatCount, greaterThan(n));
      expect(repo.calls, isNot(contains('leaveRoom')));
      await pressSystemBack(tester);
      expect(find.text(kWaitingOpponent), findsOneWidget);
      await closeApp(tester);
    });
  });

  group('FR-015 AC3 — đổi tên khi đang ở phòng chỉ áp dụng cho phòng sau', () {
    testWidgets('test_FR_015_AC3_doi_ten_trong_phong_ten_hien_tai_khong_doi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository(opponentName: 'Bạn Bè');
      await pumpAppP5(tester, repo, name: 'Mon');
      await hostPlaying(tester, repo);
      expect(find.textContaining('Mon'), findsWidgets);
      expect(find.textContaining('Bạn Bè'), findsWidgets);
      await tapSettingsButton(tester);
      await tester.enterText(displayNameField(), 'Tèo');
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      expect(find.textContaining('Mon'), findsWidgets,
          reason: 'tên trong phòng hiện tại không đổi');
      expect(find.textContaining('Tèo'), findsNothing);
      expect(
        repo.calls.where((c) => c.contains('Tèo')),
        isEmpty,
        reason: 'không gửi tên mới lên phòng hiện tại',
      );
      await closeApp(tester);
    });

    testWidgets('test_FR_015_AC3_phong_sau_dung_ten_moi', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo, name: 'Mon');
      await hostPlaying(tester, repo);
      await tapSettingsButton(tester);
      await tester.enterText(displayNameField(), 'Tèo');
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      await leaveAndConfirmIfAsked(tester);
      expect(isOnHomeScreen(), isTrue);
      await openLobby(tester);
      expect(fieldText(tester, nameField), 'Tèo');
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(
        repo.calls.where((c) => c.startsWith('createRoom')).toList(),
        ['createRoom:classic3x3:Mon', 'createRoom:classic3x3:Tèo'],
      );
      await closeApp(tester);
    });
  });
}
