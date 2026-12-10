// Phase 5 — màn ván online (widget test qua app thật với `OnlineRepository`
// giả đóng vai máy chủ và đối thủ).
// Yêu cầu: FR-009 AC1–AC5 (phía app), FR-004 AC1 (online), FR-001 AC3
// (online, trong ván), FR-010 AC3–AC4, FR-011 AC1–AC4 (phía app).
// Điểm bám: test/helpers/ui_hooks.dart, ui_hooks_p4.dart, ui_hooks_p5.dart.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/online/online.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p3.dart' show expectWinLine;
import '../helpers/app_harness_p4.dart';
import '../helpers/app_harness_p5.dart';
import '../helpers/online_fake.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p5.dart';

void main() {
  group('FR-009 AC1 — nước đi hiện trên máy đối thủ', () {
    testWidgets('test_FR_009_AC1_nuoc_doi_thu_hien_ngay_khi_co_su_kien', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(2, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(markAt(2, 0), kMarkX);
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC1_quan_cua_minh_hien_ngay_truoc_khi_may_chu_tra_loi',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveGate = Completer<void>();
      await tester.tap(find.byKey(cellKey(1, 1)));
      await tester.pump();
      expect(markAt(1, 1), kMarkX, reason: 'đặt lạc quan');
      expect(repo.calls.last, 'makeMove:1,1:seq1');
      repo.makeMoveGate!.complete();
      await tester.pumpAndSettle();
      expect(markAt(1, 1), kMarkX);
      expect(repo.serverMoves, [(cell: (x: 1, y: 1), mark: Mark.x)]);
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC1_ban_vo_han_nuoc_doi_thu_hien', (tester) async {
      final repo = FakeOnlineRepository(joinBoardType: BoardType.infinite);
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      expect(infMarkAt(tester, 0, 0), Mark.x);
      await tapInfCell(tester, 1, 0);
      expect(infMarkAt(tester, 1, 0), Mark.o);
      expect(repo.calls, contains('makeMove:1,0:seq2'));
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC1_su_kien_cua_chinh_nuoc_minh_khong_lam_hien_2_lan',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      repo.opponentMoves(1, 1);
      await tester.pumpAndSettle();
      expect(boardSnapshot(), 'X...O....');
      await closeApp(tester);
    });
  });

  group('FR-009 AC2 — không phải lượt tôi thì không đặt được', () {
    testWidgets('test_FR_009_AC2_cham_khi_luot_doi_thu_khong_gui', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await onlineTap(tester, 2, 2);
      expect(repo.makeMoveCount, 1);
      expect(markAt(2, 2), isNull);
      expect(boardSnapshot(), 'X........');
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC2_dang_cho_phan_hoi_thi_khong_gui_nuoc_thu_2', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveGate = Completer<void>();
      await tester.tap(find.byKey(cellKey(0, 0)));
      await tester.pump();
      await tester.tap(find.byKey(cellKey(1, 0)), warnIfMissed: false);
      await tester.pump();
      expect(repo.makeMoveCount, 1);
      expect(markAt(1, 0), isNull);
      repo.makeMoveGate!.complete();
      await tester.pumpAndSettle();
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC2_may_chu_tu_choi_sai_luot_thi_go_quan', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveErrors.add(const AppError(AppErrorCode.notYourTurn));
      await onlineTap(tester, 0, 0);
      expect(markAt(0, 0), isNull, reason: 'máy chủ từ chối → gỡ quân');
      expect(repo.serverMoves, isEmpty);
      await closeApp(tester);
    });
  });

  group('FR-009 AC3 — ô đã có quân hoặc ván đã kết thúc', () {
    testWidgets('test_FR_009_AC3_cham_o_da_co_quan_khong_gui', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      repo.opponentMoves(1, 1);
      await tester.pumpAndSettle();
      await onlineTap(tester, 1, 1);
      expect(repo.makeMoveCount, 1);
      expect(markAt(1, 1), kMarkO);
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC3_van_da_ket_thuc_cham_o_trong_khong_gui', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await playAlternating(tester, repo, mine: [
        [0, 0], [1, 0], [2, 0],
      ], theirs: [
        [0, 1], [1, 1],
      ]);
      expectOnlineResult(kYouWin);
      await onlineTap(tester, 2, 2);
      expect(repo.makeMoveCount, 3);
      expect(markAt(2, 2), isNull);
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC3_may_chu_bao_o_da_co_quan_thi_go_quan', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveErrors.add(const AppError(AppErrorCode.cellOccupied));
      await onlineTap(tester, 0, 0);
      expect(markAt(0, 0), isNull);
      expect(find.text(kAppErrorMessages['cellOccupied']!), findsOneWidget);
      await closeApp(tester);
    });
  });

  group('FR-009 AC4, FR-004 AC1 — kết quả do máy chủ xác định', () {
    testWidgets('test_FR_009_AC4_chua_co_tra_loi_may_chu_thi_chua_bao_thang', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await playAlternating(tester, repo, mine: [
        [0, 0], [1, 0],
      ], theirs: [
        [0, 1], [1, 1],
      ]);
      repo.makeMoveGate = Completer<void>();
      await tester.tap(find.byKey(cellKey(2, 0)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expectOnlineResult(null);
      repo.makeMoveGate!.complete();
      await tester.pumpAndSettle();
      expectOnlineResult(kYouWin);
      await closeApp(tester);
    });

    testWidgets('test_FR_004_AC1_online_minh_thang_to_duong_thang', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await playAlternating(tester, repo, mine: [
        [0, 0], [1, 1], [2, 2],
      ], theirs: [
        [1, 0], [2, 0],
      ]);
      expectOnlineResult(kYouWin);
      expectWinLine([
        [0, 0], [1, 1], [2, 2],
      ]);
      await closeApp(tester);
    });

    testWidgets('test_FR_004_AC1_online_doi_thu_thang_hien_ban_thua', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      await onlineTap(tester, 2, 2);
      repo.opponentMoves(0, 1);
      await tester.pumpAndSettle();
      await onlineTap(tester, 2, 1);
      repo.opponentMoves(0, 2);
      await tester.pumpAndSettle();
      expectOnlineResult(kYouLose);
      expectWinLine([
        [0, 0], [0, 1], [0, 2],
      ]);
      await closeApp(tester);
    });

    testWidgets('test_FR_004_AC1_online_hoa', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      // X O X / X O O / O X X
      await playAlternating(tester, repo, mine: [
        [0, 0], [2, 0], [0, 1], [1, 2], [2, 2],
      ], theirs: [
        [1, 0], [1, 1], [2, 1], [0, 2],
      ]);
      expectOnlineResult(kDraw);
      expectWinLine([]);
      await closeApp(tester);
    });

    testWidgets('test_FR_004_AC1_online_ban_vo_han_duong_thang_lay_tu_may_chu',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo, board: kBoardInfinite);
      for (var i = 0; i < 4; i++) {
        await tapInfCell(tester, i, 0);
        repo.opponentMoves(i, 3);
        await tester.pumpAndSettle();
      }
      await tapInfCell(tester, 4, 0);
      expectOnlineResult(kYouWin);
      expect(
        infiniteBoard(tester).winLine.toSet(),
        {for (var i = 0; i < 5; i++) (x: i, y: 0)},
      );
      await closeApp(tester);
    });
  });

  group('FR-009 AC5 — gửi thất bại', () {
    for (final code in [AppErrorCode.network, AppErrorCode.serverUnavailable]) {
      testWidgets('test_FR_009_AC5_${code.name}_go_quan_bao_gui_that_bai', (
        tester,
      ) async {
        final repo = FakeOnlineRepository();
        await pumpAppP5(tester, repo);
        await hostPlaying(tester, repo);
        repo.makeMoveErrors.add(AppError(code));
        await onlineTap(tester, 1, 1);
        expect(markAt(1, 1), isNull, reason: 'quân bị gỡ');
        expect(find.text(kSendFailed), findsOneWidget);
        await closeApp(tester);
      });
    }

    testWidgets('test_FR_009_AC5_khong_tu_gui_lai', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveErrors.add(const AppError(AppErrorCode.network));
      await onlineTap(tester, 1, 1);
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(repo.makeMoveCount, 1);
      expect(repo.serverMoves, isEmpty);
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC5_cham_lai_o_thi_gui_lai_cung_seq', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveErrors.add(const AppError(AppErrorCode.network));
      await onlineTap(tester, 1, 1);
      await onlineTap(tester, 1, 1);
      expect(
        repo.calls.where((c) => c.startsWith('makeMove')).toList(),
        ['makeMove:1,1:seq1', 'makeMove:1,1:seq1'],
      );
      expect(markAt(1, 1), kMarkX);
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC5_nuoc_da_toi_may_chu_thi_ban_hien_lai_quan', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      repo.makeMoveLostReply = const AppError(AppErrorCode.network);
      await tester.tap(find.byKey(cellKey(1, 1)));
      await tester.pumpAndSettle();
      expect(find.text(kSendFailed), findsOneWidget);
      expect(markAt(1, 1), kMarkX, reason: 'bàn theo trạng thái máy chủ');
      await onlineTap(tester, 0, 0);
      expect(repo.makeMoveCount, 1, reason: 'lượt đã sang đối thủ');
      await closeApp(tester);
    });

    testWidgets(
      'test_FR_009_AC5_mat_phan_hoi_va_lo_su_kien_heartbeat_tai_lai_ban',
      (tester) async {
        final repo = FakeOnlineRepository();
        await pumpAppP5(tester, repo);
        await hostPlaying(tester, repo);
        repo
          ..emitRealtime = false
          ..makeMoveLostReply = const AppError(AppErrorCode.network);
        await onlineTap(tester, 1, 1);
        expect(markAt(1, 1), isNull);
        await pumpHeartbeat(tester);
        await tester.pumpAndSettle();
        expect(markAt(1, 1), kMarkX, reason: 'move_count lệch → tải lại');
        await closeApp(tester);
      },
    );

    testWidgets('test_FR_009_AC5_lo_su_kien_heartbeat_tai_lai_roi_gui_dung_seq', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      repo.emitRealtime = false;
      repo.opponentMoves(2, 2);
      repo.emitRealtime = true;
      await tester.pump();
      // App chưa biết nước (2,2) của đối thủ, tưởng vẫn lượt đối thủ; chờ
      // heartbeat tải lại.
      await pumpHeartbeat(tester);
      await tester.pumpAndSettle();
      expect(markAt(2, 2), kMarkO);
      await onlineTap(tester, 1, 1);
      expect(repo.calls.last, 'makeMove:1,1:seq3');
      await closeApp(tester);
    });

    testWidgets('test_FR_009_AC5_doi_thu_di_khi_lo_su_kien_heartbeat_ve_lai', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.emitRealtime = false;
      repo.opponentMoves(0, 0);
      await pumpHeartbeat(tester);
      await tester.pumpAndSettle();
      expect(markAt(0, 0), kMarkX);
      expect(repo.calls, contains('fetchMoves:1'));
      await closeApp(tester);
    });
  });

  group('FR-001 AC3 (online), FR-010 AC4 — rời ván đang chơi', () {
    testWidgets('test_FR_001_AC3_quay_lai_khi_dang_choi_hoi_xac_nhan_noi_ro_thua',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isTrue);
      expect(find.textContaining('thua'), findsWidgets,
          reason: 'hộp nói rõ rời ván đang chơi là thua');
      await closeApp(tester);
    });

    testWidgets('test_FR_001_AC3_huy_thi_o_lai_van_khong_doi_gi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      sound.clear();
      await pressSystemBack(tester);
      await cancelDialog(tester);
      expect(boardSnapshot(), 'X........');
      expect(repo.calls, isNot(contains('leaveRoom')));
      expect(sound.calls, isEmpty);
      repo.opponentMoves(1, 1);
      await tester.pumpAndSettle();
      expect(markAt(1, 1), kMarkO, reason: 'ván vẫn chạy');
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC4_nut_roi_phong_hoi_xac_nhan_noi_ro_thua', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await tapButton(tester, kLeaveRoom);
      expect(isConfirmDialogOpen(), isTrue);
      expect(find.textContaining('thua'), findsWidgets);
      await cancelDialog(tester);
      expect(repo.calls, isNot(contains('leaveRoom')));
      expectOnlineGameScreen();
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC4_dong_y_roi_phong_thi_thua_va_ve_man_chinh', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await tapButton(tester, kLeaveRoom);
      await confirmDialog(tester);
      expect(repo.calls.where((c) => c == 'leaveRoom'), hasLength(1));
      expect(repo.roomJson['result'], 'O', reason: 'đối thủ thắng');
      expect(repo.roomJson['end_reason'], 'leave');
      expect(isOnHomeScreen(), isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC4_quay_lai_dong_y_cung_tinh_nhu_dau_hang', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      await confirmDialog(tester);
      expect(repo.calls, contains('leaveRoom'));
      expect(repo.roomJson['result'], 'X');
      expect(isOnHomeScreen(), isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC4_doi_thu_roi_thi_minh_thang_va_thay_doi_thu_da_roi',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      repo.opponentLeaves();
      await tester.pumpAndSettle();
      expectOnlineResult(kYouWin);
      expect(find.text(kOpponentLeft), findsOneWidget);
      expect(find.text(kRematch), findsNothing);
      expect(find.text(kLeaveRoom), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC4_sau_khi_roi_khong_con_heartbeat', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await tapButton(tester, kLeaveRoom);
      await confirmDialog(tester);
      final n = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 20));
      expect(repo.heartbeatCount, n);
      expect(find.text(kLeftByTimeout), findsNothing,
          reason: 'tự rời thì không báo rời do mất kết nối');
      await closeApp(tester);
    });
  });

  group('FR-010 AC3 — đầu hàng', () {
    testWidgets('test_FR_010_AC3_dau_hang_huy_thi_khong_doi_gi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await tapButton(tester, kResign);
      expect(isConfirmDialogOpen(), isTrue);
      await cancelDialog(tester);
      expect(repo.calls, isNot(contains('resign')));
      expectOnlineResult(null);
      expect(boardSnapshot(), 'X........');
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC3_dau_hang_dong_y_doi_thu_thang', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 0, 0);
      await tapButton(tester, kResign);
      await confirmDialog(tester);
      expect(repo.calls.where((c) => c == 'resign'), hasLength(1));
      expectOnlineResult(kYouLose);
      expect(repo.roomJson['result'], 'O');
      expectOnlineGameScreen();
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC3_doi_thu_dau_hang_minh_thay_ban_thang', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      repo.opponentResigns();
      await tester.pumpAndSettle();
      expectOnlineResult(kYouWin);
      expect(find.text(kRematch), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC3_van_ket_thuc_thi_khong_con_dat_quan', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await tapButton(tester, kResign);
      await confirmDialog(tester);
      await onlineTap(tester, 1, 1);
      expect(repo.makeMoveCount, 0);
      expect(markAt(1, 1), isNull);
      await closeApp(tester);
    });
  });

  group('FR-011 — chơi lại', () {
    Future<void> hostWinsFirstGame(
      WidgetTester tester,
      FakeOnlineRepository repo,
    ) async {
      await hostPlaying(tester, repo);
      await playAlternating(tester, repo, mine: [
        [0, 0], [1, 0], [2, 0],
      ], theirs: [
        [0, 1], [1, 1],
      ]);
      expectOnlineResult(kYouWin);
    }

    testWidgets('test_FR_011_AC2_mot_nguoi_bam_thay_dang_cho_doi_thu_dong_y', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWinsFirstGame(tester, repo);
      await tapButton(tester, kRematch);
      expect(repo.calls.where((c) => c == 'requestRematch'), hasLength(1));
      expect(find.text(kWaitingRematch), findsOneWidget);
      expect(find.text(kRematch), findsNothing);
      expect(markAt(0, 0), kMarkX, reason: 'bàn cũ giữ nguyên khi chờ');
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC1_ca_2_bam_van_moi_nguoi_thua_di_truoc', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWinsFirstGame(tester, repo);
      await tapButton(tester, kRematch);
      repo.opponentRequestsRematch();
      await tester.pumpAndSettle();
      expect(boardSnapshot(), '.........', reason: 'ván mới, bàn trống');
      expectOnlineResult(null);
      expect(find.text(kWaitingRematch), findsNothing);
      await onlineTap(tester, 1, 1);
      expect(repo.makeMoveCount, 3, reason: 'người thắng không đi trước');
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      expect(markAt(0, 0), kMarkX, reason: 'đối thủ (người thua) cầm X');
      await onlineTap(tester, 1, 1);
      expect(markAt(1, 1), kMarkO);
      expect(repo.calls.last, 'makeMove:1,1:seq2');
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC1_doi_thu_bam_truoc_minh_bam_sau_vao_van_moi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      repo.opponentResigns();
      await tester.pumpAndSettle();
      repo.opponentRequestsRematch();
      await tester.pumpAndSettle();
      expect(find.text(kRematch), findsOneWidget);
      await tapButton(tester, kRematch);
      expect(boardSnapshot(), '.........');
      expect(repo.roomJson['x_player'], kOppId,
          reason: 'chủ phòng thua (đầu hàng) → cầm X');
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC3_van_truoc_hoa_nguoi_di_sau_di_truoc', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await playAlternating(tester, repo, mine: [
        [0, 0], [2, 0], [0, 1], [1, 2], [2, 2],
      ], theirs: [
        [1, 0], [1, 1], [2, 1], [0, 2],
      ]);
      expectOnlineResult(kDraw);
      await tapButton(tester, kRematch);
      repo.opponentRequestsRematch();
      await tester.pumpAndSettle();
      await onlineTap(tester, 1, 1);
      expect(repo.makeMoveCount, 5, reason: 'mình đi trước ván trước');
      repo.opponentMoves(1, 1);
      await tester.pumpAndSettle();
      expect(markAt(1, 1), kMarkX);
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC4_doi_thu_roi_truoc_khi_bam_an_choi_lai', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWinsFirstGame(tester, repo);
      expect(find.text(kRematch), findsOneWidget);
      repo.opponentLeaves();
      await tester.pumpAndSettle();
      expect(find.text(kRematch), findsNothing);
      expect(find.text(kOpponentLeft), findsOneWidget);
      expect(find.text(kLeaveRoom), findsOneWidget);
      expectOnlineResult(kYouWin);
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC4_doi_thu_roi_khi_dang_cho_dong_y', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWinsFirstGame(tester, repo);
      await tapButton(tester, kRematch);
      expect(find.text(kWaitingRematch), findsOneWidget);
      repo.opponentLeaves();
      await tester.pumpAndSettle();
      expect(find.text(kWaitingRematch), findsNothing);
      expect(find.text(kRematch), findsNothing);
      expect(find.text(kOpponentLeft), findsOneWidget);
      expect(find.text(kLeaveRoom), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC4_may_chu_bao_OPPONENT_LEFT_thi_an_choi_lai', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWinsFirstGame(tester, repo);
      repo.emitRealtime = false;
      repo.opponentLeaves();
      await tapButton(tester, kRematch);
      expect(find.text(kRematch), findsNothing);
      expect(find.text(kOpponentLeft), findsOneWidget);
      expect(find.text(kLeaveRoom), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC4_doi_thu_roi_bam_roi_phong_ve_man_chinh', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostWinsFirstGame(tester, repo);
      repo.opponentLeaves();
      await tester.pumpAndSettle();
      sound.clear();
      await leaveAndConfirmIfAsked(tester);
      expect(repo.calls, contains('leaveRoom'));
      expect(repo.hasRoom, isFalse, reason: 'người cuối rời → phòng xoá');
      expect(isOnHomeScreen(), isTrue);
      expect(sound.calls, isEmpty, reason: 'ván đã xong, rời không có âm');
      await closeApp(tester);
    });

    testWidgets('test_FR_011_AC1_ban_vo_han_choi_lai_ve_lai_ban_trong', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo, board: kBoardInfinite);
      await tapInfCell(tester, 0, 0);
      repo.opponentResigns();
      await tester.pumpAndSettle();
      await tapButton(tester, kRematch);
      repo.opponentRequestsRematch();
      await tester.pumpAndSettle();
      expect(infCells(tester), isEmpty);
      expect(infiniteBoard(tester).winLine, isEmpty);
      await closeApp(tester);
    });
  });
}
