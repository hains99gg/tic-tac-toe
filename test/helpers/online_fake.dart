// `OnlineRepository` giả cho widget test phase 5: một "máy chủ" nhỏ trong bộ
// nhớ, làm đúng contracts/online-rpc.md ở mức đủ cho test phía app, và cho
// test điều khiển đối thủ (vào phòng, đi nước, đầu hàng, rời, chơi lại, mất
// kết nối). Quy ước cắm vào app: test/helpers/ui_hooks_p5.dart.

import 'dart:async';

import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/online/online.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'sound_fake.dart';

const String kFakeRoomId = '11111111-1111-4111-8111-111111111111';
const String kMeId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const String kOppId = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

String _mark(Mark m) => m == Mark.x ? 'X' : 'O';

class FakeOnlineRepository implements OnlineRepository {
  FakeOnlineRepository({
    this.code = 'K7M2QX',
    this.opponentName = 'Bạn Bè',
    this.joinBoardType = BoardType.classic3x3,
  });

  /// Mã phòng `createRoom` sẽ cấp.
  final String code;
  final String opponentName;

  /// Loại bàn của phòng khi mình là khách (`joinRoom`).
  BoardType joinBoardType;

  /// Nhật ký lời gọi, ví dụ `createRoom:classic3x3:Mon`,
  /// `makeMove:1,1:seq1`, `heartbeat`.
  final List<String> calls = [];

  // ----- cấu hình lỗi / độ trễ -----

  bool network = true;
  AppError? createError;
  AppError? joinError;

  /// Lỗi cho các lần gọi `makeMove` kế tiếp (lấy lần lượt từ đầu danh sách).
  /// Phần tử `null` = lần đó chạy bình thường.
  final List<AppError?> makeMoveErrors = [];

  /// Khi khác null: `makeMove` ghi nước vào "máy chủ" nhưng vẫn ném lỗi này
  /// (nước đã tới máy chủ nhưng mất phản hồi, FR-009 AC5).
  AppError? makeMoveLostReply;

  /// Khi khác null: `makeMove` chờ completer này rồi mới xử lý.
  Completer<void>? makeMoveGate;

  /// Lỗi cho các lần `heartbeat` kế tiếp (lấy lần lượt; hết thì bình thường).
  final List<AppError> heartbeatErrors = [];

  /// `heartbeat` không bao giờ trả lời (treo).
  bool heartbeatHangs = false;

  /// `false`: thay đổi do đối thủ/máy chủ không phát sự kiện realtime (lỡ sự
  /// kiện); app chỉ biết qua `heartbeat` / `fetchRoom`.
  bool emitRealtime = true;

  // ----- trạng thái "máy chủ" -----

  Map<String, Object?>? _room;
  final List<Move> _moves = [];
  bool _meInRoom = false;
  bool opponentOnline = true;
  bool signedIn = false;
  final List<StreamController<RoomSnapshot>> _channels = [];

  bool get hasRoom => _room != null;
  bool get meInRoom => _meInRoom;
  bool get channelOpen => _channels.any((c) => !c.isClosed);
  int get heartbeatCount => calls.where((c) => c == 'heartbeat').length;
  int get makeMoveCount => calls.where((c) => c.startsWith('makeMove')).length;
  List<Move> get serverMoves => List.unmodifiable(_moves);
  Map<String, Object?> get roomJson => Map.of(_room!);

  RoomSnapshot get _snap => RoomSnapshot.fromJson(Map.of(_room!), myUserId: kMeId);

  bool get _iAmHost => _room!['host_id'] == kMeId;
  String get _hostKey => 'host_id';
  String get _guestKey => 'guest_id';
  String get _oppKey => _iAmHost ? _guestKey : _hostKey;

  Mark _markOf(String userId) =>
      _room!['x_player'] == userId ? Mark.x : Mark.o;

