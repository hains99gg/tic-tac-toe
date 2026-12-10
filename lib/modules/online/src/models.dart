// Kiểu online phía app (data-model §1.5), dựng từ JSON của máy chủ
// (contracts/online-rpc.md §2, realtime.md §3.3). Dữ liệu sai → FormatException
// (NFR-007).

import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'room_code.dart';

enum RoomRole { host, guest }

enum RoomStatus { waiting, playing, finished }

T _req<T>(Map<String, Object?> j, String k) {
  final v = j[k];
  if (v is! T) throw FormatException('room_state: "$k" sai kiểu', v);
  return v;
}

T? _opt<T>(Map<String, Object?> j, String k) {
  final v = j[k];
  if (v == null) return null;
  if (v is! T) throw FormatException('room_state: "$k" sai kiểu', v);
  return v as T;
}

RoomStatus _status(Object? v) => switch (v) {
  'waiting' => RoomStatus.waiting,
  'playing' => RoomStatus.playing,
  'finished' => RoomStatus.finished,
  _ => throw FormatException('status lạ', v),
};

Mark _mark(Object? v) => switch (v) {
  'X' => Mark.x,
  'O' => Mark.o,
  _ => throw FormatException('mark lạ', v),
};

BoardType _board(Object? v) => switch (v) {
  'classic3x3' => BoardType.classic3x3,
  'infinite' => BoardType.infinite,
  _ => throw FormatException('board_type lạ', v),
};

int _nonNeg(Map<String, Object?> j, String k) {
  final v = _req<int>(j, k);
  if (v < 0) throw FormatException('"$k" âm', v);
  return v;
}

Cell _cell(BoardType type, Object? x, Object? y) {
  if (x is! int || y is! int) throw FormatException('toạ độ sai kiểu', [x, y]);
  final c = (x: x, y: y);
  if (!isInBounds(type, c)) throw FormatException('toạ độ ngoài biên', [x, y]);
  return c;
}

class RoomSnapshot {
  RoomSnapshot._({
    required this.roomId,
    required this.code,
    required this.boardType,
    required this.status,
    required this.myRole,
    required this.myMark,
    required this.myName,
    required this.opponentName,
    required this.opponentInRoom,
    required this.gameNo,
    required this.nextTurn,
    required this.moveCount,
    required this.lastMove,
    required this.result,
    required this.endReason,
    required this.winLine,
    required this.rematchByMe,
    required this.rematchByOpponent,
  });

  factory RoomSnapshot.fromJson(
    Map<String, Object?> json, {
    required String myUserId,
  }) {
    final id = _req<String>(json, 'id');
    final code = _req<String>(json, 'code');
    if (!isValidRoomCode(code)) throw FormatException('mã phòng sai', code);
    final board = _board(json['board_type']);
    final status = _status(json['status']);
    final hostId = _opt<String>(json, 'host_id');
    final guestId = _opt<String>(json, 'guest_id');
    final xPlayer = _req<String>(json, 'x_player');
    final RoomRole role;
    if (hostId == myUserId) {
      role = RoomRole.host;
    } else if (guestId == myUserId) {
      role = RoomRole.guest;
    } else {
      throw const FormatException('người gọi không ở trong phòng');
    }
    final hostName = _opt<String>(json, 'host_name') ?? '';
    final guestName = _opt<String>(json, 'guest_name');
    final lm = _opt<Map<String, Object?>>(json, 'last_move');
    Move? lastMove;
    if (lm != null) {
      lastMove = (
        cell: _cell(board, lm['x'], lm['y']),
        mark: _mark(lm['mark']),
      );
      if (lm['seq'] is! int) throw FormatException('seq sai', lm['seq']);
    }
    final wl = json['win_line'];
    final winLine = <Cell>[];
    if (wl != null) {
      if (wl is! List) throw FormatException('win_line sai kiểu', wl);
      for (final p in wl) {
        if (p is! List || p.length != 2) throw FormatException('win_line', p);
        winLine.add(_cell(board, p[0], p[1]));
      }
    }
    final result = _opt<String>(json, 'result');
    if (result != null && !const ['X', 'O', 'draw'].contains(result)) {
      throw FormatException('result lạ', result);
    }
    final endReason = _opt<String>(json, 'end_reason');
    final rh = _opt<bool>(json, 'rematch_host') ?? false;
    final rg = _opt<bool>(json, 'rematch_guest') ?? false;
    final isHost = role == RoomRole.host;
    return RoomSnapshot._(
      roomId: id,
      code: code,
      boardType: board,
      status: status,
      myRole: role,
      myMark: xPlayer == myUserId ? Mark.x : Mark.o,
      myName: isHost ? hostName : (guestName ?? ''),
      opponentName: isHost ? guestName : hostName,
      opponentInRoom: isHost ? guestId != null : hostId != null,
      gameNo: _nonNeg(json, 'game_no'),
      nextTurn: _mark(json['next_turn']),
      moveCount: _nonNeg(json, 'move_count'),
      lastMove: lastMove,
      result: result,
      endReason: endReason,
      winLine: List.unmodifiable(winLine),
      rematchByMe: isHost ? rh : rg,
      rematchByOpponent: isHost ? rg : rh,
    );
  }

  final String roomId;
  final String code;
  final BoardType boardType;
  final RoomStatus status;
  final RoomRole myRole;
  final Mark? myMark;
  final String myName;
  final String? opponentName;
  final bool opponentInRoom;
  final int gameNo;
  final Mark nextTurn;
  final int moveCount;
  final Move? lastMove;

  /// `X` / `O` / `draw` / null.
  final String? result;
  final String? endReason;
  final List<Cell> winLine;
  final bool rematchByMe;
  final bool rematchByOpponent;
}

class PresenceState {
  const PresenceState({
    required this.status,
    required this.gameNo,
    required this.moveCount,
    required this.opponentInRoom,
    required this.opponentOnline,
  });

  factory PresenceState.fromJson(Map<String, Object?> json) => PresenceState(
    status: _status(json['status']),
    gameNo: _nonNeg(json, 'game_no'),
    moveCount: _nonNeg(json, 'move_count'),
    opponentInRoom: _req<bool>(json, 'opponent_in_room'),
    opponentOnline: _req<bool>(json, 'opponent_online'),
  );

  final RoomStatus status;
  final int gameNo;
  final int moveCount;
  final bool opponentInRoom;
  final bool opponentOnline;
}
