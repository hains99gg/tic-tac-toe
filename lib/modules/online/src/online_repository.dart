// Cổng ra mạng của chế độ online (contracts/game-core-api.md §6).

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'errors.dart';
import 'models.dart';

abstract interface class OnlineRepository {
  Future<void> ensureSignedIn();
  Future<RoomSnapshot> createRoom(BoardType type, String name);
  Future<RoomSnapshot> joinRoom(String code, String name);
  Future<RoomSnapshot> makeMove(String roomId, Cell cell, int expectedSeq);
  Future<RoomSnapshot> resign(String roomId);
  Future<RoomSnapshot> requestRematch(String roomId);
  Future<void> leaveRoom(String roomId);
  Future<PresenceState> heartbeat(String roomId);
  Future<RoomSnapshot> fetchRoom(String roomId);
  Future<List<Move>> fetchMoves(String roomId, int gameNo);
  Stream<RoomSnapshot> watchRoom(String roomId);
  Future<void> closeRoomChannel(String roomId);
  Future<bool> hasNetwork();
}

final onlineRepositoryProvider = Provider<OnlineRepository>(
  (ref) => SupabaseOnlineRepository(),
);

const _url = String.fromEnvironment('SUPABASE_URL');
const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const _timeout = Duration(seconds: 8);

/// Bản thật. Supabase chỉ khởi tạo khi dùng lần đầu (NFR-002).
class SupabaseOnlineRepository implements OnlineRepository {
  static Future<SupabaseClient>? _init;
  final Map<String, (RealtimeChannel, StreamController<RoomSnapshot>)>
  _channels = {};

  Future<SupabaseClient> _client() {
    return _init ??= () async {
      if (_url.isEmpty || _anonKey.isEmpty) {
        throw const AppError(AppErrorCode.serverUnavailable);
      }
      await Supabase.initialize(url: _url, publishableKey: _anonKey);
      return Supabase.instance.client;
    }();
  }

  String get _me => Supabase.instance.client.auth.currentUser?.id ?? '';

  Future<T> _guard<T>(Future<T> Function(SupabaseClient c) f) async {
    try {
      return await f(await _client()).timeout(_timeout);
    } on AppError {
      rethrow;
    } on PostgrestException catch (e) {
      throw AppError.fromServerCode(e.message);
    } on AuthException {
      throw const AppError(AppErrorCode.notAuthenticated);
    } on TimeoutException {
      throw const AppError(AppErrorCode.serverUnavailable);
    } on SocketException {
      throw const AppError(AppErrorCode.network);
    } on FormatException {
      throw const AppError(AppErrorCode.serverUnavailable);
    } catch (_) {
      throw const AppError(AppErrorCode.network);
    }
  }

  Future<RoomSnapshot> _rpcRoom(String fn, Map<String, dynamic> params) =>
      _guard((c) async {
        final r = await c.rpc<dynamic>(fn, params: params);
        return RoomSnapshot.fromJson(
          Map<String, Object?>.from(r as Map),
          myUserId: _me,
        );
      });

  @override
  Future<void> ensureSignedIn() => _guard((c) async {
    if (c.auth.currentSession == null) await c.auth.signInAnonymously();
  });

  @override
  Future<RoomSnapshot> createRoom(BoardType type, String name) =>
      _rpcRoom('create_room', {'p_board_type': type.name, 'p_name': name});

  @override
  Future<RoomSnapshot> joinRoom(String code, String name) =>
      _rpcRoom('join_room', {'p_code': code, 'p_name': name});

  @override
  Future<RoomSnapshot> makeMove(String roomId, Cell cell, int expectedSeq) =>
      _rpcRoom('make_move', {
        'p_room_id': roomId,
        'p_x': cell.x,
        'p_y': cell.y,
        'p_expected_seq': expectedSeq,
      });

  @override
  Future<RoomSnapshot> resign(String roomId) =>
      _rpcRoom('resign', {'p_room_id': roomId});

  @override
  Future<RoomSnapshot> requestRematch(String roomId) =>
      _rpcRoom('request_rematch', {'p_room_id': roomId});

  @override
  Future<void> leaveRoom(String roomId) => _guard(
    (c) => c.rpc<dynamic>('leave_room', params: {'p_room_id': roomId}),
  );

  @override
  Future<PresenceState> heartbeat(String roomId) => _guard((c) async {
    final r = await c.rpc<dynamic>('heartbeat', params: {'p_room_id': roomId});
    return PresenceState.fromJson(Map<String, Object?>.from(r as Map));
  });

  @override
  Future<RoomSnapshot> fetchRoom(String roomId) => _guard((c) async {
    final r = await c.from('rooms').select().eq('id', roomId).maybeSingle();
    if (r == null) throw const AppError(AppErrorCode.roomNotFound);
    return RoomSnapshot.fromJson(r, myUserId: _me);
  });

  @override
  Future<List<Move>> fetchMoves(String roomId, int gameNo) =>
      _guard((c) async {
        final rows = await c
            .from('moves')
            .select('seq, x, y, mark')
            .eq('room_id', roomId)
            .eq('game_no', gameNo)
            .order('seq', ascending: true);
        return [
          for (final r in rows)
            (
              cell: (x: r['x'] as int, y: r['y'] as int),
              mark: r['mark'] == 'X' ? Mark.x : Mark.o,
            ),
        ];
      });

  @override
  Stream<RoomSnapshot> watchRoom(String roomId) {
    final ctrl = StreamController<RoomSnapshot>.broadcast();
    _client().then((c) {
      final ch = c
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
            callback: (p) {
              try {
                ctrl.add(RoomSnapshot.fromJson(p.newRecord, myUserId: _me));
              } on FormatException {
                // Dữ liệu lạ từ mạng: bỏ qua (NFR-007).
              }
            },
          )
          .subscribe();
      _channels[roomId] = (ch, ctrl);
    }, onError: (Object _) {});
    return ctrl.stream;
  }

  @override
  Future<void> closeRoomChannel(String roomId) async {
    final e = _channels.remove(roomId);
    if (e == null) return;
    await Supabase.instance.client.removeChannel(e.$1);
    await e.$2.close();
  }

  @override
  Future<bool> hasNetwork() async {
    final host = Uri.tryParse(_url)?.host ?? '';
    if (host.isEmpty) return false;
    try {
      final r = await InternetAddress.lookup(
        host,
      ).timeout(const Duration(seconds: 3));
      return r.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
