// Điều khiển một phòng online: heartbeat, realtime, đặt quân lạc quan, âm
// thanh, vòng đời app (realtime.md §2–§3, contracts/game-core-api.md §6).

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'errors.dart';
import 'models.dart';
import 'online_repository.dart';

class OnlineGameView {
  const OnlineGameView({
    required this.room,
    required this.board,
    required this.opponentOnline,
    required this.inBackground,
    required this.exitedByTimeout,
    required this.pendingMove,
    required this.lastError,
  });

  final RoomSnapshot room;
  final GameState board;
  final bool opponentOnline;
  final bool inBackground;
  final bool exitedByTimeout;
  final Move? pendingMove;
  final AppError? lastError;
}

class OnlineGameController extends ChangeNotifier {
  OnlineGameController({
    required this.repo,
    required this.sound,
    required RoomSnapshot initial,
    this.heartbeatEvery = const Duration(seconds: 4),
  }) : _room = initial;

  final OnlineRepository repo;
  final SoundPlayer sound;
  final Duration heartbeatEvery;

  RoomSnapshot _room;
  List<Move> _moves = const [];
  Cell? _pending;
  bool _opponentOnline = true;
  bool _background = false;
  bool _exitedByTimeout = false;
  bool _selfLeft = false;
  bool _disposed = false;
  bool _hbInFlight = false;
  Timer? _timer;
  StreamSubscription<RoomSnapshot>? _sub;

  /// Thông báo cần hiện (SnackBar). Màn đọc rồi xoá.
  final ValueNotifier<AppError?> message = ValueNotifier(null);

  RoomSnapshot get room => _room;
  bool get exitedByTimeout => _exitedByTimeout;
  bool get opponentOnline => _opponentOnline;
  Cell? get pendingCell => _pending;

  OnlineGameView get view => OnlineGameView(
    room: _room,
    board: _safeReplay(),
    opponentOnline: _opponentOnline,
    inBackground: _background,
    exitedByTimeout: _exitedByTimeout,
    pendingMove: _pending == null
        ? null
        : (cell: _pending!, mark: _room.myMark ?? Mark.x),
    lastError: message.value,
  );

  GameState _safeReplay() {
    try {
      return replay(_room.boardType, _moves);
    } on ArgumentError {
      return GameState.initial(_room.boardType);
    }
  }

  /// Quân đang hiện (gồm quân lạc quan).
  Map<Cell, Mark> get cells {
    final m = <Cell, Mark>{for (final mv in _moves) mv.cell: mv.mark};
    if (_pending != null && _room.myMark != null) m[_pending!] = _room.myMark!;
    return m;
  }

  Move? get lastMove => _moves.isEmpty ? null : _moves.last;

  bool get _active => !_disposed && !_exitedByTimeout && !_selfLeft;

  // ----------------------------------------------------------------------
  // Vào phòng, heartbeat, vòng đời
  // ----------------------------------------------------------------------

  Future<void> start() => _connect();

  Future<void> _connect() async {
    if (!_active) return;
    final ok = await _heartbeatOnce(reloadAlways: true);
    if (!ok || !_active || _background) return;
    _sub?.cancel();
    _sub = repo.watchRoom(_room.roomId).listen(_onSnapshot);
    _timer?.cancel();
    _timer = Timer.periodic(heartbeatEvery, (_) => _heartbeatOnce());
  }

  void _stopNetwork() {
    _timer?.cancel();
    _timer = null;
    _sub?.cancel();
    _sub = null;
  }