  Mark get myMark => _markOf(kMeId);
  Mark get oppMark => myMark.other;

  void _emit() {
    if (!emitRealtime || _room == null) return;
    for (final c in _channels) {
      if (!c.isClosed) c.add(_snap);
    }
  }

  BoardType get _boardType => _room!['board_type'] == 'infinite'
      ? BoardType.infinite
      : BoardType.classic3x3;

  // ======================================================================
  // OnlineRepository
  // ======================================================================

  @override
  Future<void> ensureSignedIn() async {
    calls.add('ensureSignedIn');
    signedIn = true;
  }

  @override
  Future<bool> hasNetwork() async {
    calls.add('hasNetwork');
    return network;
  }

  @override
  Future<RoomSnapshot> createRoom(BoardType type, String name) async {
    calls.add('createRoom:${type.name}:$name');
    if (!network) throw const AppError(AppErrorCode.network);
    if (createError != null) throw createError!;
    _moves.clear();
    _room = {
      'id': kFakeRoomId,
      'code': code,
      'board_type': type.name,
      'status': 'waiting',
      'host_id': kMeId,
      'host_name': name,
      'guest_id': null,
      'guest_name': null,
      'x_player': kMeId,
      'game_no': 1,
      'next_turn': 'X',
      'move_count': 0,
      'last_move': null,
      'result': null,
      'end_reason': null,
      'win_line': null,
      'rematch_host': false,
      'rematch_guest': false,
    };
    _meInRoom = true;
    return _snap;
  }

  @override
  Future<RoomSnapshot> joinRoom(String code, String name) async {
    calls.add('joinRoom:$code:$name');
    if (!network) throw const AppError(AppErrorCode.network);
    if (joinError != null) throw joinError!;
    _moves.clear();
    _room = {
      'id': kFakeRoomId,
      'code': code,
      'board_type': joinBoardType.name,
      'status': 'playing',
      'host_id': kOppId,
      'host_name': opponentName,
      'guest_id': kMeId,
      'guest_name': name,
      'x_player': kOppId,
      'game_no': 1,
      'next_turn': 'X',
      'move_count': 0,
      'last_move': null,
      'result': null,
      'end_reason': null,
      'win_line': null,
      'rematch_host': false,
      'rematch_guest': false,
    };
    _meInRoom = true;
    return _snap;
  }

  @override
  Future<RoomSnapshot> makeMove(
    String roomId,
    Cell cell,
    int expectedSeq,
  ) async {
    calls.add('makeMove:${cell.x},${cell.y}:seq$expectedSeq');
    if (makeMoveGate != null) await makeMoveGate!.future;
    if (makeMoveErrors.isNotEmpty) {
      final e = makeMoveErrors.removeAt(0);
      if (e != null) throw e;
    }
    if (!_meInRoom || _room == null) {
      throw const AppError(AppErrorCode.notAPlayer);
    }
    _serverMove(kMeId, cell, expectedSeq);
    if (makeMoveLostReply != null) {
      final e = makeMoveLostReply!;
      makeMoveLostReply = null;
      _emitLater();
      throw e;
    }
    final snap = _snap;
    _emitLater();
    return snap;
  }

  /// Sự kiện realtime của chính thay đổi do mình gây ra tới sau phản hồi RPC
  /// (như Supabase thật).
  void _emitLater() => scheduleMicrotask(_emit);

