// Phase 5 — sảnh Chơi online, tạo/vào phòng, màn chờ (widget test qua app
// thật với `OnlineRepository` giả).
// Yêu cầu: FR-008 AC1–AC10 (phía app), FR-001 AC2 (online: chọn bàn khi Tạo
// phòng, không chọn khi Vào phòng), FR-001 AC3 (quay lại ở màn chờ),
// FR-010 AC5 (chủ phòng rời khi chờ), NFR-007 (kiểm tra ở client).
// Điểm bám: test/helpers/ui_hooks.dart, ui_hooks_p2.dart, ui_hooks_p5.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tic_tac_toe/modules/board_ui/board_ui.dart' show InfiniteBoard;
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/online/online.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p2.dart';
import '../helpers/app_harness_p5.dart';
import '../helpers/online_fake.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p2.dart';
import '../helpers/ui_hooks_p5.dart';

List<String> _netCalls(FakeOnlineRepository r) => r.calls
    .where((c) => c.startsWith('createRoom') || c.startsWith('joinRoom'))
    .toList();

void main() {
  group('FR-008 AC1 — Tạo phòng: mã 6 ký tự, sao chép, đang chờ', () {
    testWidgets('test_FR_008_AC1_tao_phong_hien_ma_va_dang_cho_doi_thu', (
      tester,
    ) async {
      final repo = FakeOnlineRepository(code: 'K7M2QX');
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(repo.calls, contains('createRoom:classic3x3:$kMyName'));
      expect(find.text('K7M2QX'), findsOneWidget, reason: 'mã phòng');
      expect(find.text(kWaitingOpponent), findsOneWidget);
      expect(isOnlineBoardShown(), isFalse, reason: 'chưa có bàn cờ');
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC1_nut_sao_chep_chep_dung_ma', (tester) async {
      final repo = FakeOnlineRepository(code: 'ABC234');
      await pumpAppP5(tester, repo);
      final copied = captureClipboard(tester);
      await hostWaiting(tester);
      final byTooltip = find.byTooltip(kCopyCode);
      final target = byTooltip.evaluate().isNotEmpty
          ? byTooltip
          : find.text(kCopyCode);
      expect(target, findsOneWidget, reason: 'nút "$kCopyCode"');
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(copied, ['ABC234']);
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC1_tao_phong_ban_vo_han_gui_dung_loai_ban', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoardInfinite);
      expect(_netCalls(repo), ['createRoom:infinite:$kMyName']);
      expect(find.text(kWaitingOpponent), findsOneWidget);
      await closeApp(tester);
    });
  });

  group('FR-001 AC2 (online) — chọn bàn khi Tạo phòng, không khi Vào phòng', () {
    testWidgets('test_FR_001_AC2_sanh_chua_hien_lua_chon_ban', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      expect(find.text(kCreateRoom), findsOneWidget);
      expect(find.text(kJoinRoom), findsOneWidget);
      expect(codeField, findsOneWidget, reason: 'ô mã phòng');
      expect(boardChoiceVisible(), isFalse);
      await tapCreateRoom(tester);
      expect(boardChoiceVisible(), isTrue,
          reason: 'Tạo phòng → được chọn 3×3 hoặc Vô hạn');
      expect(_netCalls(repo), isEmpty, reason: 'chưa chọn bàn thì chưa tạo');
      await closeApp(tester);
    });

    testWidgets('test_FR_001_AC2_vao_phong_khong_hoi_loai_ban', (tester) async {
      final repo = FakeOnlineRepository(joinBoardType: BoardType.infinite);
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapJoinRoom(tester, 'K7M2QX');
      expect(_netCalls(repo), ['joinRoom:K7M2QX:$kMyName']);
      expect(find.textContaining(kBoard3x3), findsNothing);
      expect(find.byType(InfiniteBoard), findsOneWidget,
          reason: 'dùng loại bàn chủ phòng đã chọn');
      await closeApp(tester);
    });

    testWidgets('test_FR_001_AC2_khach_thay_nhan_ban_vo_han_cua_phong', (
      tester,
    ) async {
      final repo = FakeOnlineRepository(joinBoardType: BoardType.infinite);
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      expect(find.textContaining(kOnlineBoardLabelInfinite), findsOneWidget);
      expect(find.textContaining(kOnlineBoardLabel3x3), findsNothing);
      await closeApp(tester);
    });

    testWidgets('test_FR_001_AC2_khach_thay_nhan_ban_3x3_cua_phong', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      expect(find.textContaining(kOnlineBoardLabel3x3), findsOneWidget);
      expect(find.textContaining(kOnlineBoardLabelInfinite), findsNothing);
      expect(find.byKey(cellKey(2, 2)), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('test_FR_001_AC2_chu_phong_thay_nhan_ban_khi_vao_van', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo, board: kBoardInfinite);
      expect(find.byType(InfiniteBoard), findsOneWidget);
      expect(find.textContaining(kOnlineBoardLabelInfinite), findsOneWidget);
      await closeApp(tester);
    });
  });

  group('FR-008 AC2 — người thứ 2 vào phòng, cả 2 sang màn ván', () {
    testWidgets('test_FR_008_AC2_khach_vao_phong_sang_man_van_ngay', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tester.enterText(codeField, 'K7M2QX');
      await tester.tap(find.text(kJoinRoom).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(isOnlineBoardShown(), isTrue,
          reason: 'vào màn ván ngay khi joinRoom trả về');
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC2_chu_phong_sang_man_van_khi_khach_vao', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      expect(repo.calls, contains('watchRoom'),
          reason: 'màn chờ nghe sự kiện phòng');
      repo.opponentJoins();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(isOnlineBoardShown(), isTrue);
      expect(find.text(kWaitingOpponent), findsNothing);
      await closeApp(tester);
    });

    testWidgets(
      'test_FR_008_AC2_lo_su_kien_thi_heartbeat_dua_chu_phong_vao_van',
      (tester) async {
        final repo = FakeOnlineRepository();
        await pumpAppP5(tester, repo);
        await hostWaiting(tester);
        repo.emitRealtime = false;
        repo.opponentJoins();
        await pumpHeartbeat(tester);
        await tester.pumpAndSettle();
        expect(isOnlineBoardShown(), isTrue,
            reason: 'heartbeat báo status khác → tải lại phòng');
        await closeApp(tester);
      },
    );
  });

  group('FR-008 AC3, AC10 — vào phòng lỗi', () {
    final cases = {
      'khong_tim_thay_phong': (AppErrorCode.roomNotFound, kRoomNotFound),
      'phong_da_du_nguoi': (AppErrorCode.roomFull, kRoomFull),
      'phong_da_ket_thuc': (AppErrorCode.roomFinished, kRoomFinished),
    };
    cases.forEach((name, c) {
      testWidgets('test_FR_008_AC3_${name}_hien_dung_chu_o_lai_sanh', (
        tester,
      ) async {
        final repo = FakeOnlineRepository()..joinError = AppError(c.$1);
        await pumpAppP5(tester, repo);
        await openLobby(tester);
        await tapJoinRoom(tester, 'K7M2QX');
        expect(find.text(c.$2), findsOneWidget);
        expect(isOnLobby(), isTrue);
        expect(isOnlineBoardShown(), isFalse);
        await closeApp(tester);
      });
    });

    testWidgets('test_FR_008_AC10_vao_cung_luc_nguoi_thua_thay_du_nguoi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()
        ..joinError = const AppError(AppErrorCode.roomFull);
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapJoinRoom(tester, 'k7m-2qx');
      expect(_netCalls(repo), ['joinRoom:K7M2QX:$kMyName']);
      expect(find.text(kRoomFull), findsOneWidget);
      expect(isOnLobby(), isTrue);
      await closeApp(tester);
    });
  });

  group('FR-008 AC4 — ván đầu chủ phòng đi trước (X)', () {
    testWidgets('test_FR_008_AC4_chu_phong_dat_quan_dau_tien_la_X', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostPlaying(tester, repo);
      await onlineTap(tester, 1, 1);
      expect(repo.calls, contains('makeMove:1,1:seq1'));
      expect(markAt(1, 1), kMarkX);
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC4_khach_khong_di_truoc', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      await onlineTap(tester, 1, 1);
      expect(repo.makeMoveCount, 0, reason: 'chưa tới lượt khách');
      expect(markAt(1, 1), isNull);
      repo.opponentMoves(0, 0);
      await tester.pumpAndSettle();
      expect(markAt(0, 0), kMarkX, reason: 'chủ phòng cầm X');
      await onlineTap(tester, 1, 1);
      expect(markAt(1, 1), kMarkO);
      expect(repo.calls, contains('makeMove:1,1:seq2'));
      await closeApp(tester);
    });
  });

  group('FR-008 AC5 — danh tính ẩn danh, tên lưu lại, được trùng tên', () {
    testWidgets('test_FR_008_AC5_dang_nhap_an_danh_truoc_khi_tao_phong', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoard3x3);
      final iSign = repo.calls.indexOf('ensureSignedIn');
      final iCreate = repo.calls.indexWhere((c) => c.startsWith('createRoom'));
      expect(iSign, greaterThanOrEqualTo(0));
      expect(iSign, lessThan(iCreate));
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC5_khong_co_o_email_mat_khau', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      expect(find.textContaining('Email'), findsNothing);
      expect(find.textContaining('Mật khẩu'), findsNothing);
      expect(find.textContaining('Đăng ký'), findsNothing);
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC5_o_ten_dien_san_ten_da_luu', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo, name: 'Bin');
      await openLobby(tester);
      expect(fieldText(tester, nameField), 'Bin');
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC5_ten_nhap_o_sanh_duoc_luu_cho_lan_sau', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo, name: null);
      await openLobby(tester);
      expect(fieldText(tester, nameField), '');
      await typeName(tester, '  Mèo  ');
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(_netCalls(repo), ['createRoom:classic3x3:Mèo']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kPrefDisplayName), 'Mèo');
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC5_ten_trung_voi_doi_thu_van_vao_duoc', (
      tester,
    ) async {
      final repo = FakeOnlineRepository(opponentName: kMyName);
      await pumpAppP5(tester, repo);
      await guestPlaying(tester, repo);
      expect(find.textContaining(kMyName), findsWidgets);
      await closeApp(tester);
    });
  });

  group('FR-008 AC6 — mã phòng sai bị chặn ở client', () {
    const bad = {
      'co_so_0': 'K7M2Q0',
      'co_chu_O': 'K7M2QO',
      'co_so_1': 'K7M2Q1',
      'co_chu_I': 'K7M2QI',
      'co_ky_tu_la': 'K7M2Q!',
      'dai_5': 'K7M2Q',
      'dai_7': 'K7M2QXA',
      'rong': '',
    };
    for (final MapEntry(key: name, value: code) in bad.entries) {
      testWidgets('test_FR_008_AC6_ma_${name}_bao_khong_hop_le', (
        tester,
      ) async {
        final repo = FakeOnlineRepository();
        await pumpAppP5(tester, repo);
        await openLobby(tester);
        await tapJoinRoom(tester, code);
        expect(find.text(kInvalidCode), findsOneWidget);
        expect(_netCalls(repo), isEmpty, reason: 'không gọi máy chủ');
        expect(repo.calls, isNot(contains('hasNetwork')));
        expect(isOnLobby(), isTrue);
        await closeApp(tester);
      });
    }

    testWidgets('test_FR_008_AC6_ma_chu_thuong_dau_cach_gach_noi_duoc_chuan_hoa',
        (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapJoinRoom(tester, ' k7m-2q x ');
      expect(_netCalls(repo), ['joinRoom:K7M2QX:$kMyName']);
      expect(find.text(kInvalidCode), findsNothing);
      await closeApp(tester);
    });
  });

  group('FR-008 AC7 — không có mạng', () {
    testWidgets('test_FR_008_AC7_tao_phong_khi_mat_mang_bao_va_o_lai', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()..network = false;
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(find.text(kNoNetwork), findsOneWidget);
      expect(_netCalls(repo), isEmpty);
      expect(isOnLobby(), isTrue);
      expect(find.text(kWaitingOpponent), findsNothing);
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC7_vao_phong_khi_mat_mang_bao_va_o_lai', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()..network = false;
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapJoinRoom(tester, 'K7M2QX');
      expect(find.text(kNoNetwork), findsOneWidget);
      expect(_netCalls(repo), isEmpty);
      expect(isOnLobby(), isTrue);
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC7_mat_mang_giua_chung_cung_bao_khong_co_mang', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()
        ..createError = const AppError(AppErrorCode.network);
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(find.text(kNoNetwork), findsOneWidget);
      expect(isOnLobby(), isTrue);
      await closeApp(tester);
    });
  });

  group('FR-008 AC8 — tên hiển thị sai bị chặn, lỗi tại ô nhập', () {
    final bad = {
      'rong': '',
      'toan_dau_cach': '    ',
      'dai_21_ky_tu': 'abcdefghijklmnopqrstu',
      'dai_21_emoji': '🇻🇳' * 21,
    };
    bad.forEach((name, value) {
      testWidgets('test_FR_008_AC8_tao_phong_ten_${name}_bi_chan', (
        tester,
      ) async {
        final repo = FakeOnlineRepository();
        await pumpAppP5(tester, repo);
        await openLobby(tester);
        await typeName(tester, value);
        await tapCreateRoom(tester);
        expect(errorAtField(nameField, kInvalidName), isTrue,
            reason: 'lỗi tại ô tên');
        expect(boardChoiceVisible(), isFalse);
        expect(_netCalls(repo), isEmpty, reason: 'không gọi mạng');
        expect(repo.calls, isNot(contains('hasNetwork')));
        await closeApp(tester);
      });

      testWidgets('test_FR_008_AC8_vao_phong_ten_${name}_bi_chan', (
        tester,
      ) async {
        final repo = FakeOnlineRepository();
        await pumpAppP5(tester, repo);
        await openLobby(tester);
        await typeName(tester, value);
        await tapJoinRoom(tester, 'K7M2QX');
        expect(errorAtField(nameField, kInvalidName), isTrue);
        expect(_netCalls(repo), isEmpty);
        expect(isOnLobby(), isTrue);
        await closeApp(tester);
      });
    });

    testWidgets('test_FR_008_AC8_ten_20_emoji_ghep_hop_le', (tester) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      final name = '👨‍👩‍👧' * 20;
      await typeName(tester, name);
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(errorAtField(nameField, kInvalidName), isFalse);
      expect(_netCalls(repo), ['createRoom:classic3x3:$name']);
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC8_ten_duoc_cat_2_dau_truoc_khi_gui', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await typeName(tester, '   abcdefghijklmnopqrst   ');
      await tapJoinRoom(tester, 'K7M2QX');
      expect(_netCalls(repo), ['joinRoom:K7M2QX:abcdefghijklmnopqrst']);
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC8_ten_luu_rong_thi_tao_phong_bi_chan', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo, name: null);
      await openLobby(tester);
      await tapCreateRoom(tester);
      expect(errorAtField(nameField, kInvalidName), isTrue);
      expect(_netCalls(repo), isEmpty);
      await closeApp(tester);
    });
  });

  group('FR-008 AC9 — đang ở phòng khác', () {
    testWidgets('test_FR_008_AC9_tao_phong_khi_con_o_phong_cu_bi_tu_choi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()
        ..createError = const AppError(AppErrorCode.alreadyInRoom);
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(find.text(kAlreadyInRoom), findsOneWidget);
      expect(isOnLobby(), isTrue);
      expect(repo.calls, isNot(contains('leaveRoom')),
          reason: 'app không tự rời phòng cũ');
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC9_vao_phong_khi_con_o_phong_cu_bi_tu_choi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()
        ..joinError = const AppError(AppErrorCode.alreadyInRoom);
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapJoinRoom(tester, 'K7M2QX');
      expect(find.text(kAlreadyInRoom), findsOneWidget);
      expect(isOnLobby(), isTrue);
      expect(repo.calls, isNot(contains('leaveRoom')));
      await closeApp(tester);
    });

    testWidgets('test_FR_008_AC9_thu_lai_sau_khi_may_chu_go_thi_tao_duoc', (
      tester,
    ) async {
      final repo = FakeOnlineRepository()
        ..createError = const AppError(AppErrorCode.alreadyInRoom);
      await pumpAppP5(tester, repo);
      await openLobby(tester);
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(find.text(kAlreadyInRoom), findsOneWidget);
      repo.createError = null;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapCreateRoom(tester, board: kBoard3x3);
      expect(find.text(kWaitingOpponent), findsOneWidget);
      await closeApp(tester);
    });
  });

  group('FR-001 AC3, FR-010 AC5 — quay lại ở màn chờ đối thủ', () {
    testWidgets('test_FR_001_AC3_quay_lai_man_cho_hoi_xac_nhan_huy_o_lai', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      await pressSystemBack(tester);
      expect(isConfirmDialogOpen(), isTrue);
      await cancelDialog(tester);
      expect(find.text(kWaitingOpponent), findsOneWidget);
      expect(repo.calls, isNot(contains('leaveRoom')));
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC5_dong_y_roi_man_cho_goi_leave_ve_man_chinh', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      final sound = await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      await pressSystemBack(tester);
      await confirmDialog(tester);
      expect(repo.calls.where((c) => c == 'leaveRoom'), hasLength(1));
      expect(repo.hasRoom, isFalse, reason: 'phòng trống bị xoá');
      expect(isOnHomeScreen(), isTrue);
      expect(sound.calls, isEmpty, reason: 'không tính thắng thua');
      await closeApp(tester);
    });

    testWidgets('test_FR_010_AC5_ve_man_chinh_thi_dung_heartbeat', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo);
      await hostWaiting(tester);
      await pressSystemBack(tester);
      await confirmDialog(tester);
      final n = repo.heartbeatCount;
      await tester.pump(const Duration(seconds: 20));
      expect(repo.heartbeatCount, n);
      expect(find.text(kLeftByTimeout), findsNothing);
      await closeApp(tester);
    });
  });

  group('NFR-007 — tên hiển thị đọc từ Cài đặt cũng được kiểm tra', () {
    testWidgets('test_NFR_007_ten_luu_qua_dai_tu_truoc_van_bi_chan', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo, name: 'x' * 25);
      await openLobby(tester);
      await tapCreateRoom(tester);
      expect(errorAtField(nameField, kInvalidName), isTrue);
      expect(_netCalls(repo), isEmpty);
      await closeApp(tester);
    });
  });

  group('FR-015 AC1 — tên trong Cài đặt dùng cho online', () {
    testWidgets('test_FR_015_AC1_doi_ten_trong_cai_dat_sanh_dien_ten_moi', (
      tester,
    ) async {
      final repo = FakeOnlineRepository();
      await pumpAppP5(tester, repo, name: 'Mon');
      await tapSettingsButton(tester);
      await tester.enterText(displayNameField(), 'Bin');
      await tester.pumpAndSettle();
      await pressSystemBack(tester);
      await openLobby(tester);
      expect(fieldText(tester, nameField), 'Bin');
      await closeApp(tester);
    });
  });
}
