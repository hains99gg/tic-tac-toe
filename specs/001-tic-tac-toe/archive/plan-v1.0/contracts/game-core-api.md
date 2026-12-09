# Contract: API công khai của các module Dart

> Hợp đồng giữa các module trong app, và là điểm bám cho test ở bước 7. Tên và hành vi dưới đây là cam kết; cách cài đặt bên trong là tự do. Kiểu dữ liệu xem `data-model.md` §1.
> Chữ ký viết dạng giả Dart để đọc dễ, không phải code cuối cùng.

## 1. `game_core` (Dart thuần, không import Flutter)

```dart
GameState GameState.initial(BoardType type);           // turn = Mark.x, cells rỗng, result = Ongoing
MoveOutcome GameState.play(Cell cell);                 // không đổi state gốc
sealed MoveOutcome = Accepted(GameState next) | Rejected(MoveRejection reason);

bool isInBounds(BoardType type, Cell cell);
List<Cell>? findWinLine(Map<Cell, Mark> cells, Cell last, int winLength); // null nếu chưa thắng
GameState replay(BoardType type, List<Move> moves);    // dựng lại ván từ danh sách nước (online, test)
```

Cam kết hành vi:
- `play` trên ô đã có quân → `Rejected(occupied)`; ván đã xong → `Rejected(gameOver)`; ngoài biên → `Rejected(outOfBounds)`. Khi `Rejected` thì không có gì thay đổi.
- Không có API đi lại (undo) (FR-002 AC6).
- `findWinLine` trả về **toàn bộ** dãy liên tiếp đi qua `last` khi độ dài ≥ `winLength`.

## 2. `ai` (Dart thuần)

```dart
abstract interface class AiPlayer { Cell chooseMove(GameState state); }

AiPlayer createAi(BoardType type, Difficulty level, {
  required Random random,                 // tiêm vào để test lặp lại được
  AiLimits limits = const AiLimits.time(Duration(milliseconds: 1000)),
});
class AiLimits { const AiLimits.time(Duration budget); const AiLimits.depth(int plies); }
```

Cam kết hành vi:
- Luôn trả về ô hợp lệ (trống, trong biên) khi `state.result is Ongoing`; gọi khi ván đã xong là lỗi lập trình (throw `StateError`).
- 3×3: đúng FR-006 AC2–AC4. Vô hạn: đúng FR-007 AC2–AC5.
- Bàn vô hạn trống → `(0,0)` (plan mục 9, điểm 1, chờ xác nhận).
- Với `AiLimits.time(b)`, `chooseMove` trả về trong `b` + 100 ms.
- Cùng `state`, cùng seed `random`, cùng `AiLimits.depth` → cùng kết quả.

## 3. `local_play`

```dart
class LocalGameController {          // Riverpod Notifier<LocalGameView>
  LocalGameController(LocalGameConfig config, {
    required SoundPlayer sound,
    required AiPlayer? ai,
    required Random random,          // độ trễ máy 0,3–0,8 s lấy từ đây
  });
  void tapCell(Cell cell);           // bỏ qua khi inputLocked
  void newGame();                    // UI hỏi xác nhận nếu ván đang dở (FR-004 AC3)
}
```

- Sau nước của người chơi, nếu đến lượt máy: `inputLocked = true`, chờ `Duration(milliseconds: 300 + random.nextInt(501))`, gọi AI (qua `compute`), đặt quân, `inputLocked = false`.
- Đấu máy với `humanMark = o`: ngay khi ván bắt đầu máy đi trước theo cùng quy tắc trễ.

## 4. `settings`

```dart
abstract interface class SettingsRepository {
  Future<AppSettings> load();                         // lỗi → mặc định
  Future<void> save(AppSettings settings);
}
NameError? validateDisplayName(String raw);           // trim; null = hợp lệ
enum NameError { empty, tooLong }                     // tooLong: > 20 ký tự
```

Khoá lưu: `data-model.md` §1.4. Thay đổi có hiệu lực ngay (provider phát giá trị mới), không cần khởi động lại.

## 5. `sound`

```dart
enum SoundEffect { place, win, lose, draw }
abstract interface class SoundPlayer { Future<void> play(SoundEffect effect); }

SoundEffect outcomeSound({
  required GameResult result,       // Win hoặc Draw
  required GameMode mode,
  Mark? mySide,                     // null khi localTwoPlayer
});
```

Bảng `outcomeSound` (FR-012 AC3–AC5):

| `mode` | Kết quả | Âm thanh |
|---|---|---|
| `localTwoPlayer` | có người thắng | `win` |
| `vsAi`, `online` | người thắng == `mySide` | `win` |
| `vsAi`, `online` | người thắng != `mySide` (kể cả `resign`, `leave`) | `lose` |
| mọi chế độ | `Draw` | `draw` |

- `SoundPlayer` thật (`AudioSoundPlayer`) đọc `soundOn` mỗi lần phát; `false` → không làm gì. Lỗi phát → nuốt lỗi, ghi log.
- iOS: `AudioContext` với category `ambient` (tôn trọng nút im lặng). Test kiểm tra cấu hình này qua getter `audioContextForPlatform()`.
- Controller chỉ gọi `place` cho nước `Accepted` (kể cả nước của máy và nước đối thủ online), không gọi cho `Rejected`.

## 6. `online` (phía app)

```dart
abstract interface class OnlineRepository {
  Future<void> ensureSignedIn();                              // signInAnonymously nếu chưa có session
  Future<RoomSnapshot> createRoom(BoardType type, String name);
  Future<RoomSnapshot> joinRoom(String code, String name);   // cũng dùng để vào lại phòng
  Future<RoomSnapshot> makeMove(String roomId, Cell cell, int expectedSeq);
  Future<RoomSnapshot> resign(String roomId);
  Future<RoomSnapshot> requestRematch(String roomId);
  Future<void> leaveRoom(String roomId);
  Future<void> heartbeat(String roomId);
  Future<List<Move>> fetchMoves(String roomId, int gameNo);
  Stream<RoomSnapshot> watchRoom(String roomId);              // UPDATE trên rooms
  Stream<bool> watchOpponentOnline(String roomId);            // Presence
  Future<bool> hasNetwork();
}
String normalizeRoomCode(String raw);   // upper-case, bỏ ký tự không phải chữ/số
bool isValidRoomCode(String code);      // ^[A-HJ-NP-Z2-9]{6}$
```

- Mọi lỗi của repository được ném ra dưới dạng `AppError` với mã ở `online-rpc.md` §3.
- `OnlineGameController` dùng `OnlineRepository` (tiêm qua Riverpod) nên test được bằng bản giả (mocktail).
- Kiểm tra ở client trước khi gọi mạng: `validateDisplayName`, `isValidRoomCode`, `hasNetwork` (FR-008 AC6–AC8).
- Đặt quân lạc quan: thêm `pendingMove` ngay; `makeMove` lỗi → xoá `pendingMove`, `lastError = AppError(sendFailed)` (FR-009 AC5).