  void _serverMove(String userId, Cell cell, int expectedSeq) {
    final r = _room!;
    if (r['status'] != 'playing') {
      throw const AppError(AppErrorCode.gameNotPlaying);
    }
    final mark = _markOf(userId);
    if (_mark(mark) != r['next_turn']) {
      throw const AppError(AppErrorCode.notYourTurn);
    }
    if (expectedSeq != (r['move_count']! as int) + 1) {
      throw const AppError(AppErrorCode.staleState);
    }
    var state = replay(_boardType, _moves);
    final outcome = state.play(cell);
    switch (outcome) {
      case Rejected(:final reason):
        throw AppError(
          reason == MoveRejection.occupied
              ? AppErrorCode.cellOccupied
              : reason == MoveRejection.outOfBounds
              ? AppErrorCode.outOfBounds
              : AppErrorCode.gameNotPlaying,
        );
      case Accepted(:final next):
        state = next;
    }
    _moves.add((cell: cell, mark: mark));
    r['move_count'] = _moves.length;
    r['last_move'] = {
      'seq': _moves.length,
      'x': cell.x,
      'y': cell.y,
      'mark': _mark(mark),
    };
    r['next_turn'] = _mark(mark.other);
    switch (state.result) {
      case Win(:final winner, :final line):
        r['status'] = 'finished';
        r['result'] = _mark(winner);
        r['end_reason'] = 'line';
        r['win_line'] = [
          for (final c in line) [c.x, c.y],
        ];
      case Draw():
        r['status'] = 'finished';
        r['result'] = 'draw';
        r['end_reason'] = 'draw';
      case Ongoing():
        break;
    }
  }

  @override
  Future<RoomSnapshot> resign(String roomId) async {
    calls.add('resign');
    final r = _room;
    if (r == null || !_meInRoom) throw const AppError(AppErrorCode.notAPlayer);
    if (r['status'] != 'playing') {
      throw const AppError(AppErrorCode.gameNotPlaying);
    }
    r['status'] = 'finished';
    r['result'] = _mark(oppMark);
    r['end_reason'] = 'resign';
    final snap = _snap;
    _emitLater();
    return snap;
  }

  @override
  Future<RoomSnapshot> requestRematch(String roomId) async {
    calls.add('requestRematch');
    final r = _room;
    if (r == null || !_meInRoom) throw const AppError(AppErrorCode.notAPlayer);
    if (r['status'] != 'finished') {
      throw const AppError(AppErrorCode.gameNotFinished);
    }
    if (r[_oppKey] == null) throw const AppError(AppErrorCode.opponentLeft);
    r[_iAmHost ? 'rematch_host' : 'rematch_guest'] = true;
    _maybeStartRematch();
    final snap = _snap;
    _emitLater();
    return snap;
  }

  void _maybeStartRematch() {
    final r = _room!;
    if (r['rematch_host'] != true || r['rematch_guest'] != true) return;
    final hostId = r['host_id']! as String;
    final guestId = r['guest_id']! as String;
    final xPlayer = r['x_player']! as String;
    final oPlayer = xPlayer == hostId ? guestId : hostId;
    final result = r['result'];
    String nextX;
    if (result == 'draw') {
      nextX = oPlayer;
    } else {
      final winner = result == 'X' ? xPlayer : oPlayer;
      nextX = winner == hostId ? guestId : hostId;
    }
    _moves.clear();
    r
      ..['game_no'] = (r['game_no']! as int) + 1
      ..['x_player'] = nextX
      ..['next_turn'] = 'X'
      ..['move_count'] = 0
      ..['last_move'] = null
      ..['result'] = null
      ..['end_reason'] = null
      ..['win_line'] = null
      ..['rematch_host'] = false
      ..['rematch_guest'] = false
      ..['status'] = 'playing';
  }

  @override
  Future<void> leaveRoom(String roomId) async {
    calls.add('leaveRoom');
    final r = _room;
    if (r == null || !_meInRoom) return;
    _removePlayer(kMeId);
    _meInRoom = false;
  }

  void _removePlayer(String userId) {
    final r = _room!;
    final key = r['host_id'] == userId ? 'host_id' : 'guest_id';
    if (r['status'] == 'playing') {
      r['status'] = 'finished';
      r['result'] = _mark(_markOf(userId).other);
      r['end_reason'] = 'leave';
    }
    r[key] = null;
    r['rematch_host'] = false;
    r['rematch_guest'] = false;
    if (r['host_id'] == null && r['guest_id'] == null) _room = null;
  }

