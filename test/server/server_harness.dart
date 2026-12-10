// Hàm dùng chung cho test máy chủ (tag `server`): gọi RPC thật trên project
// Supabase `ttt-test` bằng các client ẩn danh, như 2 máy thật.
//
// Cấu hình: `env.test.json` ở gốc repo (không commit, NFR-004), hoặc file chỉ
// ra bởi biến môi trường `TTT_ENV_FILE`. Xem yêu cầu với project ở cuối
// test/helpers/ui_hooks_p5.dart.
//
// Chạy: `flutter test --tags server --concurrency=1`
// (CI bỏ qua: `flutter test --exclude-tags server,perf`).
//
// Giới hạn đăng ký ẩn danh của Supabase (mặc định khoảng 30 lần/giờ mỗi IP):
// mỗi file test dùng một nhóm người chơi cố định; phiên đăng nhập được lưu ở
// `build/server_test_sessions/<nhóm>.json` (thư mục build/ không commit) để
// lần chạy sau dùng lại, không đăng ký thêm.
//
// Mất kết nối được mô phỏng bằng khoá `service_role` của ttt-test: lùi
// `player_presence.last_seen_at` (realtime.md §3.5) rồi cho client kia gọi RPC.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ---------------------------------------------------------------------------
// Cấu hình
// ---------------------------------------------------------------------------

class ServerEnv {
  ServerEnv(this.url, this.anonKey, this.serviceKey);

  final String url;
  final String anonKey;
  final String serviceKey;

  static ServerEnv? _cached;

  static ServerEnv load() {
    if (_cached != null) return _cached!;
    final path = Platform.environment['TTT_ENV_FILE'] ?? 'env.test.json';
    final f = File(path);
    if (!f.existsSync()) {
      fail(
        'Thiếu $path. Test máy chủ cần project Supabase ttt-test: tạo file '
        'theo env.example.json, thêm SUPABASE_SERVICE_ROLE_KEY (xem README).',
      );
    }
    final m = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    String need(String k) {
      final v = m[k];
      if (v is! String || v.isEmpty) fail('$path thiếu khoá $k');
      return v;
    }

    return _cached = ServerEnv(
      need('SUPABASE_URL'),
      need('SUPABASE_ANON_KEY'),
      need('SUPABASE_SERVICE_ROLE_KEY'),
    );
  }
}

