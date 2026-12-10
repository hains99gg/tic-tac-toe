// Điểm bám cho test phase 5 (bước 7): chơi online.
//
// Bổ sung cho `ui_hooks.dart` (phase 1) … `ui_hooks_p4.dart` (phase 4); các
// file đó đã khoá, không sửa. contracts/game-core-api.md §6, online-rpc.md,
// realtime.md và data-model.md §1.5 đã nêu API của module `online`; file này
// chỉ ghi phần chúng chưa nêu: cách test cắm `OnlineRepository` giả vào app,
// cách dựng `RoomSnapshot`/`PresenceState`/`AppError`, và cách widget test tìm
// các màn online. Các quy ước dưới đây do bước 7 phase 5 đề xuất, có hiệu lực
// khi Mon (QA + Tech lead) duyệt PR test phase 5. Bước 8 phải dựng code khớp
// các quy ước này; không sửa file này.
//
// Chữ hiển thị lấy nguyên văn từ spec ở mọi chỗ spec có ghi chữ; chữ chỉ có ở
// plan/contracts thì lấy nguyên văn từ contracts/online-rpc.md §3.

import 'package:flutter/widgets.dart';

// ---------------------------------------------------------------------------
// API module `online` (package:tic_tac_toe/modules/online/online.dart)
// ---------------------------------------------------------------------------
//
// Export đúng tên ở contracts/game-core-api.md §6 (`OnlineRepository`,
// `normalizeRoomCode`, `isValidRoomCode`, `OnlineGameController`) và
// data-model.md §1.5 (`RoomRole`, `RoomStatus`, `RoomSnapshot`,
// `PresenceState`, `OnlineGameView`, `AppError`), thêm:
//
//   final onlineRepositoryProvider = Provider<OnlineRepository>(...);
//       // bản thật: SupabaseOnlineRepository (khởi tạo Supabase lười, chỉ khi
//       // vào màn Chơi online lần đầu, NFR-002). Test thay bằng bản giả qua
//       // ProviderScope.overrides. Mọi lời gọi mạng của chế độ online đi qua
//       // provider này.
//
//   enum AppErrorCode {
//     notAuthenticated, invalidName, invalidCode, invalidBoardType,
//     codeGenerationFailed, alreadyInRoom, roomNotFound, roomFull,
//     roomFinished, notAPlayer, gameNotPlaying, gameNotFinished,
//     opponentLeft, notYourTurn, staleState, outOfBounds, cellOccupied,
//     // mã phía client:
//     network, sendFailed, serverUnavailable, leftByTimeout,
//   }
//   class AppError implements Exception {
//     const AppError(AppErrorCode code);
//     final AppErrorCode code;
//     String get message;                 // chữ tiếng Việt, online-rpc.md §3
//     factory AppError.fromServerCode(String raw);
//         // 'ROOM_FULL' → roomFull …; chuỗi lạ → serverUnavailable
//   }
//   `AppError` so sánh bằng nhau theo `code` (== và hashCode).
//
//   RoomSnapshot.fromJson(Map<String, Object?> json, {required String myUserId})
//       // dựng từ `room_state` (online-rpc.md §2) theo góc nhìn của
//       // `myUserId`. Kiểu trường: roomId String, code String, boardType
//       // BoardType, status RoomStatus, myRole RoomRole, myMark Mark?,
//       // myName String, opponentName String?, opponentInRoom bool, gameNo int,
//       // nextTurn Mark, moveCount int, lastMove Move?, winLine List<Cell>
//       // (rỗng khi không có), rematchByMe bool, rematchByOpponent bool.
//       // Dữ liệu sai (thiếu trường bắt buộc, sai kiểu, giá trị ngoài tập cho
//       // phép, toạ độ ngoài biên, myUserId không phải người trong phòng) →
//       // ném FormatException (NFR-007: input từ mạng cũng được kiểm tra).
//   PresenceState.fromJson(Map<String, Object?> json)
//       // `presence_state` (realtime.md §3.3); trường status RoomStatus,
//       // gameNo int, moveCount int, opponentInRoom bool, opponentOnline bool.
//       // Dữ liệu sai → FormatException.
//
// `package:tic_tac_toe/modules/settings/settings.dart` export thêm đúng chữ ký
// contracts §4: `validateDisplayName`, `NameError`, `displayNameLength`.

// ---------------------------------------------------------------------------
// Hành vi `OnlineRepository` mà app được phép giả định (bản giả tuân theo)
// ---------------------------------------------------------------------------
//
// - Mọi lỗi ném ra là `AppError`. Lỗi máy chủ trả về dùng mã máy chủ; mất
//   mạng / hết thời gian chờ dùng `network` hoặc `serverUnavailable`.
// - `watchRoom` trả về stream mới mỗi lần gọi; mỗi sự kiện là `RoomSnapshot`
//   mới nhất của phòng (kể cả thay đổi do chính mình gây ra, như Supabase
//   thật). `closeRoomChannel` đóng stream đó.
// - `heartbeat` khi mình đã bị gỡ khỏi phòng ném `AppError(notAPlayer)` hoặc
//   `AppError(roomNotFound)`.