  @override
  Future<PresenceState> heartbeat(String roomId) async {
    calls.add('heartbeat');
    if (heartbeatHangs) return Completer<PresenceState>().future;
    if (heartbeatErrors.isNotEmpty) throw heartbeatErrors.removeAt(0);
    if (_room == null) throw const AppError(AppErrorCode.roomNotFound);
    if (!_meInRoom) throw const AppError(AppErrorCode.notAPlayer);
    final r = _room!;
    final oppIn = r[_oppKey] != null;
    return PresenceState.fromJson({
      'status': r['status'],
      'game_no': r['game_no'],
      'move_count': r['move_count'],
      'opponent_in_room': oppIn,
      'opponent_online': oppIn && opponentOnline,
    });
  }

  @override
  Future<RoomSnapshot> fetchRoom(String roomId) async {
    calls.add('fetchRoom');
    if (_room == null) throw const AppError(AppErrorCode.roomNotFound);
    if (!_meInRoom) throw const AppError(AppErrorCode.notAPlayer);
    return _snap;
  }

  @override
  Future<List<Move>> fetchMoves(String roomId, int gameNo) async {
    calls.add('fetchMoves:$gameNo');
    return List.of(_moves);
  }

  @override
  Stream<RoomSnapshot> watchRoom(String roomId) {
    calls.add('watchRoom');
    final c = StreamController<RoomSnapshot>.broadcast();
    _channels.add(c);
    return c.stream;
  }

  @override
  Future<void> closeRoomChannel(String roomId) async {
    calls.add('closeRoomChannel');
    for (final c in _channels) {
      if (!c.isClosed) await c.close();
    }
  }

  // ======================================================================
  // Điều khiển phía đối thủ / máy chủ (test gọi)
  // ======================================================================

  /// Khách vào phòng của mình (mình là chủ phòng).
  void opponentJoins({String? name}) {
    final r = _room!;
    r['guest_id'] = kOppId;
    r['guest_name'] = name ?? opponentName;
    r['status'] = 'playing';
    _emit();
  }

  /// Đối thủ đi nước (x, y) và máy chủ chấp nhận.
  void opponentMoves(int x, int y) {
    _serverMove(kOppId, (x: x, y: y), (_room!['move_count']! as int) + 1);
    _emit();
  }

  void opponentResigns() {
    final r = _room!;
    r['status'] = 'finished';
    r['result'] = _mark(myMark);
    r['end_reason'] = 'resign';
    _emit();
  }

  /// Đối thủ rời (bấm nút hoặc bị máy chủ gỡ do mất kết nối quá 64 s).
  void opponentLeaves() {
    _removePlayer(kOppId);
    _emit();
  }

  void opponentRequestsRematch() {
    final r = _room!;
    r[_iAmHost ? 'rematch_guest' : 'rematch_host'] = true;
    _maybeStartRematch();
    _emit();
  }

  /// Máy chủ gỡ mình khỏi phòng do mất kết nối quá 64 s.
  void expireMe() {
    if (_room != null) _removePlayer(kMeId);
    _meInRoom = false;
  }
}

/// Bộ phát giả ghi thêm trạng thái màn hình lúc mỗi lời gọi (F1: `lose` phải
/// được gọi khi màn ván còn hiện).
class ProbeSoundPlayer extends RecordingSoundPlayer {
  ProbeSoundPlayer(this.probe);

  /// Đọc trạng thái màn hình lúc âm được gọi.
  final bool Function() probe;
  final List<bool> probeAtCall = [];

  @override
  Future<void> play(SoundEffect effect) {
    probeAtCall.add(probe());
    return super.play(effect);
  }

  @override
  Future<void> playSequence(List<SoundEffect> effects) {
    probeAtCall.add(probe());
    return super.playSequence(effects);
  }
}