  void onAppLifecycle(AppLifecycleState state) {
    if (!_active) return;
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        if (_background) return;
        _background = true;
        _stopNetwork();
        repo.closeRoomChannel(_room.roomId).catchError((Object _) {});
      case AppLifecycleState.resumed:
        if (!_background) return;
        _background = false;
        _connect();
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// Một lần heartbeat. Trả `false` nếu mình đã bị tính rời.
  Future<bool> _heartbeatOnce({bool reloadAlways = false}) async {
    if (_hbInFlight || !_active) return true;
    _hbInFlight = true;
    try {
      final p = await repo
          .heartbeat(_room.roomId)
          .timeout(const Duration(seconds: 3));
      if (!_active) return false;
      final online = !p.opponentInRoom || p.opponentOnline;
      var changed = online != _opponentOnline;
      _opponentOnline = online;
      if (reloadAlways ||
          p.status != _room.status ||
          p.gameNo != _room.gameNo ||
          p.moveCount != _moves.length ||
          p.opponentInRoom != _room.opponentInRoom) {
        await _reload();
        changed = false;
      }
      if (changed) _notify();
      return true;
    } on AppError catch (e) {
      if (e.code == AppErrorCode.notAPlayer ||
          e.code == AppErrorCode.roomNotFound) {
        _exitByTimeout();
        return false;
      }
      return true;
    } catch (_) {
      return true;
    } finally {
      _hbInFlight = false;
    }
  }

  void _exitByTimeout() {
    if (!_active) return;
    _exitedByTimeout = true;
    _stopNetwork();
    message.value = const AppError(AppErrorCode.leftByTimeout);
    _notify();
  }

  Future<void> _reload() async {
    try {
      final r = await repo.fetchRoom(_room.roomId);
      final mv = await repo.fetchMoves(r.roomId, r.gameNo);
      if (!_active) return;
      _applyFull(r, mv);
    } on AppError catch (e) {
      if (e.code == AppErrorCode.notAPlayer ||
          e.code == AppErrorCode.roomNotFound) {
        _exitByTimeout();
      }
    } catch (_) {}
  }

  // ----------------------------------------------------------------------
  // Áp trạng thái máy chủ
  // ----------------------------------------------------------------------

  void _onSnapshot(RoomSnapshot s) {
    if (!_active) return;
    _apply(s);
  }

  void _apply(RoomSnapshot s) {
    if (s.gameNo != _room.gameNo) {
      if (s.moveCount == 0) {
        _room = s;
        _moves = const [];
        _notify();
      } else {
        _reload();
      }
      return;
    }
    final local = _moves.length;
    if (s.moveCount == local + 1 && s.lastMove != null) {
      final prevResult = _room.result;
      _moves = [..._moves, s.lastMove!];
      if (_pending == s.lastMove!.cell) _pending = null;
      _room = s;
      _soundFor(newMove: true, prevResult: prevResult);
      _notify();
    } else if (s.moveCount > local + 1 || s.moveCount < local) {
      _reload();
    } else {
      final prevResult = _room.result;
      _room = s;
      _soundFor(newMove: false, prevResult: prevResult);
      _notify();
    }
  }

  void _applyFull(RoomSnapshot r, List<Move> mv) {
    final sameGame = r.gameNo == _room.gameNo;
    final added = sameGame ? mv.length - _moves.length : 0;
    final prevResult = sameGame ? _room.result : null;
    _room = r;
    _moves = List.unmodifiable(mv);
    if (_pending != null && cellsTaken(_pending!)) _pending = null;
    _soundFor(newMove: added > 0, prevResult: prevResult);
    _notify();
  }

  bool cellsTaken(Cell c) => _moves.any((m) => m.cell == c);

  void _soundFor({required bool newMove, required String? prevResult}) {
    final ended = prevResult == null && _room.result != null;
    if (ended) {
      final outcome = _outcome();
      if (newMove) {
        sound.playSequence([SoundEffect.place, outcome]);
      } else {
        sound.play(outcome);
      }
    } else if (newMove) {
      sound.play(SoundEffect.place);
    }
  }

  SoundEffect _outcome() {
    final r = _room.result;
    if (r == 'draw') return SoundEffect.draw;
    final winner = r == 'X' ? Mark.x : Mark.o;
    return winner == _room.myMark ? SoundEffect.win : SoundEffect.lose;
  }

  // ----------------------------------------------------------------------
  // Thao tác của người chơi
  // ----------------------------------------------------------------------

  bool get myTurn =>
      _room.status == RoomStatus.playing &&
      _room.myMark == _room.nextTurn &&
      _room.result == null;

  Future<void> tapCell(Cell cell) async {
    if (!_active || !myTurn || _pending != null) return;
    if (!isInBounds(_room.boardType, cell) || cellsTaken(cell)) return;
    _pending = cell;
    _notify();
    final seq = _moves.length + 1;
    try {
      final s = await repo.makeMove(_room.roomId, cell, seq);
      if (!_active) return;
      _pending = null;
      _apply(s);
    } on AppError catch (e) {
      if (!_active) return;
      _pending = null;
      final serverCode = e.code.serverCode != null;
      message.value = serverCode ? e : const AppError(AppErrorCode.sendFailed);
      if (e.code == AppErrorCode.staleState) _reload();
      _notify();
    } catch (_) {
      if (!_active) return;
      _pending = null;
      message.value = const AppError(AppErrorCode.sendFailed);
      _notify();
    }
  }

  Future<void> resign() async {
    if (!_active) return;
    try {
      _apply(await repo.resign(_room.roomId));
    } on AppError catch (e) {
      message.value = e;
      _reload();
    }
  }

  Future<void> requestRematch() async {
    if (!_active) return;
    try {
      _apply(await repo.requestRematch(_room.roomId));
    } on AppError catch (e) {
      if (e.code != AppErrorCode.opponentLeft) message.value = e;
      await _reload();
    }
  }

  /// Tự rời phòng. Đang chơi → phát `lose` trước (F1).
  Future<void> leave() async {
    if (!_active) return;
    if (_room.status == RoomStatus.playing) sound.play(SoundEffect.lose);
    _selfLeft = true;
    _stopNetwork();
    final id = _room.roomId;
    repo.closeRoomChannel(id).catchError((Object _) {});
    try {
      await repo.leaveRoom(id);
    } catch (_) {
      // Không chặn người chơi rời màn; máy chủ sẽ gỡ sau 64 s.
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopNetwork();
    message.dispose();
    super.dispose();
  }
}
