// Phase 5 — máy chủ: tạo và vào phòng (RPC thật trên Supabase ttt-test).
// Yêu cầu: FR-008 AC1, AC3–AC6, AC8–AC10 (phía máy chủ), FR-009 AC2 + NFR-007
// (client không ghi thẳng vào bảng, RLS), NFR-007 (kiểm tra input ở máy chủ,
// dùng chung test/fixtures/input_cases.json với app).
// Hợp đồng: contracts/online-rpc.md §0–§3, data-model.md §2.
@Tags(['server'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_harness.dart';

final _cases =
    jsonDecode(File('test/fixtures/input_cases.json').readAsStringSync())
        as Map<String, dynamic>;
final _names = (_cases['names'] as List).cast<Map<String, dynamic>>();
final _codes = (_cases['codes'] as List).cast<Map<String, dynamic>>();

void main() {
  final fx = ServerFixture('rooms', 4)..install();

  group('FR-008 AC1 — tạo phòng', () {
    test('test_FR_008_AC1_tao_phong_tra_ma_6_ky_tu_dang_cho', () async {
      final host = fx[0];
      final r = await host.createRoom('classic3x3', '  Mon  ');
      expect(r['code'], isRoomCode);
      expect(r['status'], 'waiting');
      expect(r['board_type'], 'classic3x3');
      expect(r['host_id'], host.id);
      expect(r['host_name'], 'Mon', reason: 'tên được cắt 2 đầu');
      expect(r['guest_id'], isNull);
      expect(r['game_no'], 1);
      expect(r['move_count'], 0);
      expect(r['result'], isNull);
    });

    test('test_FR_008_AC1_tao_phong_ban_vo_han', () async {
      final r = await fx[0].createRoom('infinite', 'Mon');
      expect(r['board_type'], 'infinite');
      expect(r['status'], 'waiting');
    });

    test('test_FR_008_AC1_hai_phong_co_ma_khac_nhau', () async {
      final a = await fx[0].createRoom('classic3x3', 'A');
      final b = await fx[1].createRoom('classic3x3', 'B');
      expect(a['code'], isNot(b['code']));
      expect(a['id'], isNot(b['id']));
    });

    test('test_NFR_007_loai_ban_la_bi_tu_choi', () async {
      expect(
        await rpcError(fx[0].createRoom('gomoku', 'Mon')),
        'INVALID_BOARD_TYPE',
      );
      expect(await rpcError(fx[0].createRoom('', 'Mon')), 'INVALID_BOARD_TYPE');
    });

    test('test_FR_008_AC1_chu_phong_doc_duoc_phong_cua_minh_qua_RLS', () async {
      final r = await fx[0].createRoom('classic3x3', 'Mon');
      final seen = await fx[0].selectRoom(r['id'] as String);
      expect(seen, isNotNull);
      expect(seen!['code'], r['code']);
    });
  });

  group('FR-008 AC2–AC4 — vào phòng, chủ phòng cầm X', () {
    test('test_FR_008_AC2_khach_vao_phong_chuyen_sang_dang_choi', () async {
      final c = await fx[0].createRoom('infinite', 'Mon');
      final j = await fx[1].joinRoom(c['code'] as String, 'Bin');
      expect(j['id'], c['id']);
      expect(j['status'], 'playing');
      expect(j['guest_id'], fx[1].id);
      expect(j['guest_name'], 'Bin');
      expect(j['board_type'], 'infinite',
          reason: 'khách dùng loại bàn của chủ phòng (FR-001 AC2)');
      final hostView = await fx[0].selectRoom(c['id'] as String);
      expect(hostView!['status'], 'playing');
      expect(hostView['guest_id'], fx[1].id);
    });

    test('test_FR_008_AC4_van_dau_chu_phong_cam_X_di_truoc', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      expect(r['x_player'], fx[0].id);
      expect(r['next_turn'], 'X');
      final id = r['id'] as String;
      expect(await rpcError(fx[1].makeMove(id, 1, 1, 1)), 'NOT_YOUR_TURN');
      final m = await fx[0].makeMove(id, 1, 1, 1);
      expect(m['last_move'], {'seq': 1, 'x': 1, 'y': 1, 'mark': 'X'});
      expect(m['next_turn'], 'O');
    });

    test('test_FR_008_AC3_ma_khong_ton_tai_ROOM_NOT_FOUND', () async {
      final code = await unusedCode(fx.service);
      expect(await rpcError(fx[1].joinRoom(code, 'Bin')), 'ROOM_NOT_FOUND');
    });

    test('test_FR_008_AC3_phong_du_2_nguoi_ROOM_FULL', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      await fx[1].joinRoom(c['code'] as String, 'Bin');
      expect(await rpcError(fx[2].joinRoom(c['code'] as String, 'Tèo')),
          'ROOM_FULL');
      final room = await fx.service.room(c['id'] as String);
      expect(room!['guest_id'], fx[1].id, reason: 'khách cũ giữ nguyên');
    });

    test('test_FR_008_AC3_phong_da_ket_thuc_ROOM_FINISHED', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      await fx[0].resign(r['id'] as String);
      expect(await rpcError(fx[2].joinRoom(r['code'] as String, 'Tèo')),
          'ROOM_FINISHED');
    });

    test('test_FR_008_AC3_phong_da_ket_thuc_va_mot_nguoi_roi_van_ROOM_FINISHED',
        () async {
      final r = await fx.startGame(fx[0], fx[1]);
      await fx[1].leaveRoom(r['id'] as String);
      expect(await rpcError(fx[2].joinRoom(r['code'] as String, 'Tèo')),
          'ROOM_FINISHED');
    });
  });

  group('FR-008 AC5 — ẩn danh, trùng tên được', () {
    test('test_FR_008_AC5_nguoi_choi_la_tai_khoan_an_danh', () async {
      final u = fx[0].client.auth.currentUser!;
      expect(u.isAnonymous, isTrue);
      expect(u.email, anyOf(isNull, isEmpty));
    });

    test('test_FR_008_AC5_hai_nguoi_trung_ten_van_vao_duoc', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      final j = await fx[1].joinRoom(c['code'] as String, 'Mon');
      expect(j['host_name'], 'Mon');
      expect(j['guest_name'], 'Mon');
      expect(j['status'], 'playing');
    });
  });

  group('FR-008 AC6 — mã phòng (input_cases.json)', () {
    for (final c in _codes) {
      final id = c['id'] as String;
      final ok = c['expect'] == 'ok';
      test('test_FR_008_AC6_may_chu_ma_${id}_${ok ? 'qua_kiem_tra' : 'INVALID_CODE'}',
          () async {
        final err = await rpcError(fx[1].joinRoom(c['raw'] as String, 'Bin'));
        if (ok) {
          expect(err, isNot('INVALID_CODE'));
          expect(err, 'ROOM_NOT_FOUND');
        } else {
          expect(err, 'INVALID_CODE');
        }
      });
    }

    test('test_FR_008_AC6_vao_bang_ma_chu_thuong_co_gach_noi_va_dau_cach',
        () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      final code = c['code'] as String;
      final messy =
          ' ${code.substring(0, 3).toLowerCase()}-${code.substring(3)} ';
      final j = await fx[1].joinRoom(messy, 'Bin');
      expect(j['id'], c['id']);
    });
  });

  group('FR-008 AC8 — tên hiển thị (input_cases.json, khớp app)', () {
    for (final n in _names) {
      final id = n['id'] as String;
      final ok = n['expect'] == 'ok';
      test('test_FR_008_AC8_may_chu_tao_phong_ten_${id}_${ok ? 'ok' : 'INVALID_NAME'}',
          () async {
        final f = fx[0].createRoom('classic3x3', n['raw'] as String);
        if (ok) {
          final r = await f;
          expect(r['host_name'], n['trimmed']);
          await fx[0].leaveRoom(r['id'] as String);
        } else {
          expect(await rpcError(f), 'INVALID_NAME');
        }
      });
    }

    test('test_FR_008_AC8_may_chu_vao_phong_ten_sai_INVALID_NAME', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      for (final n in _names.where((n) => n['expect'] != 'ok')) {
        expect(
          await rpcError(fx[1].joinRoom(c['code'] as String, n['raw'] as String)),
          'INVALID_NAME',
          reason: n['id'] as String,
        );
      }
      final room = await fx.service.room(c['id'] as String);
      expect(room!['guest_id'], isNull);
    });

    test('test_FR_008_AC8_may_chu_vao_phong_ten_20_emoji_ghep_ok', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      final name = '👨‍👩‍👧' * 20;
      final j = await fx[1].joinRoom(c['code'] as String, name);
      expect(j['guest_name'], name);
    });
  });

  group('FR-008 AC9 — mỗi người 1 phòng', () {
    test('test_FR_008_AC9_dang_o_phong_tao_phong_moi_ALREADY_IN_ROOM', () async {
      await fx[0].createRoom('classic3x3', 'Mon');
      expect(await rpcError(fx[0].createRoom('classic3x3', 'Mon')),
          'ALREADY_IN_ROOM');
    });

    test('test_FR_008_AC9_dang_o_phong_vao_phong_khac_ALREADY_IN_ROOM',
        () async {
      await fx[0].createRoom('classic3x3', 'Mon');
      final other = await fx[1].createRoom('classic3x3', 'Bin');
      expect(await rpcError(fx[0].joinRoom(other['code'] as String, 'Mon')),
          'ALREADY_IN_ROOM');
      final room = await fx.service.room(other['id'] as String);
      expect(room!['guest_id'], isNull);
    });

    test('test_FR_008_AC9_vao_lai_chinh_phong_minh_ALREADY_IN_ROOM', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      expect(await rpcError(fx[0].joinRoom(c['code'] as String, 'Mon')),
          'ALREADY_IN_ROOM');
    });

    test('test_FR_008_AC9_roi_phong_roi_thi_tao_duoc', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      await fx[0].leaveRoom(c['id'] as String);
      final d = await fx[0].createRoom('classic3x3', 'Mon');
      expect(d['status'], 'waiting');
    });

    test('test_FR_008_AC9_tao_phong_dong_thoi_chi_1_phong', () async {
      final results = await Future.wait([
        for (var i = 0; i < 3; i++)
          fx[0]
              .createRoom('classic3x3', 'Mon')
              .then<Object>((r) => r)
              .catchError((Object e) => e),
      ]);
      final ok = results.whereType<Map<String, dynamic>>().toList();
      final errs = results.whereType<PostgrestException>().toList();
      expect(ok, hasLength(1));
      expect(errs.map((e) => e.message), everyElement('ALREADY_IN_ROOM'));
    });
  });

  group('FR-008 AC10 — 2 người cùng lúc vào phòng đang chờ', () {
    for (var round = 1; round <= 5; round++) {
      test('test_FR_008_AC10_vao_dong_thoi_dung_1_nguoi_lan_$round', () async {
        final c = await fx[0].createRoom('classic3x3', 'Mon');
        final code = c['code'] as String;
        final results = await Future.wait([
          fx[1].joinRoom(code, 'B').then<Object>((r) => r).catchError(
            (Object e) => e,
          ),
          fx[2].joinRoom(code, 'C').then<Object>((r) => r).catchError(
            (Object e) => e,
          ),
        ]);
        final ok = results.whereType<Map<String, dynamic>>().toList();
        final errs = results.whereType<PostgrestException>().toList();
        expect(ok, hasLength(1));
        expect(errs, hasLength(1));
        expect(errs.single.message, 'ROOM_FULL');
        final room = await fx.service.room(c['id'] as String);
        expect(room!['guest_id'], ok.single['guest_id']);
        final loser = room['guest_id'] == fx[1].id ? fx[2] : fx[1];
        expect(await fx.service.lastSeen(loser.id), isNull,
            reason: 'người không vào được không bị ghi vào phòng');
      });
    }
  });

  group('FR-009 AC2, NFR-007 — client không ghi thẳng vào bảng (RLS)', () {
    test('test_FR_009_AC2_client_khong_insert_rooms', () async {
      await expectLater(
        fx[0].client.from('rooms').insert({
          'code': 'ABCDEF',
          'board_type': 'classic3x3',
          'host_id': fx[0].id,
          'host_name': 'Mon',
          'x_player': fx[0].id,
        }),
        throwsA(isA<PostgrestException>()),
      );
      expect(await fx.service.roomByCode('ABCDEF'), isNull);
    });

    test('test_FR_009_AC2_client_khong_update_rooms', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      try {
        await fx[1].client
            .from('rooms')
            .update({'result': 'O', 'status': 'finished'}).eq('id', id);
      } on PostgrestException {
        // bị chặn bằng lỗi cũng được
      }
      final room = await fx.service.room(id);
      expect(room!['status'], 'playing');
      expect(room['result'], isNull);
    });

    test('test_FR_009_AC2_client_khong_insert_moves', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await expectLater(
        fx[1].client.from('moves').insert({
          'room_id': id, 'game_no': 1, 'seq': 1, 'x': 0, 'y': 0, 'mark': 'O',
        }),
        throwsA(isA<PostgrestException>()),
      );
      expect(await fx.service.moveCount(id), 0);
    });

    test('test_FR_009_AC2_client_khong_xoa_phong', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      try {
        await fx[1].client.from('rooms').delete().eq('id', id);
      } on PostgrestException {
        // bị chặn bằng lỗi cũng được
      }
      expect(await fx.service.room(id), isNotNull);
    });

    test('test_NFR_007_nguoi_ngoai_khong_doc_duoc_phong', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      expect(await fx[2].selectRoom(r['id'] as String), isNull);
      expect(await fx[2].selectMoves(r['id'] as String), isEmpty);
    });

    test('test_NFR_007_client_khong_doc_player_presence', () async {
      await fx[0].createRoom('classic3x3', 'Mon');
      final rows = await fx[0].client.from('player_presence').select();
      expect(rows, isEmpty);
    });

    test('test_NFR_007_chua_dang_nhap_khong_goi_duoc_RPC', () async {
      final anon = SupabaseClient(
        ServerEnv.load().url,
        ServerEnv.load().anonKey,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(anon.dispose);
      await expectLater(
        anon.rpc<dynamic>('create_room', params: {
          'p_board_type': 'classic3x3', 'p_name': 'Mon',
        }),
        throwsA(isA<PostgrestException>()),
      );
    });
  });
}
