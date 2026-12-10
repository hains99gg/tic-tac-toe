// Mã lỗi online → chữ tiếng Việt (contracts/online-rpc.md §3).

enum AppErrorCode {
  notAuthenticated('NOT_AUTHENTICATED', 'Không xác thực được, thử lại'),
  invalidName('INVALID_NAME', 'Tên hiển thị phải từ 1 đến 20 ký tự'),
  invalidCode('INVALID_CODE', 'Mã phòng không hợp lệ'),
  invalidBoardType('INVALID_BOARD_TYPE', 'Loại bàn không hợp lệ'),
  codeGenerationFailed('CODE_GENERATION_FAILED', 'Không tạo được phòng, thử lại'),
  alreadyInRoom(
    'ALREADY_IN_ROOM',
    'Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút.',
  ),
  roomNotFound('ROOM_NOT_FOUND', 'Không tìm thấy phòng'),
  roomFull('ROOM_FULL', 'Phòng đã đủ người'),
  roomFinished('ROOM_FINISHED', 'Phòng đã kết thúc'),
  notAPlayer('NOT_A_PLAYER', 'Bạn không ở trong phòng này'),
  gameNotPlaying('GAME_NOT_PLAYING', 'Ván đã kết thúc'),
  gameNotFinished('GAME_NOT_FINISHED', 'Ván chưa kết thúc'),
  opponentLeft('OPPONENT_LEFT', 'Đối thủ đã rời phòng'),
  notYourTurn('NOT_YOUR_TURN', 'Chưa đến lượt bạn'),
  staleState('STALE_STATE', 'Bàn cờ đã thay đổi, đang tải lại'),
  outOfBounds('OUT_OF_BOUNDS', 'Ô nằm ngoài bàn'),
  cellOccupied('CELL_OCCUPIED', 'Ô đã có quân'),
  network(null, 'Không có kết nối mạng'),
  sendFailed(null, 'Gửi thất bại, thử lại'),
  serverUnavailable(null, 'Máy chủ không phản hồi'),
  leftByTimeout(null, 'Bạn đã rời phòng do mất kết nối quá 60 giây');

  const AppErrorCode(this.serverCode, this.message);

  /// Mã máy chủ trả về; `null` với mã chỉ có ở client.
  final String? serverCode;
  final String message;
}

class AppError implements Exception {
  const AppError(this.code);

  factory AppError.fromServerCode(String raw) => AppError(
    AppErrorCode.values.firstWhere(
      (c) => c.serverCode != null && c.serverCode == raw.trim(),
      orElse: () => AppErrorCode.serverUnavailable,
    ),
  );

  final AppErrorCode code;

  String get message => code.message;

  @override
  bool operator ==(Object other) => other is AppError && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'AppError(${code.name})';
}