SupabaseClient _newClient(String key) => SupabaseClient(
  ServerEnv.load().url,
  key,
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

// ---------------------------------------------------------------------------
// Lỗi RPC
// ---------------------------------------------------------------------------

/// Chạy [f], trả về mã lỗi máy chủ (`PostgrestException.message`); thất bại
/// nếu [f] không lỗi.
Future<String> rpcError(Future<Object?> f) async {
  try {
    final r = await f;
    fail('mong đợi lỗi nhưng RPC thành công: $r');
  } on PostgrestException catch (e) {
    return e.message;
  }
}

// ---------------------------------------------------------------------------
// Người chơi
// ---------------------------------------------------------------------------

class Player {
  Player._(this.label, this.client);

  final String label;
  final SupabaseClient client;

  String get id => client.auth.currentUser!.id;

  Future<Map<String, dynamic>> _rpc(
    String fn, [
    Map<String, dynamic>? params,
  ]) async {
    final r = await client.rpc<dynamic>(fn, params: params);
    return Map<String, dynamic>.from(r as Map);
  }

  Future<Map<String, dynamic>> createRoom(String boardType, String name) =>
      _rpc('create_room', {'p_board_type': boardType, 'p_name': name});

  Future<Map<String, dynamic>> joinRoom(String code, String name) =>
      _rpc('join_room', {'p_code': code, 'p_name': name});

  Future<Map<String, dynamic>> makeMove(String roomId, int x, int y, int seq) =>
      _rpc('make_move', {
        'p_room_id': roomId,
        'p_x': x,
        'p_y': y,
        'p_expected_seq': seq,
      });

  Future<Map<String, dynamic>> resign(String roomId) =>
      _rpc('resign', {'p_room_id': roomId});

  Future<Map<String, dynamic>> requestRematch(String roomId) =>
      _rpc('request_rematch', {'p_room_id': roomId});

  Future<void> leaveRoom(String roomId) async {
    await client.rpc<dynamic>('leave_room', params: {'p_room_id': roomId});
  }

  Future<Map<String, dynamic>> heartbeat(String roomId) =>
      _rpc('heartbeat', {'p_room_id': roomId});

  /// Đọc phòng qua RLS (`select` của chính người chơi); `null` nếu không thấy.
  Future<Map<String, dynamic>?> selectRoom(String roomId) =>
      client.from('rooms').select().eq('id', roomId).maybeSingle();

  Future<List<Map<String, dynamic>>> selectMoves(String roomId) => client
      .from('moves')
      .select()
      .eq('room_id', roomId)
      .order('seq', ascending: true);
}

/// Nhóm người chơi cố định của một file test; dùng lại phiên đăng nhập.
class PlayerPool {
  PlayerPool(this.name, this.size);

  final String name;
  final int size;
  final List<Player> players = [];

  File get _file => File('build/server_test_sessions/$name.json');

  Future<void> open() async {
    List<dynamic> saved = const [];
    if (_file.existsSync()) {
      try {
        saved = jsonDecode(_file.readAsStringSync()) as List<dynamic>;
      } on FormatException {
        saved = const [];
      }
    }
    for (var i = 0; i < size; i++) {
      final c = _newClient(ServerEnv.load().anonKey);
      var ok = false;
      if (i < saved.length && saved[i] is String) {
        try {
          await c.auth.setSession(saved[i] as String);
          ok = c.auth.currentUser != null;
        } on AuthException {
          ok = false;
        }
      }
      if (!ok) {
        final r = await c.auth.signInAnonymously();
        expect(r.user, isNotNull, reason: 'đăng nhập ẩn danh (bật Anonymous sign-ins)');
      }
      players.add(Player._('$name#$i', c));
    }
    _save();
  }

  void _save() {
    _file.parent.createSync(recursive: true);
    _file.writeAsStringSync(
      jsonEncode([
        for (final p in players) p.client.auth.currentSession?.refreshToken,
      ]),
    );
  }

  Player operator [](int i) => players[i];

  Future<void> close() async {
    _save();
    for (final p in players) {
      await p.client.dispose();
    }
  }
}

// ---------------------------------------------------------------------------
// Quyền service_role (chỉ dùng trong test)
// ---------------------------------------------------------------------------

class Service {
  Service() : client = _newClient(ServerEnv.load().serviceKey);

  final SupabaseClient client;

  /// Xoá mọi phòng có người trong [players] (dọn trước mỗi test).
  Future<void> clearRoomsOf(Iterable<Player> players) async {
    final ids = players.map((p) => p.id).toList();
    if (ids.isEmpty) return;
    final rows = await client
        .from('player_presence')
        .select('room_id')
        .inFilter('user_id', ids);
    final roomIds = {for (final r in rows) r['room_id'] as String};
    final hosted = await client
        .from('rooms')
        .select('id')
        .or('host_id.in.(${ids.join(',')}),guest_id.in.(${ids.join(',')})');
    roomIds.addAll(hosted.map((r) => r['id'] as String));
    if (roomIds.isNotEmpty) {
      await client.from('rooms').delete().inFilter('id', roomIds.toList());
    }
  }

  Future<Map<String, dynamic>?> room(String roomId) =>
      client.from('rooms').select().eq('id', roomId).maybeSingle();

  Future<Map<String, dynamic>?> roomByCode(String code) =>
      client.from('rooms').select().eq('code', code).maybeSingle();

  Future<int> moveCount(String roomId) async {
    final rows = await client.from('moves').select('seq').eq('room_id', roomId);
    return rows.length;
  }

  Future<DateTime?> lastSeen(String userId) async {
    final r = await client
        .from('player_presence')
        .select('last_seen_at')
        .eq('user_id', userId)
        .maybeSingle();
    if (r == null) return null;
    return DateTime.parse(r['last_seen_at'] as String);
  }

  /// Lùi lần liên lạc cuối của [userId] thêm [seconds] giây (như thể người đó
  /// đã im lặng thêm chừng ấy thời gian).
  Future<void> age(String userId, int seconds) async {
    final t = await lastSeen(userId);
    expect(t, isNotNull, reason: 'người chơi không có player_presence');
    final back = t!.subtract(Duration(seconds: seconds)).toUtc();
    await client
        .from('player_presence')
        .update({'last_seen_at': back.toIso8601String()})
        .eq('user_id', userId);
  }

  Future<int> cleanupStaleRooms() async {
    final r = await client.rpc<dynamic>('cleanup_stale_rooms');
    return (r as num).toInt();
  }

  Future<void> close() => client.dispose();
}

// ---------------------------------------------------------------------------
// Khung cho một file test
// ---------------------------------------------------------------------------

/// Mở nhóm người chơi và client service cho cả file; dọn phòng trước mỗi test.
class ServerFixture {
  ServerFixture(String pool, int size) : _pool = PlayerPool(pool, size);

  final PlayerPool _pool;
  late final Service service;

  Player operator [](int i) => _pool[i];
  List<Player> get players => _pool.players;

  void install() {
    setUpAll(() async {
      service = Service();
      await _pool.open();
    });
    setUp(() => service.clearRoomsOf(_pool.players));
    tearDownAll(() async {
      await service.clearRoomsOf(_pool.players);
      await _pool.close();
      await service.close();
    });
  }

  /// Chủ phòng [host] tạo phòng [board]; khách [guest] vào. Trả về
  /// `room_state` sau khi khách vào.
  Future<Map<String, dynamic>> startGame(
    Player host,
    Player guest, {
    String board = 'classic3x3',
  }) async {
    final created = await host.createRoom(board, 'Chủ');
    return guest.joinRoom(created['code'] as String, 'Khách');
  }
}

/// Mã phòng hợp lệ nhưng (gần như chắc chắn) không tồn tại.
Future<String> unusedCode(Service s) async {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  for (var i = 0; i < 20; i++) {
    final t = DateTime.now().microsecondsSinceEpoch + i * 7919;
    final code = List.generate(
      6,
      (k) => alphabet[(t ~/ (k * 97 + 1) + k * 31) % alphabet.length],
    ).join();
    if (await s.roomByCode(code) == null) return code;
  }
  fail('không tìm được mã trống');
}

const Matcher isRoomCode = _RoomCode();

class _RoomCode extends Matcher {
  const _RoomCode();

  @override
  bool matches(Object? item, Map<dynamic, dynamic> matchState) =>
      item is String && RegExp(r'^[A-HJ-NP-Z2-9]{6}$').hasMatch(item);

  @override
  Description describe(Description d) => d.add('mã phòng 6 ký tự hợp lệ');
}
