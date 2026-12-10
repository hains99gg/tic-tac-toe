// Phase 5 — máy chủ: thời gian vào phòng và đồng bộ nước đi qua Realtime
// (2 client thật trên Supabase ttt-test, đo trong "mạng chuẩn").
// Yêu cầu: FR-008 AC2 (≤ 2 s), FR-009 AC1 (≤ 1 s); mỗi mốc đo 20 lần, đạt nếu
// ít nhất 19/20 lần trong ngưỡng (spec §1.1 "Mạng chuẩn", realtime.md §4).
// Kênh: Postgres Changes UPDATE trên `rooms` lọc theo id (realtime.md §1).
@Tags(['server'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_harness.dart';

const _runs = 20;
const _mustPass = 19;

/// Mở kênh `room:<id>` của [p], gọi [onRow] với mỗi dòng `rooms` mới.
Future<RealtimeChannel> _watch(
  Player p,
  String roomId,
  void Function(Map<String, dynamic> row) onRow,
) async {
  final ready = Completer<void>();
  final ch = p.client
      .channel('room:$roomId')
      .onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'rooms',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'id',
          value: roomId,
        ),
        callback: (payload) => onRow(payload.newRecord),
      )
      .subscribe((status, err) {
        if (status == RealtimeSubscribeStatus.subscribed && !ready.isCompleted) {
          ready.complete();
        }
        if (err != null && !ready.isCompleted) ready.completeError(err);
      });
  await ready.future.timeout(const Duration(seconds: 10));
  return ch;
}

void main() {
  final fx = ServerFixture('timing', 2)..install();

  test(
    'test_FR_008_AC2_vao_phong_ca_2_may_vao_van_trong_2_giay_19_tren_20',
    () async {
      final host = fx[0], guest = fx[1];
      final times = <Duration>[];
      for (var i = 0; i < _runs; i++) {
        final c = await host.createRoom('classic3x3', 'Chủ');
        final id = c['id'] as String;
        final hostSaw = Completer<void>();
        final ch = await _watch(host, id, (row) {
          if (row['status'] == 'playing' && !hostSaw.isCompleted) {
            hostSaw.complete();
          }
        });
        final sw = Stopwatch()..start();
        final joined = await guest.joinRoom(c['code'] as String, 'Khách');
        final guestReady = sw.elapsed;
        expect(joined['status'], 'playing');
        await hostSaw.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () {},
        );
        final hostReady = hostSaw.isCompleted
            ? sw.elapsed
            : const Duration(seconds: 99);
        times.add(guestReady > hostReady ? guestReady : hostReady);
        await host.client.removeChannel(ch);
        await guest.leaveRoom(id);
        await host.leaveRoom(id);
      }
      final ok = times.where((t) => t <= const Duration(seconds: 2)).length;
      expect(ok, greaterThanOrEqualTo(_mustPass),
          reason: 'thời gian (ms): ${times.map((t) => t.inMilliseconds)}');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'test_FR_009_AC1_doi_thu_thay_nuoc_di_trong_1_giay_19_tren_20',
    () async {
      final host = fx[0], guest = fx[1];
      final r = await fx.startGame(host, guest, board: 'infinite');
      final id = r['id'] as String;
      final seen = <Player, Map<int, Completer<void>>>{host: {}, guest: {}};
      Completer<void> waiter(Player p, int seq) =>
          seen[p]!.putIfAbsent(seq, Completer<void>.new);
      final chs = [
        for (final p in [host, guest])
          await _watch(p, id, (row) {
            final n = row['move_count'] as int;
            final w = waiter(p, n);
            if (!w.isCompleted) w.complete();
          }),
      ];
      final times = <Duration>[];
      for (var seq = 1; seq <= _runs; seq++) {
        final mover = seq.isOdd ? host : guest;
        final other = seq.isOdd ? guest : host;
        // Nước rải rác để không ai thắng trong 20 nước.
        final x = (seq * 7) % 41 - 20;
        final y = (seq * 13) % 37 - 18;
        final arrived = waiter(other, seq);
        final sw = Stopwatch()..start();
        await mover.makeMove(id, x, y, seq);
        await arrived.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () {},
        );
        times.add(arrived.isCompleted ? sw.elapsed : const Duration(seconds: 99));
      }
      for (var i = 0; i < chs.length; i++) {
        await [host, guest][i].client.removeChannel(chs[i]);
      }
      final ok = times.where((t) => t <= const Duration(seconds: 1)).length;
      expect(ok, greaterThanOrEqualTo(_mustPass),
          reason: 'thời gian (ms): ${times.map((t) => t.inMilliseconds)}');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
