// Phase 5 — kiểu online phía app: dựng `RoomSnapshot` / `PresenceState` từ
// JSON của máy chủ, kiểm tra dữ liệu từ mạng, mã lỗi → chữ tiếng Việt.
// Yêu cầu: FR-008 AC3, AC4, AC9 (chữ lỗi), FR-001 AC2 (loại bàn của phòng),
// FR-011 AC4 (đối thủ còn trong phòng), FR-010 AC8 (leftByTimeout),
// FR-009 AC5 (sendFailed), NFR-007 (input từ mạng được kiểm tra).
// Điểm bám: test/helpers/ui_hooks_p5.dart (fromJson, AppError).

import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/online/online.dart';

import '../helpers/ui_hooks_p5.dart';

const _host = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _guest = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
const _stranger = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';

Map<String, Object?> _room({Map<String, Object?> patch = const {}}) => {
  'id': '11111111-1111-4111-8111-111111111111',
  'code': 'K7M2QX',
  'board_type': 'infinite',
  'status': 'playing',
  'host_id': _host,
  'host_name': 'Mon',
  'guest_id': _guest,
  'guest_name': 'Bạn',
  'x_player': _host,
  'game_no': 1,
  'next_turn': 'O',
  'move_count': 1,
  'last_move': {'seq': 1, 'x': 0, 'y': 0, 'mark': 'X'},
  'result': null,
  'end_reason': null,
  'win_line': null,
  'rematch_host': false,
  'rematch_guest': false,
  'created_at': '2026-12-10T09:00:00Z',
  'updated_at': '2026-12-10T09:00:01Z',
  ...patch,
};

AppErrorCode _code(String name) =>
    AppErrorCode.values.firstWhere((c) => c.name == name);

