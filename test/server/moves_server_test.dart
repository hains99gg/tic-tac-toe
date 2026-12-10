// Phase 5 — máy chủ: nước đi và kết quả (RPC thật trên Supabase ttt-test).
// Yêu cầu: FR-009 AC2–AC5 (phía máy chủ), FR-003 + FR-002 (luật thắng/hòa ở
// PL/pgSQL khớp Dart: chạy lại test/fixtures/win_cases.json qua make_move),
// FR-004 AC1 (đường thắng), NFR-007 (toạ độ, lượt, seq).
// Hợp đồng: contracts/online-rpc.md §1 make_move, contracts/test-fixtures.md §1.
@Tags(['server'])
library;

import 'package:flutter_test/flutter_test.dart';

import '../helpers/win_cases.dart';
import 'server_harness.dart';

void main() {
  final fx = ServerFixture('moves', 3)..install();

  /// Chơi lại một ca: chủ phòng (X) và khách (O) luân phiên; nước bị từ chối
  /// không đổi lượt (quy ước win_cases.dart).
  Future<void> replayCase(WinCase c) async {
    final host = fx[0], guest = fx[1];
    final start = await fx.startGame(host, guest, board: c.boardType);
    final id = start['id'] as String;
    var turnIsX = true;
    var seq = 1;
    Map<String, dynamic>? last;
    for (var i = 0; i < c.moves.length; i++) {
      final p = turnIsX ? host : guest;
      final mv = c.moves[i];
      final ended = c.endsAtMove != null && seq > c.endsAtMove!;
      if (c.rejectIndex == i) {
        final err = await rpcError(p.makeMove(id, mv[0], mv[1], seq));
        expect(
          err,
          c.rejectReason == 'occupied' ? 'CELL_OCCUPIED' : 'OUT_OF_BOUNDS',
          reason: '${c.id}: nước $i',
        );
        continue;
      }
      if (ended) {
        expect(
          await rpcError(p.makeMove(id, mv[0], mv[1], seq)),
          'GAME_NOT_PLAYING',
          reason: '${c.id}: nước $i sau khi ván kết thúc',
        );
        continue;
      }
      last = await p.makeMove(id, mv[0], mv[1], seq);
      seq++;
      turnIsX = !turnIsX;
    }
    final room = await fx.service.room(id);
    switch (c.result) {
      case 'ongoing':
        expect(room!['status'], 'playing', reason: c.id);
        expect(room['result'], isNull, reason: c.id);
      case 'draw':
        expect(room!['status'], 'finished', reason: c.id);
        expect(room['result'], 'draw', reason: c.id);
        expect(room['end_reason'], 'draw', reason: c.id);
      default:
        expect(room!['status'], 'finished', reason: c.id);
        expect(room['result'], c.result, reason: c.id);
        expect(room['end_reason'], 'line', reason: c.id);
        expect((room['win_line'] as List).length, c.winLineLen, reason: c.id);
        expect(last!['result'], c.result, reason: 'room_state trả về');
    }
    if (c.endsAtMove != null) {
      expect(room['move_count'], c.endsAtMove, reason: c.id);
    }
  }

  group('FR-002, FR-003, FR-009 AC4 — win_cases.json qua make_move', () {
    for (final board in ['classic3x3', 'infinite']) {
      for (final c in loadWinCases(boardType: board)) {
        final fr = board == 'classic3x3' ? 'FR_002' : 'FR_003';
        test('test_FR_009_AC4_${fr}_may_chu_${c.id}', () => replayCase(c));
      }
    }
  });

  group('FR-009 AC4 — kết quả do máy chủ xác định, 2 bên thấy như nhau', () {
    test('test_FR_009_AC4_hai_ben_doc_cung_ket_qua_va_duong_thang', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      await fx[1].makeMove(id, 0, 1, 2);
      await fx[0].makeMove(id, 1, 1, 3);
      await fx[1].makeMove(id, 0, 2, 4);
      final end = await fx[0].makeMove(id, 2, 2, 5);
      expect(end['status'], 'finished');
      expect(end['result'], 'X');
      expect(end['end_reason'], 'line');
      expect(
        (end['win_line'] as List).map((e) => (e as List).join(',')).toSet(),
        {'0,0', '1,1', '2,2'},
      );
      final a = await fx[0].selectRoom(id);
      final b = await fx[1].selectRoom(id);
      expect(a!['result'], 'X');
      expect(b!['result'], 'X');
      expect(b['win_line'], a['win_line']);
      final ma = await fx[0].selectMoves(id);
      final mb = await fx[1].selectMoves(id);
      expect(ma.map((m) => [m['seq'], m['x'], m['y'], m['mark']]).toList(), [
        [1, 0, 0, 'X'], [2, 0, 1, 'O'], [3, 1, 1, 'X'], [4, 0, 2, 'O'],
        [5, 2, 2, 'X'],
      ]);
      expect(mb.length, 5);
    });

    test('test_FR_009_AC4_room_state_cap_nhat_last_move_va_move_count', () async {
      final r = await fx.startGame(fx[0], fx[1], board: 'infinite');
      final id = r['id'] as String;
      final m1 = await fx[0].makeMove(id, -10000, 10000, 1);
      expect(m1['move_count'], 1);
      expect(m1['last_move'], {'seq': 1, 'x': -10000, 'y': 10000, 'mark': 'X'});
      expect(m1['next_turn'], 'O');
      final m2 = await fx[1].makeMove(id, 10000, -10000, 2);
      expect(m2['move_count'], 2);
      expect(m2['last_move'], {'seq': 2, 'x': 10000, 'y': -10000, 'mark': 'O'});
      expect(m2['next_turn'], 'X');
    });
  });

  group('FR-009 AC2 — sai lượt, không phải người chơi', () {
    test('test_FR_009_AC2_may_chu_tu_choi_sai_luot', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      expect(await rpcError(fx[0].makeMove(id, 1, 1, 2)), 'NOT_YOUR_TURN');
      final room = await fx.service.room(id);
      expect(room!['move_count'], 1);
      expect(await fx.service.moveCount(id), 1);
    });

    test('test_FR_009_AC2_nguoi_ngoai_phong_NOT_A_PLAYER', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      expect(await rpcError(fx[2].makeMove(id, 0, 0, 1)), 'NOT_A_PLAYER');
      expect(await fx.service.moveCount(id), 0);
    });

    test('test_FR_009_AC2_phong_dang_cho_khong_dat_quan', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      expect(
        await rpcError(fx[0].makeMove(c['id'] as String, 0, 0, 1)),
        'GAME_NOT_PLAYING',
      );
    });
  });

  group('FR-009 AC3 — ô đã có quân, ván đã kết thúc, ngoài biên', () {
    test('test_FR_009_AC3_o_da_co_quan_CELL_OCCUPIED', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 1, 1, 1);
      expect(await rpcError(fx[1].makeMove(id, 1, 1, 2)), 'CELL_OCCUPIED');
      final room = await fx.service.room(id);
      expect(room!['next_turn'], 'O', reason: 'không đổi lượt');
      expect(room['move_count'], 1);
    });

    test('test_FR_009_AC3_van_da_ket_thuc_GAME_NOT_PLAYING', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[1].resign(id);
      expect(await rpcError(fx[0].makeMove(id, 0, 0, 1)), 'GAME_NOT_PLAYING');
    });

    test('test_FR_009_AC3_ban_3x3_ngoai_0_2_OUT_OF_BOUNDS', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      for (final c in [[3, 0], [0, 3], [-1, 0], [0, -1], [100, 100]]) {
        expect(await rpcError(fx[0].makeMove(id, c[0], c[1], 1)),
            'OUT_OF_BOUNDS', reason: '$c');
      }
      expect(await fx.service.moveCount(id), 0);
    });

    test('test_FR_003_AC8_ban_vo_han_bien_10000_duoc_10001_khong', () async {
      final r = await fx.startGame(fx[0], fx[1], board: 'infinite');
      final id = r['id'] as String;
      for (final c in [[10001, 0], [0, -10001], [-10001, -10001]]) {
        expect(await rpcError(fx[0].makeMove(id, c[0], c[1], 1)),
            'OUT_OF_BOUNDS', reason: '$c');
      }
      await fx[0].makeMove(id, 10000, 10000, 1);
      await fx[1].makeMove(id, -10000, -10000, 2);
      expect(await fx.service.moveCount(id), 2);
    });
  });

  group('FR-009 AC5 — expected_seq, gọi lại sau khi mất phản hồi', () {
    test('test_FR_009_AC5_seq_lech_STALE_STATE', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      expect(await rpcError(fx[0].makeMove(id, 0, 0, 2)), 'STALE_STATE');
      await fx[0].makeMove(id, 0, 0, 1);
      expect(await rpcError(fx[1].makeMove(id, 1, 1, 1)), 'STALE_STATE');
      expect(await rpcError(fx[1].makeMove(id, 1, 1, 3)), 'STALE_STATE');
    });

    test('test_FR_009_AC5_cham_lai_dung_nuoc_da_ghi_khong_ghi_trung', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 2, 2, 1);
      final again = await fx[0].makeMove(id, 2, 2, 1);
      expect(again['move_count'], 1);
      expect(again['next_turn'], 'O');
      expect(await fx.service.moveCount(id), 1);
    });

    test('test_FR_009_AC5_seq_cu_nhung_o_khac_bi_tu_choi', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 2, 2, 1);
      final err = await rpcError(fx[0].makeMove(id, 1, 1, 1));
      expect(err, anyOf('NOT_YOUR_TURN', 'STALE_STATE'));
      expect(await fx.service.moveCount(id), 1);
    });

    test('test_FR_009_AC5_nuoc_cu_cua_nguoi_kia_khong_duoc_coi_la_cua_minh',
        () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 2, 2, 1);
      expect(await rpcError(fx[1].makeMove(id, 2, 2, 1)), isNot(isEmpty));
      expect(await fx.service.moveCount(id), 1);
      final room = await fx.service.room(id);
      expect(room!['next_turn'], 'O');
    });

    test('test_FR_009_AC2_gui_dong_thoi_2_nuoc_cung_seq_chi_1_duoc_ghi',
        () async {
      final r = await fx.startGame(fx[0], fx[1], board: 'infinite');
      final id = r['id'] as String;
      final results = await Future.wait([
        fx[0].makeMove(id, 0, 0, 1).then<Object>((v) => v).catchError(
          (Object e) => e,
        ),
        fx[0].makeMove(id, 5, 5, 1).then<Object>((v) => v).catchError(
          (Object e) => e,
        ),
      ]);
      expect(results.whereType<Map<String, dynamic>>(), hasLength(1));
      expect(await fx.service.moveCount(id), 1);
    });
  });
}