// ---------------------------------------------------------------------------
// Màn "Chơi online" (sảnh): FR-008, FR-001 AC2
// ---------------------------------------------------------------------------
//
// Đường đi: màn chính → chạm `kModeOnline` → sảnh. Sảnh có:
// - Ô tên hiển thị: `TextField`/`TextFormField` mang key [kOnlineNameFieldKey],
//   khi mở sảnh điền sẵn tên đã lưu (`settings.display_name`). Lỗi tên hiện
//   ngay tại ô này (`InputDecoration.errorText`, chữ [kInvalidName]).
// - Nút [kCreateRoom].
// - Ô mã phòng: `TextField`/`TextFormField` mang key [kRoomCodeFieldKey].
// - Nút [kJoinRoom].
// - Không có lựa chọn loại bàn (chữ chứa `kBoard3x3` / `kBoardInfinite`) khi
//   chưa bấm [kCreateRoom].
//
// Tạo phòng: bấm [kCreateRoom] → app kiểm tra tên ở client (sai → lỗi tại ô
// tên, không hiện lựa chọn bàn, không gọi mạng). Tên hợp lệ → hiện 2 lựa
// chọn bàn (widget bấm được có chữ chứa `kBoard3x3` / `kBoardInfinite`, trên
// sảnh, hộp thoại, bottom sheet hay màn mới đều được). Chọn bàn → app gọi
// `hasNetwork()`; `false` → [kNoNetwork], không gọi `createRoom`. Có mạng →
// `ensureSignedIn()` rồi `createRoom(loại bàn, tên đã cắt 2 đầu)`.
//
// Vào phòng: gõ mã vào [kRoomCodeFieldKey], bấm [kJoinRoom] → kiểm tra tên
// (như trên), chuẩn hoá + kiểm tra mã (`normalizeRoomCode`,
// `isValidRoomCode`; sai → [kInvalidCode], không gọi mạng), `hasNetwork()`,
// rồi `ensureSignedIn()` và `joinRoom(mã đã chuẩn hoá, tên đã cắt 2 đầu)`.
//
// Mọi lỗi tạo/vào phòng (kiểm tra ở client, không có mạng, lỗi máy chủ): hiện
// đúng chữ của lỗi (bảng online-rpc.md §3; SnackBar, dòng chữ hay hộp thoại
// đều được) và **sảnh lại hiện ra** (nút [kCreateRoom] và [kJoinRoom] nhìn
// thấy được, lựa chọn bàn đã đóng), không vào màn chờ hay màn ván.
//
// Tên đã dùng để tạo/vào phòng thành công được lưu vào `settings.display_name`
// (FR-008 AC5: lưu lại cho lần sau).

const Key kOnlineNameFieldKey = ValueKey<String>('online-name');
const Key kRoomCodeFieldKey = ValueKey<String>('room-code');

const String kCreateRoom = 'Tạo phòng';
const String kJoinRoom = 'Vào phòng';

// ---------------------------------------------------------------------------
// Màn chờ đối thủ (chủ phòng, FR-008 AC1)
// ---------------------------------------------------------------------------
//
// Sau `createRoom` thành công: màn chờ có một `Text` đúng bằng mã phòng (6 ký
// tự, không chèn dấu cách), chữ [kWaitingOpponent], và nút sao chép (chữ hoặc
// tooltip [kCopyCode]) chép đúng mã vào clipboard (`Clipboard.setData`).
// Chưa có bàn cờ. Khi phòng chuyển `playing` (sự kiện `watchRoom`, hoặc
// `heartbeat` báo `status` khác bản trên máy thì `fetchRoom`), app chuyển
// sang màn ván.
// Nút back hệ thống ở màn chờ → hộp xác nhận `kConfirm`/`kCancel`
// (FR-001 AC3). Đồng ý → `leaveRoom` rồi về màn chính; Huỷ → ở lại màn chờ,
// không gọi gì.

const String kWaitingOpponent = 'Đang chờ đối thủ';
const String kCopyCode = 'Sao chép';