void main() {
  group('RoomSnapshot.fromJson — đọc đúng room_state', () {
    test('test_FR_001_AC2_snapshot_giu_loai_ban_cua_phong_cho_ca_khach', () {
      final asGuest = RoomSnapshot.fromJson(_room(), myUserId: _guest);
      expect(asGuest.boardType, BoardType.infinite);
      final asHost = RoomSnapshot.fromJson(
        _room(patch: {'board_type': 'classic3x3', 'last_move': null,
          'move_count': 0, 'next_turn': 'X'}),
        myUserId: _host,
      );
      expect(asHost.boardType, BoardType.classic3x3);
    });

    test('test_FR_008_AC4_snapshot_chu_phong_ban_dau_cam_X', () {
      final s = RoomSnapshot.fromJson(_room(), myUserId: _host);
      expect(s.roomId, '11111111-1111-4111-8111-111111111111');
      expect(s.code, 'K7M2QX');
      expect(s.status, RoomStatus.playing);
      expect(s.myRole, RoomRole.host);
      expect(s.myMark, Mark.x);
      expect(s.myName, 'Mon');
      expect(s.opponentName, 'Bạn');
      expect(s.opponentInRoom, isTrue);
      expect(s.gameNo, 1);
      expect(s.nextTurn, Mark.o);
      expect(s.moveCount, 1);
      expect(s.lastMove, (cell: (x: 0, y: 0), mark: Mark.x));
      expect(s.winLine, isEmpty);
      expect(s.rematchByMe, isFalse);
      expect(s.rematchByOpponent, isFalse);
    });

    test('test_FR_008_AC4_snapshot_khach_cam_O_khi_chu_phong_cam_X', () {
      final s = RoomSnapshot.fromJson(_room(), myUserId: _guest);
      expect(s.myRole, RoomRole.guest);
      expect(s.myMark, Mark.o);
      expect(s.myName, 'Bạn');
      expect(s.opponentName, 'Mon');
    });

    test('test_FR_011_AC1_snapshot_x_player_la_khach_thi_khach_cam_X', () {
      final s = RoomSnapshot.fromJson(
        _room(patch: {'x_player': _guest, 'game_no': 2}),
        myUserId: _guest,
      );
      expect(s.myMark, Mark.x);
      expect(s.gameNo, 2);
      final h = RoomSnapshot.fromJson(
        _room(patch: {'x_player': _guest, 'game_no': 2}),
        myUserId: _host,
      );
      expect(h.myMark, Mark.o);
    });

    test('test_FR_008_AC1_snapshot_phong_dang_cho_chua_co_doi_thu', () {
      final s = RoomSnapshot.fromJson(
        _room(patch: {'status': 'waiting', 'guest_id': null,
          'guest_name': null, 'move_count': 0, 'last_move': null,
          'next_turn': 'X'}),
        myUserId: _host,
      );
      expect(s.status, RoomStatus.waiting);
      expect(s.opponentInRoom, isFalse);
      expect(s.opponentName, isNull);
      expect(s.lastMove, isNull);
    });

    test('test_FR_011_AC4_snapshot_doi_thu_da_roi_thi_opponentInRoom_false', () {
      final s = RoomSnapshot.fromJson(
        _room(patch: {'status': 'finished', 'guest_id': null,
          'result': 'X', 'end_reason': 'leave'}),
        myUserId: _host,
      );
      expect(s.status, RoomStatus.finished);
      expect(s.opponentInRoom, isFalse);
      expect(s.opponentName, 'Bạn', reason: 'tên giữ lại để hiển thị');
    });

    test('test_FR_004_AC1_snapshot_doc_duong_thang', () {
      final s = RoomSnapshot.fromJson(
        _room(patch: {
          'status': 'finished', 'result': 'X', 'end_reason': 'line',
          'win_line': [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0]],
        }),
        myUserId: _guest,
      );
      expect(s.winLine, [
        (x: 0, y: 0), (x: 1, y: 0), (x: 2, y: 0), (x: 3, y: 0), (x: 4, y: 0),
      ]);
    });

    test('test_FR_011_AC2_snapshot_co_choi_lai_theo_goc_nhin', () {
      final r = _room(patch: {'status': 'finished', 'result': 'draw',
        'end_reason': 'draw', 'rematch_host': true});
      final h = RoomSnapshot.fromJson(r, myUserId: _host);
      expect(h.rematchByMe, isTrue);
      expect(h.rematchByOpponent, isFalse);
      final g = RoomSnapshot.fromJson(r, myUserId: _guest);
      expect(g.rematchByMe, isFalse);
      expect(g.rematchByOpponent, isTrue);
    });
  });

  group('NFR-007 — dữ liệu room_state sai bị từ chối', () {
    final bad = <String, Map<String, Object?>>{
      'thieu_id': {'id': null},
      'board_type_la': {'board_type': 'gomoku'},
      'status_la': {'status': 'paused'},
      'next_turn_la': {'next_turn': 'Z'},
      'ma_phong_sai_dinh_dang': {'code': 'K7M2Q0'},
      'game_no_sai_kieu': {'game_no': '1'},
      'move_count_am': {'move_count': -1},
      'last_move_ngoai_bien': {
        'last_move': {'seq': 1, 'x': 10001, 'y': 0, 'mark': 'X'},
      },
      'last_move_mark_la': {
        'last_move': {'seq': 1, 'x': 0, 'y': 0, 'mark': 'Y'},
      },
      'win_line_sai_kieu': {'win_line': 'abc'},
    };
    bad.forEach((name, patch) {
      test('test_NFR_007_room_state_${name}_nem_FormatException', () {
        expect(
          () => RoomSnapshot.fromJson(_room(patch: patch), myUserId: _host),
          throwsA(isA<FormatException>()),
        );
      });
    });

    test('test_NFR_007_room_state_ban_3x3_toa_do_ngoai_0_2_bi_tu_choi', () {
      expect(
        () => RoomSnapshot.fromJson(
          _room(patch: {'board_type': 'classic3x3',
            'last_move': {'seq': 1, 'x': 3, 'y': 0, 'mark': 'X'}}),
          myUserId: _host,
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('test_NFR_007_room_state_nguoi_ngoai_phong_bi_tu_choi', () {
      expect(
        () => RoomSnapshot.fromJson(_room(), myUserId: _stranger),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('PresenceState.fromJson', () {
    test('test_FR_010_AC1_presence_doc_opponent_online', () {
      final p = PresenceState.fromJson({
        'status': 'playing', 'game_no': 1, 'move_count': 7,
        'opponent_in_room': true, 'opponent_online': false,
      });
      expect(p.status, RoomStatus.playing);
      expect(p.gameNo, 1);
      expect(p.moveCount, 7);
      expect(p.opponentInRoom, isTrue);
      expect(p.opponentOnline, isFalse);
    });

    test('test_NFR_007_presence_sai_kieu_nem_FormatException', () {
      expect(
        () => PresenceState.fromJson({
          'status': 'playing', 'game_no': 1, 'move_count': 7,
          'opponent_in_room': 'yes', 'opponent_online': false,
        }),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PresenceState.fromJson({'status': 'gone'}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('AppError — mã lỗi → chữ (online-rpc.md §3)', () {
    test('test_FR_008_AC3_moi_ma_loi_co_dung_chu_tieng_viet', () {
      expect(
        AppErrorCode.values.map((c) => c.name).toSet(),
        kAppErrorMessages.keys.toSet(),
        reason: 'đủ và không thừa mã lỗi',
      );
      kAppErrorMessages.forEach((name, text) {
        expect(AppError(_code(name)).message, text, reason: name);
      });
    });

    test('test_FR_008_AC3_ma_may_chu_doi_sang_dung_AppError', () {
      kServerErrorCodes.forEach((server, name) {
        expect(AppError.fromServerCode(server).code, _code(name),
            reason: server);
      });
    });

    test('test_FR_008_AC3_ba_loi_vao_phong_dung_chu_spec', () {
      expect(AppError.fromServerCode('ROOM_NOT_FOUND').message,
          'Không tìm thấy phòng');
      expect(AppError.fromServerCode('ROOM_FULL').message, 'Phòng đã đủ người');
      expect(AppError.fromServerCode('ROOM_FINISHED').message,
          'Phòng đã kết thúc');
    });

    test('test_FR_008_AC9_chu_ALREADY_IN_ROOM_dung_spec', () {
      expect(AppError.fromServerCode('ALREADY_IN_ROOM').message,
          'Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút.');
    });

    test('test_FR_010_AC8_chu_leftByTimeout_dung_spec', () {
      expect(const AppError(AppErrorCode.leftByTimeout).message,
          'Bạn đã rời phòng do mất kết nối quá 60 giây');
    });

    test('test_FR_009_AC5_chu_sendFailed_dung_spec', () {
      expect(const AppError(AppErrorCode.sendFailed).message,
          'Gửi thất bại, thử lại');
    });

    test('test_FR_008_AC7_chu_network_dung_spec', () {
      expect(const AppError(AppErrorCode.network).message,
          'Không có kết nối mạng');
    });

    test('test_NFR_007_ma_may_chu_la_thanh_serverUnavailable', () {
      expect(AppError.fromServerCode('SOMETHING_ELSE').code,
          AppErrorCode.serverUnavailable);
      expect(AppError.fromServerCode('').code, AppErrorCode.serverUnavailable);
    });

    test('test_NFR_007_AppError_bang_nhau_theo_ma', () {
      expect(const AppError(AppErrorCode.roomFull),
          AppError.fromServerCode('ROOM_FULL'));
      expect(const AppError(AppErrorCode.roomFull).hashCode,
          AppError.fromServerCode('ROOM_FULL').hashCode);
      expect(const AppError(AppErrorCode.roomFull) ==
          const AppError(AppErrorCode.roomFinished), isFalse);
    });
  });
}
