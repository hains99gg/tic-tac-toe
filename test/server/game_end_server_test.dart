// Phase 5 — máy chủ: đầu hàng, rời phòng, chơi lại (RPC thật trên Supabase
// ttt-test).
// Yêu cầu: FR-010 AC3–AC4, FR-011 AC1–AC4 (phía máy chủ), FR-001 AC3 (rời khi
// đang chơi là thua).
// Hợp đồng: contracts/online-rpc.md §1 resign, request_rematch, leave_room;
// data-model.md §2.5 (ai cầm X khi chơi lại).
@Tags(['server'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'server_harness.dart';

void main() {
  final fx = ServerFixture('game_end', 3)..install();

  /// Chủ phòng (X) thắng hàng trên 3×3. Trả về id phòng.
  Future<String> xWins() async {
    final r = await fx.startGame(fx[0], fx[1]);
    final id = r['id'] as String;
    await fx[0].makeMove(id, 0, 0, 1);
    await fx[1].makeMove(id, 0, 1, 2);
    await fx[0].makeMove(id, 1, 0, 3);
    await fx[1].makeMove(id, 1, 1, 4);
    final end = await fx[0].makeMove(id, 2, 0, 5);
    expect(end['result'], 'X');
    return id;
  }

  /// Khách (O) thắng cột trái 3×3.
  Future<String> oWins() async {
    final r = await fx.startGame(fx[0], fx[1]);
    final id = r['id'] as String;
    await fx[0].makeMove(id, 1, 1, 1);
    await fx[1].makeMove(id, 0, 0, 2);
    await fx[0].makeMove(id, 2, 2, 3);
    await fx[1].makeMove(id, 0, 1, 4);
    await fx[0].makeMove(id, 2, 0, 5);
    final end = await fx[1].makeMove(id, 0, 2, 6);
    expect(end['result'], 'O');
    return id;
  }

  /// Hòa 3×3: X O X / X O O / O X X.
  Future<String> draw() async {
    final r = await fx.startGame(fx[0], fx[1]);
    final id = r['id'] as String;
    const seq = [
      [0, 0], [1, 0], [2, 0], [1, 1], [0, 1], [2, 1], [1, 2], [0, 2], [2, 2],
    ];
    Map<String, dynamic>? end;
    for (var i = 0; i < seq.length; i++) {
      final p = i.isEven ? fx[0] : fx[1];
      end = await p.makeMove(id, seq[i][0], seq[i][1], i + 1);
    }
    expect(end!['result'], 'draw');
    expect(end['end_reason'], 'draw');
    return id;
  }

  group('FR-010 AC3 — đầu hàng', () {
    test('test_FR_010_AC3_dau_hang_doi_thu_thang', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      final s = await fx[0].resign(id);
      expect(s['status'], 'finished');
      expect(s['result'], 'O');
      expect(s['end_reason'], 'resign');
      expect(s['win_line'], isNull);
      final other = await fx[1].selectRoom(id);
      expect(other!['result'], 'O', reason: 'kết thúc trên cả 2 máy');
    });

    test('test_FR_010_AC3_khach_dau_hang_chu_phong_thang', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final s = await fx[1].resign(r['id'] as String);
      expect(s['result'], 'X');
    });

    test('test_FR_010_AC3_dau_hang_khi_van_da_xong_GAME_NOT_PLAYING', () async {
      final id = await xWins();
      expect(await rpcError(fx[1].resign(id)), 'GAME_NOT_PLAYING');
      final room = await fx.service.room(id);
      expect(room!['end_reason'], 'line', reason: 'kết quả không đổi');
    });

    test('test_FR_010_AC3_dau_hang_khi_dang_cho_GAME_NOT_PLAYING', () async {
      final c = await fx[0].createRoom('classic3x3', 'Mon');
      expect(await rpcError(fx[0].resign(c['id'] as String)), 'GAME_NOT_PLAYING');
    });

    test('test_FR_010_AC3_nguoi_ngoai_khong_dau_hang_thay', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      expect(await rpcError(fx[2].resign(r['id'] as String)), 'NOT_A_PLAYER');
    });
  });

  group('FR-010 AC4, FR-001 AC3 — rời phòng khi đang chơi = thua', () {
    test('test_FR_010_AC4_roi_khi_dang_choi_doi_thu_thang', () async {
      final r = await fx.startGame(fx[0], fx[1], board: 'infinite');
      final id = r['id'] as String;
      await fx[0].makeMove(id, 0, 0, 1);
      await fx[1].leaveRoom(id);
      final room = await fx.service.room(id);
      expect(room!['status'], 'finished');
      expect(room['result'], 'X');
      expect(room['end_reason'], 'leave');
      expect(room['guest_id'], isNull);
      expect(room['host_id'], fx[0].id);
      final p = await fx[0].heartbeat(id);
      expect(p['opponent_in_room'], isFalse);
    });

    test('test_FR_010_AC4_roi_khi_van_da_xong_khong_doi_ket_qua', () async {
      final id = await xWins();
      await fx[0].leaveRoom(id);
      final room = await fx.service.room(id);
      expect(room!['result'], 'X');
      expect(room['end_reason'], 'line');
      expect(room['host_id'], isNull);
    });

    test('test_FR_010_AC4_nguoi_da_roi_khong_con_quyen', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[1].leaveRoom(id);
      expect(await rpcError(fx[1].heartbeat(id)), 'NOT_A_PLAYER');
      expect(await fx[1].selectRoom(id), isNull,
          reason: 'RLS: đã rời thì không đọc được phòng');
    });
  });

  group('FR-011 AC1–AC3 — chơi lại, ai đi trước', () {
    test('test_FR_011_AC1_X_thang_thi_doi_ben_nguoi_thua_cam_X', () async {
      final id = await xWins();
      await fx[0].requestRematch(id);
      final s = await fx[1].requestRematch(id);
      expect(s['status'], 'playing');
      expect(s['game_no'], 2);
      expect(s['x_player'], fx[1].id, reason: 'người thua (khách) cầm X');
      expect(s['next_turn'], 'X');
      expect(s['move_count'], 0);
      expect(s['last_move'], isNull);
      expect(s['result'], isNull);
      expect(s['end_reason'], isNull);
      expect(s['win_line'], isNull);
      expect(s['rematch_host'], isFalse);
      expect(s['rematch_guest'], isFalse);
      expect(await fx.service.moveCount(id), 0, reason: 'xoá nước ván cũ');
      expect(await rpcError(fx[0].makeMove(id, 1, 1, 1)), 'NOT_YOUR_TURN');
      final m = await fx[1].makeMove(id, 1, 1, 1);
      expect(m['last_move'], {'seq': 1, 'x': 1, 'y': 1, 'mark': 'X'});
    });

    test('test_FR_011_AC1_O_thang_thi_nguoi_thua_van_cam_X', () async {
      final id = await oWins();
      await fx[1].requestRematch(id);
      final s = await fx[0].requestRematch(id);
      expect(s['x_player'], fx[0].id);
      expect(s['game_no'], 2);
    });

    test('test_FR_011_AC1_dau_hang_thi_nguoi_dau_hang_di_truoc', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      final id = r['id'] as String;
      await fx[1].resign(id);
      await fx[0].requestRematch(id);
      final s = await fx[1].requestRematch(id);
      expect(s['x_player'], fx[1].id);
    });

    test('test_FR_011_AC3_hoa_thi_nguoi_di_sau_di_truoc', () async {
      final id = await draw();
      await fx[0].requestRematch(id);
      final s = await fx[1].requestRematch(id);
      expect(s['x_player'], fx[1].id, reason: 'khách cầm O ván trước');
    });

    test('test_FR_011_AC3_hoa_2_van_lien_tiep_doi_ben_2_lan', () async {
      final id = await draw();
      await fx[0].requestRematch(id);
      await fx[1].requestRematch(id);
      // Ván 2: khách cầm X.
      const seq = [
        [0, 0], [1, 0], [2, 0], [1, 1], [0, 1], [2, 1], [1, 2], [0, 2], [2, 2],
      ];
      for (var i = 0; i < seq.length; i++) {
        final p = i.isEven ? fx[1] : fx[0];
        await p.makeMove(id, seq[i][0], seq[i][1], i + 1);
      }
      await fx[1].requestRematch(id);
      final s = await fx[0].requestRematch(id);
      expect(s['game_no'], 3);
      expect(s['x_player'], fx[0].id);
    });

    test('test_FR_011_AC1_ca_2_doc_duoc_nuoc_van_moi_theo_game_no', () async {
      final id = await xWins();
      await fx[0].requestRematch(id);
      await fx[1].requestRematch(id);
      await fx[1].makeMove(id, 2, 2, 1);
      final moves = await fx[0].selectMoves(id);
      expect(moves, hasLength(1));
      expect(moves.single['game_no'], 2);
      expect(moves.single['mark'], 'X');
    });
  });

  group('FR-011 AC2 — chỉ 1 người bấm', () {
    test('test_FR_011_AC2_mot_nguoi_bam_chi_bat_co_cua_nguoi_do', () async {
      final id = await xWins();
      final s = await fx[1].requestRematch(id);
      expect(s['status'], 'finished');
      expect(s['rematch_guest'], isTrue);
      expect(s['rematch_host'], isFalse);
      expect(s['result'], 'X', reason: 'ván cũ giữ nguyên khi chờ');
      final again = await fx[1].requestRematch(id);
      expect(again['status'], 'finished', reason: 'bấm lại không sao');
      expect(again['game_no'], 1);
    });

    test('test_FR_011_AC2_chua_ket_thuc_GAME_NOT_FINISHED', () async {
      final r = await fx.startGame(fx[0], fx[1]);
      expect(await rpcError(fx[0].requestRematch(r['id'] as String)),
          'GAME_NOT_FINISHED');
    });
  });

  group('FR-011 AC4 — đối thủ đã rời', () {
    test('test_FR_011_AC4_doi_thu_da_roi_OPPONENT_LEFT', () async {
      final id = await xWins();
      await fx[1].leaveRoom(id);
      expect(await rpcError(fx[0].requestRematch(id)), 'OPPONENT_LEFT');
    });

    test('test_FR_011_AC4_doi_thu_roi_khi_minh_dang_cho_co_ve_false', () async {
      final id = await xWins();
      await fx[0].requestRematch(id);
      await fx[1].leaveRoom(id);
      final room = await fx.service.room(id);
      expect(room!['rematch_host'], isFalse);
      expect(room['guest_id'], isNull);
      expect(room['status'], 'finished');
    });

    test('test_FR_011_AC4_doi_thu_mat_ket_noi_qua_64_giay_OPPONENT_LEFT',
        () async {
      final id = await xWins();
      await fx.service.age(fx[1].id, 65);
      expect(await rpcError(fx[0].requestRematch(id)), 'OPPONENT_LEFT');
    });

    test('test_FR_011_AC4_nguoi_con_lai_roi_thi_phong_xoa', () async {
      final id = await xWins();
      await fx[1].leaveRoom(id);
      await fx[0].leaveRoom(id);
      expect(await fx.service.room(id), isNull);
      expect(await fx.service.moveCount(id), 0);
    });
  });
}