// ---------------------------------------------------------------------------
// Màn ván online (cả 2 loại bàn)
// ---------------------------------------------------------------------------
//
// - Bàn 3×3 dùng lại `cellKey`/`winCellKey`/quân `X` `O` (ui_hooks.dart); bàn
//   vô hạn dùng lại `InfiniteBoard` (ui_hooks_p4.dart, trường `cells`,
//   `winLine`, `lastMove`).
// - Luôn có dòng chữ chứa [kOnlineBoardLabel3x3] hoặc [kOnlineBoardLabelInfinite]
//   theo `board_type` của phòng (FR-001 AC2), cho cả chủ phòng và khách.
// - Có chữ chứa tên hiển thị của mình và của đối thủ như lúc vào phòng
//   (FR-015 AC3: đổi tên trong Cài đặt không đổi tên trong phòng hiện tại).
// - Nút `kSettings` (ui_hooks.dart) mở Cài đặt bằng `push` (FR-015 AC2).
// - Khi ván đang chơi: nút [kResign] và [kLeaveRoom]. Bấm → hộp xác nhận
//   `kConfirm`/`kCancel`; hộp rời phòng (cả khi bấm back hệ thống) có chữ chứa
//   "thua" (FR-001 AC3, FR-010 AC4). Huỷ → không gọi gì, ván giữ nguyên.
// - Khi ván đã kết thúc: kết quả đúng một trong `kYouWin` / `kYouLose` /
//   `kDraw` (ui_hooks.dart, FR-004 AC1); nút [kLeaveRoom]; nút [kRematch] nếu
//   đối thủ còn trong phòng và mình chưa bấm; mình đã bấm mà đối thủ chưa →
//   [kWaitingRematch] (và không còn nút [kRematch]). Rời phòng khi ván đã kết
//   thúc: có hỏi xác nhận hay không là tự do (test bấm `kConfirm` nếu hộp
//   hiện), không phát âm thanh.
// - Đối thủ không còn trong phòng → [kOpponentLeft], không có [kRematch],
//   không có [kWaitingRematch], vẫn có [kLeaveRoom] (FR-011 AC4).
// - `PresenceState.opponentOnline == false` (đối thủ còn trong phòng) →
//   [kOpponentOffline]; `true` → chữ đó biến mất (FR-010 AC1). Chủ phòng ở
//   màn chờ không hiện chữ này.
// - Đặt quân lạc quan (contracts §6): chạm ô hợp lệ đến lượt mình → quân hiện
//   ngay ở khung hình kế tiếp, `makeMove(roomId, ô, moveCount + 1)` được gọi
//   đúng 1 lần. Không phải lượt mình, ô đã có quân, ván không ở `playing`,
//   hoặc đang chờ phản hồi của nước trước → không gọi `makeMove`, không đổi
//   bàn, không âm thanh. `makeMove` ném lỗi → gỡ quân, hiện [kSendFailed]
//   (với `network`/`serverUnavailable`/lỗi lạ) hoặc chữ của mã lỗi máy chủ;
//   không tự gọi lại.
// - Âm thanh (FR-012): `place` phát khi nước đi được **máy chủ chấp nhận**
//   (`makeMove` trả về, hoặc sự kiện cho thấy nước mới của đối thủ), đúng 1
//   lần mỗi nước dù sự kiện realtime của chính nước đó tới sau. Nước làm ván
//   kết thúc → `playSequence([place, <kết quả>])`. Kết thúc không do nước đi
//   (đầu hàng, rời phòng) → `play(<kết quả>)`. Mình bấm Rời phòng/back + đồng ý
//   khi ván đang chơi → `play(lose)` được gọi **trước khi** màn ván rời khỏi
//   màn hình (F1). Bị tính rời do mất kết nối → không âm nào.
//
// Heartbeat và vòng đời (realtime.md §2, §3; contracts §6):
// - Khi vào màn chờ/màn ván và mỗi khi trở lại foreground: `heartbeat` trước;
//   thành công rồi mới `fetchRoom`, `fetchMoves` (lúc quay lại foreground) và
//   `watchRoom`. Sau đó `heartbeat` mỗi 4 s (đồng hồ giả của flutter_test), mỗi
//   lần chờ tối đa 3 s, không gọi chồng khi lần trước chưa xong và chưa quá 3 s.
// - `AppLifecycleState.hidden` / `paused` → ngừng heartbeat, gọi
//   `closeRoomChannel`, không gọi `leaveRoom`. `inactive` không tính là nền.
// - Mở Cài đặt từ màn chờ/màn ván không dừng heartbeat.
// - `heartbeat` ném `AppError(notAPlayer | roomNotFound)` khi mình chưa tự rời
//   → trong ≤ 1 s: về màn chính và hiện [kLeftByTimeout] (SnackBar hay hộp
//   thoại trên màn chính đều được), không âm thanh. Lỗi khác của heartbeat →
//   bỏ qua, không thông báo, giữ nguyên màn.
// - Khi rời màn phòng (về màn chính) hoặc khi `ProviderScope` bị gỡ: dừng mọi
//   hẹn giờ (không để `Timer` treo sau khi test kết thúc).

