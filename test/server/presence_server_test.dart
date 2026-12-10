// Phase 5 — máy chủ: heartbeat, đối thủ offline, rời phòng do mất kết nối,
// dọn phòng (RPC thật trên Supabase ttt-test).
// Yêu cầu: FR-010 AC1, AC5–AC8 (phía máy chủ), FR-008 AC9 (hết hạn lười),
// FR-012 AC3 (thắng vì đối thủ mất kết nối: result = quân của mình).
// Mất kết nối mô phỏng bằng `service_role` lùi `player_presence.last_seen_at`
// (realtime.md §3.5). Biên an toàn theo plan §5: 5 s / 10 s quanh T_off = 9 s;
// 50 s (< 60 s, không bao giờ bị tính rời) và 65 s (> 64 s, chắc chắn bị tính
// rời) quanh T_leave = 64 s.
@Tags(['server'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'server_harness.dart';

void main() {
  final fx = ServerFixture('presence', 3)..install();

  group('FR-010 AC1 — heartbeat trả presence_state, T_off = 9 s', () {
    test('test_FR_010_AC1_heartbeat_tra_presence_state', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      final p = await fx[1].heartbeat(id);
      expect(p, {
        'status': 'playing',
        'game_no': 1,
        'move_count': 1,
        'opponent_in_room': true,
        'opponent_online': true,
      });
    });

    test('test_FR_010_AC1_phong_dang_cho_khong_co_doi_thu', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      final p = await fx[0].heartbeat(c['id'] as String);
      expect(p['status'], 'waiting');
      expect(p['opponent_in_room'], isFalse);
      expect(p['opponent_online'], isFalse);
    });

    test('test_FR_010_AC1_im_10_giay_thi_doi_thu_thay_offline', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 10);
      final p = await fx[0].heartbeat(id);
      expect(p['opponent_in_room'], isTrue);
      expect(p['opponent_online'], isFalse);
    });

    test('test_FR_010_AC1_im_5_giay_van_online_khong_bao_nham', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 5);
      final p = await fx[0].heartbeat(id);
      expect(p['opponent_online'], isTrue);
    });

    test('test_FR_010_AC1_ket_noi_lai_thi_het_offline', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 30);
      expect((await fx[0].heartbeat(id))['opponent_online'], isFalse);
      await fx[1].heartbeat(id);
      expect((await fx[0].heartbeat(id))['opponent_online'], isTrue);
    });

    test('test_FR_010_AC1_doi_thu_offline_minh_van_di_duoc', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 30);
      final m = await fx[0].makeMove(id, 1, 1, 1);
      expect(m['move_count'], 1);
      final moves = await fx[1].selectMoves(id);
      expect(moves.single['x'], 1, reason: 'đối thủ thấy khi kết nối lại');
    });

    test('test_FR_010_AC1_moi_RPC_deu_tinh_la_lien_lac', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[0].id, 30);
      await fx[0].makeMove(id, 0, 0, 1);
      expect((await fx[1].heartbeat(id))['opponent_online'], isTrue,
          reason: 'make_move cập nhật last_seen_at');
      await fx.service.age(fx[1].id, 30);
      await fx[1].resign(id);
      expect((await fx[0].heartbeat(id))['opponent_online'], isTrue,
          reason: 'resign cũng cập nhật last_seen_at');
    });

    test('test_FR_010_AC1_nguoi_ngoai_phong_heartbeat_NOT_A_PLAYER', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      expect(await rpcError(fx[2].heartbeat(r['id'] as String)), 'NOT_A_PLAYER');
    });
  });

  group('FR-010 AC7 — mất kết nối dưới 60 s vẫn ở trong ván', () {
    test('test_FR_010_AC7_im_50_giay_van_trong_phong', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      await fx.service.age(fx[1].id, 50);
      final hp = await fx[0].heartbeat(id);
      expect(hp['opponent_in_room'], isTrue);
      final gp = await fx[1].heartbeat(id);
      expect(gp['status'], 'playing');
      expect(gp['move_count'], 1);
      final m = await fx[1].makeMove(id, 1, 1, 2);
      expect(m['move_count'], 2, reason: 'chơi tiếp được');
    });

    test('test_FR_010_AC7_chinh_minh_quay_lai_sau_50_giay', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[0].id, 50);
      final p = await fx[0].heartbeat(id);
      expect(p['status'], 'playing');
      expect(p['opponent_in_room'], isTrue);
    });

    test('test_FR_010_AC7_hai_lan_50_giay_xen_lien_lac_van_an_toan', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 50);
      await fx[1].heartbeat(id);
      await fx.service.age(fx[1].id, 50);
      final p = await fx[0].heartbeat(id);
      expect(p['opponent_in_room'], isTrue);
    });
  });

  group('FR-010 AC6 — mất kết nối quá 64 s thì bị tính rời', () {
    test('test_FR_010_AC6_dang_choi_im_65_giay_doi_thu_thang', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      await fx.service.age(fx[1].id, 65);
      final p = await fx[0].heartbeat(id);
      expect(p['opponent_in_room'], isFalse);
      expect(p['opponent_online'], isFalse);
      expect(p['status'], 'finished');
      final room = await fx.service.room(id);
      expect(room!['status'], 'finished');
      expect(room['result'], 'X', reason: 'chủ phòng (X) thắng');
      expect(room['end_reason'], 'leave');
      expect(room['guest_id'], isNull);
      expect(room['guest_name'], 'Khách', reason: 'tên giữ lại để hiển thị');
      expect(await fx.service.lastSeen(fx[1].id), isNull);
    });

    test('test_FR_010_AC6_doi_thu_doc_phong_thay_ket_qua', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[0].id, 65);
      await fx[1].heartbeat(id);
      final view = await fx[1].selectRoom(id);
      expect(view!['result'], 'O', reason: 'khách (O) thắng');
      expect(view['host_id'], isNull);
    });

    test('test_FR_010_AC6_RPC_khac_cung_go_nguoi_het_han', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 65);
      expect(await rpcError(fx[0].makeMove(id, 0, 0, 1)), 'GAME_NOT_PLAYING',
          reason: 'make_move chạy expire_stale_players trước');
      final room = await fx.service.room(id);
      expect(room!['result'], 'X');
    });

    test('test_FR_010_AC6_chu_phong_dang_cho_im_65_giay_phong_bi_xoa', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      await fx.service.age(fx[0].id, 65);
      expect(await rpcError(fx[1].joinRoom(c['code'] as String, 'Bin')),
          'ROOM_NOT_FOUND');
      expect(await fx.service.room(c['id'] as String), isNull);
    });

    test('test_FR_010_AC6_ca_2_im_65_giay_cron_xoa_phong_khong_ket_qua',
        () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      await fx.service.age(fx[0].id, 65);
      await fx.service.age(fx[1].id, 65);
      final n = await fx.service.cleanupStaleRooms();
      expect(n, greaterThanOrEqualTo(2));
      expect(await fx.service.room(id), isNull);
      expect(await fx.service.moveCount(id), 0);
      expect(await fx.service.lastSeen(fx[0].id), isNull);
      expect(await fx.service.lastSeen(fx[1].id), isNull);
    });

    test('test_FR_010_AC6_cron_go_chu_phong_dang_cho', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      await fx.service.age(fx[0].id, 65);
      await fx.service.cleanupStaleRooms();
      expect(await fx.service.room(c['id'] as String), isNull);
    });

    test('test_FR_010_AC6_cron_go_mot_nguoi_doi_thu_thang', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[0].id, 65);
      await fx.service.cleanupStaleRooms();
      final room = await fx.service.room(id);
      expect(room!['result'], 'O');
      expect(room['end_reason'], 'leave');
      expect(room['host_id'], isNull);
      expect(room['guest_id'], fx[1].id);
    });

    test('test_FR_010_AC6_cron_khong_dong_toi_nguoi_con_lien_lac', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[0].id, 50);
      await fx.service.cleanupStaleRooms();
      final room = await fx.service.room(id);
      expect(room!['status'], 'playing');
      expect(room['host_id'], fx[0].id);
    });

    test('test_FR_010_AC6_client_khong_goi_duoc_cleanup_stale_rooms', () async {
      await expectLater(
        fx[0].client.rpc<dynamic>('cleanup_stale_rooms'),
        throwsA(anything),
      );
    });

    test('test_FR_010_AC6_ham_noi_bo_khong_goi_duoc_tu_client', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      final id = c['id'] as String;
      for (final call in [
        () => fx[0].client.rpc<dynamic>('expire_stale_players',
            params: {'p_room_id': id}),
        () => fx[0].client.rpc<dynamic>('remove_player',
            params: {'p_room_id': id, 'p_user': fx[0].id}),
      ]) {
        await expectLater(call(), throwsA(anything));
      }
      expect(await fx.service.room(id), isNotNull);
    });
  });

  group('FR-010 AC8 — người bị tính rời gọi lại thì biết mình đã rời', () {
    test('test_FR_010_AC8_bi_go_heartbeat_tra_NOT_A_PLAYER', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 65);
      await fx[0].heartbeat(id);
      expect(await rpcError(fx[1].heartbeat(id)), 'NOT_A_PLAYER');
    });

    test('test_FR_010_AC8_tu_het_han_khi_chinh_minh_goi_heartbeat', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 70);
      final err = await rpcError(fx[1].heartbeat(id));
      expect(err, anyOf('NOT_A_PLAYER', 'ROOM_NOT_FOUND'));
      final room = await fx.service.room(id);
      expect(room!['guest_id'], isNull);
      expect(room['result'], 'X');
    });

    test('test_FR_010_AC8_phong_da_xoa_heartbeat_tra_ROOM_NOT_FOUND', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      final id = c['id'] as String;
      await fx.service.age(fx[0].id, 70);
      expect(await rpcError(fx[0].heartbeat(id)),
          anyOf('ROOM_NOT_FOUND', 'NOT_A_PLAYER'));
      expect(await fx.service.room(id), isNull);
    });

    test('test_FR_010_AC8_bi_go_khong_vao_lai_duoc_phong_cu', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx.service.age(fx[1].id, 65);
      await fx[0].heartbeat(id);
      expect(await rpcError(fx[1].joinRoom(r['code'] as String, 'Khách')),
          'ROOM_FINISHED');
    });
  });

  group('FR-008 AC9 — còn ở phòng cũ khi mở lại app', () {
    test('test_FR_008_AC9_chua_qua_60_giay_tao_phong_moi_bi_tu_choi', () async {
      await fx.startGame(fx[0], fx[1]);
      await fx.service.age(fx[1].id, 50);
      expect(await rpcError(fx[1].createRoom('classic3x3', 'Bin')),
          'ALREADY_IN_ROOM');
    });

    test('test_FR_008_AC9_qua_64_giay_tao_phong_moi_duoc_phong_cu_xu_thua',
        () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final oldId = r['id'] as String;
      await fx.service.age(fx[1].id, 65);
      final c = await fx[1].createRoom('classic3x3', 'Bin');
      expect(c['status'], 'waiting');
      expect(c['id'], isNot(oldId));
      final old = await fx.service.room(oldId);
      expect(old!['result'], 'X');
      expect(old['end_reason'], 'leave');
    });

    test('test_FR_008_AC9_qua_64_giay_vao_phong_khac_duoc', () async {
      await fx.startGame(fx[0], fx[1]);
      await fx.service.age(fx[1].id, 65);
      final other = await fx[2].createRoom('infinite', 'Tèo');
      final j = await fx[1].joinRoom(other['code'] as String, 'Bin');
      expect(j['status'], 'playing');
    });
  });

  group('FR-010 AC5 — phòng không còn ai bị xoá ngay', () {
    test('test_FR_010_AC5_chu_phong_roi_khi_cho_phong_xoa_ngay', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      await fx[0].leaveRoom(c['id'] as String);
      expect(await fx.service.room(c['id'] as String), isNull);
      expect(await rpcError(fx[1].joinRoom(c['code'] as String, 'Bin')),
          'ROOM_NOT_FOUND');
    });

    test('test_FR_010_AC5_ca_2_roi_phong_va_nuoc_di_bi_xoa', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      await fx[1].makeMove(id, 1, 1, 2);
      await fx[0].leaveRoom(id);
      expect(await fx.service.room(id), isNotNull);
      await fx[1].leaveRoom(id);
      expect(await fx.service.room(id), isNull);
      expect(await fx.service.moveCount(id), 0);
      expect(await rpcError(fx[2].joinRoom(r['code'] as String, 'Tèo')),
          'ROOM_NOT_FOUND');
    });

    test('test_FR_010_AC5_roi_phong_2_lan_khong_loi', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].leaveRoom(id);
      await fx[0].leaveRoom(id);
      await fx[2].leaveRoom(id);
      final room = await fx.service.room(id);
      expect(room!['guest_id'], fx[1].id);
    });
  });
}