const String kOnlineBoardLabel3x3 = 'Bàn 3×3';
const String kOnlineBoardLabelInfinite = 'Bàn vô hạn';

const String kResign = 'Đầu hàng';
const String kLeaveRoom = 'Rời phòng';
const String kRematch = 'Chơi lại';
const String kWaitingRematch = 'Đang chờ đối thủ đồng ý';
const String kOpponentOffline = 'Đối thủ đang offline';
const String kOpponentLeft = 'Đối thủ đã rời phòng';

// ---------------------------------------------------------------------------
// Chữ thông báo (online-rpc.md §3, nguyên văn)
// ---------------------------------------------------------------------------

const String kInvalidName = 'Tên hiển thị phải từ 1 đến 20 ký tự';
const String kInvalidCode = 'Mã phòng không hợp lệ';
const String kNoNetwork = 'Không có kết nối mạng';
const String kAlreadyInRoom =
    'Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút.';
const String kRoomNotFound = 'Không tìm thấy phòng';
const String kRoomFull = 'Phòng đã đủ người';
const String kRoomFinished = 'Phòng đã kết thúc';
const String kSendFailed = 'Gửi thất bại, thử lại';
const String kLeftByTimeout = 'Bạn đã rời phòng do mất kết nối quá 60 giây';

/// Bảng mã lỗi → chữ (online-rpc.md §3). Khoá là tên phần tử `AppErrorCode`.
const Map<String, String> kAppErrorMessages = {
  'notAuthenticated': 'Không xác thực được, thử lại',
  'invalidName': kInvalidName,
  'invalidCode': kInvalidCode,
  'invalidBoardType': 'Loại bàn không hợp lệ',
  'codeGenerationFailed': 'Không tạo được phòng, thử lại',
  'alreadyInRoom': kAlreadyInRoom,
  'roomNotFound': kRoomNotFound,
  'roomFull': kRoomFull,
  'roomFinished': kRoomFinished,
  'notAPlayer': 'Bạn không ở trong phòng này',
  'gameNotPlaying': 'Ván đã kết thúc',
  'gameNotFinished': 'Ván chưa kết thúc',
  'opponentLeft': kOpponentLeft,
  'notYourTurn': 'Chưa đến lượt bạn',
  'staleState': 'Bàn cờ đã thay đổi, đang tải lại',
  'outOfBounds': 'Ô nằm ngoài bàn',
  'cellOccupied': 'Ô đã có quân',
  'network': kNoNetwork,
  'sendFailed': kSendFailed,
  'serverUnavailable': 'Máy chủ không phản hồi',
  'leftByTimeout': kLeftByTimeout,
};

/// Mã máy chủ (online-rpc.md §3) → tên phần tử `AppErrorCode`.
const Map<String, String> kServerErrorCodes = {
  'NOT_AUTHENTICATED': 'notAuthenticated',
  'INVALID_NAME': 'invalidName',
  'INVALID_CODE': 'invalidCode',
  'INVALID_BOARD_TYPE': 'invalidBoardType',
  'CODE_GENERATION_FAILED': 'codeGenerationFailed',
  'ALREADY_IN_ROOM': 'alreadyInRoom',
  'ROOM_NOT_FOUND': 'roomNotFound',
  'ROOM_FULL': 'roomFull',
  'ROOM_FINISHED': 'roomFinished',
  'NOT_A_PLAYER': 'notAPlayer',
  'GAME_NOT_PLAYING': 'gameNotPlaying',
  'GAME_NOT_FINISHED': 'gameNotFinished',
  'OPPONENT_LEFT': 'opponentLeft',
  'NOT_YOUR_TURN': 'notYourTurn',
  'STALE_STATE': 'staleState',
  'OUT_OF_BOUNDS': 'outOfBounds',
  'CELL_OCCUPIED': 'cellOccupied',
};

// ---------------------------------------------------------------------------
// Test phía máy chủ (test/server/, tag `server`)
// ---------------------------------------------------------------------------
//
// Đọc `env.test.json` ở gốc repo (không commit, NFR-004), hoặc file chỉ ra bởi
// biến môi trường `TTT_ENV_FILE`. Khoá: `SUPABASE_URL`, `SUPABASE_ANON_KEY`,
// `SUPABASE_SERVICE_ROLE_KEY` (chỉ của project `ttt-test`). Project phải:
// bật Anonymous sign-ins; đã áp dụng `supabase/migrations/0001_init.sql` và
// `0002_cron.sql`; role `service_role` giữ quyền mặc định của Supabase trên
// bảng `public.*` (đọc/sửa `player_presence`, đọc `rooms`, `moves`) và được
// `execute` `cleanup_stale_rooms`.
