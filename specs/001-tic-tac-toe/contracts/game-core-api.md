# Contract: API công khai của các module Dart

> Cập nhật theo spec v1.2 (bản theo spec v1.1 ở `archive/plan-v1.1/contracts/game-core-api.md`). Bản theo spec v1.0 lưu ở `archive/plan-v1.0/contracts/game-core-api.md`.

> Hợp đồng giữa các module trong app, và là điểm bám cho test ở bước 7. Tên và hành vi dưới đây là cam kết; cách cài đặt bên trong là tự do. Kiểu dữ liệu xem `data-model.md` §1.
> Chữ ký viết dạng giả Dart để đọc dễ, không phải code cuối cùng.

## 1. `game_core` (Dart thuần, không import Flutter)

```dart
enum GameMode { vsAi, localTwoPlayer, online }         // khai báo ở đây để `sound` dùng được; `local_play` export lại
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
- Bàn vô hạn trống → `(0,0)` ở mọi mức (FR-007 AC8).
- Vô hạn, mức Dễ: khi người chơi có 4 quân liền, chặn với xác suất 0,5 lấy từ `random` (FR-007 AC3; test 200 lần có seed, nhận 35–65%).
- Vô hạn, mức Trung bình: "ba thoáng" = 3 quân cùng loại liền nhau (không tính ba gãy X·XX) và 2 ô ở 2 đầu đều trống (FR-007 AC4).
- Vô hạn, mức Khó: test tỉ lệ (FR-007 AC5) gọi với `AiLimits.depth(n)`; test thời gian (FR-007 AC6) gọi với `AiLimits.time(1000 ms)`. Giá trị `n` chốt ở bước 8, ghi trong test cấu hình chung `test/fixtures/ai_config.json`.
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
  void dispose();                    // rời ván: huỷ nước máy đang tính (FR-004 AC5)
}
```

- Sau nước của người chơi, nếu đến lượt máy: `inputLocked = true`, **gọi AI ngay** (qua Isolate) song song với độ trễ `Duration(milliseconds: 300 + random.nextInt(501))`, đặt quân lúc max(hết trễ, có nước), `inputLocked = false`. AI lỗi hoặc quá 1,5 s **tính từ lúc tới lượt máy** → nước dự phòng: 3×3 tính lại đúng mức đã chọn trên isolate chính, bàn vô hạn dùng mức Trung bình (plan §8.2). Hộp xác nhận Ván mới/rời ván đang mở thì giữ nước máy tới khi hộp đóng. Chi tiết đo được: `test/helpers/ui_hooks_p4.dart`.
- Đấu máy với `humanMark = o`: ngay khi ván bắt đầu máy đi trước theo cùng quy tắc trễ.
- **Huỷ nước máy (FR-004 AC5):** mỗi ván có số `gameToken` tăng dần. `newGame()` và `dispose()` tăng token / đánh dấu đã huỷ. Kết quả AI (và hẹn giờ trễ) trả về với token cũ thì bị bỏ: không đặt quân, không phát âm thanh. Isolate không cần dừng giữa chừng.
- **Không lưu ván offline (FR-004 AC6):** `LocalGameView` chỉ nằm trong bộ nhớ; không có khoá `shared_preferences` hay file nào cho ván. App mở lại luôn vào màn hình chính.
- Âm thanh: nước làm ván kết thúc → gọi `sound.playSequence([place, outcomeSound(...)])` một lần; nước thường → `sound.play(place)` (FR-012 AC9).

## 4. `settings`

```dart
abstract interface class SettingsRepository {
  Future<AppSettings> load();                         // lỗi → mặc định
  Future<void> save(AppSettings settings);
}
NameError? validateDisplayName(String raw);           // trim; null = hợp lệ
enum NameError { empty, tooLong }                     // tooLong: > 20 ký tự
int displayNameLength(String trimmed);                // số ký tự người đọc thấy (grapheme), qua `String.characters`
```

- `validateDisplayName`: cắt khoảng trắng 2 đầu (`trim()`), rỗng → `empty`, `displayNameLength > 20` → `tooLong` (FR-008 AC8). Một emoji (kể cả emoji ghép bằng ZWJ, có màu da, cờ) = 1 ký tự.
- `String.characters` đến từ `package:characters`, được `package:flutter/widgets.dart` export sẵn; không thêm dependency (plan §4).
- Tên lưu cho lần sau (FR-008 AC5). Đổi tên khi đang ở phòng chỉ áp dụng cho phòng tạo/vào sau (FR-015 AC3): `OnlineGameController` đọc tên **một lần** lúc gọi `createRoom`/`joinRoom`, không nghe thay đổi tên.

Khoá lưu: `data-model.md` §1.4. Thay đổi có hiệu lực ngay (provider phát giá trị mới), không cần khởi động lại.

## 5. `sound`

```dart
enum SoundEffect { place, win, lose, draw }
abstract interface class SoundPlayer {
  Future<void> play(SoundEffect effect);
  Future<void> playSequence(List<SoundEffect> effects);   // phát lần lượt, cái sau bắt đầu khi cái trước xong
}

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
| `vsAi`, `online` | người thắng != `mySide` (kể cả `resign`, `leave` do mình bấm) | `lose` |
| mọi chế độ | `Draw` | `draw` |

- Online, thắng vì đối thủ đầu hàng hoặc rời (bấm nút hay mất kết nối) vẫn đi qua bảng trên → `win` (FR-012 AC3).
- Online, **mình bị tính rời do mất kết nối** (`exitedByTimeout`): controller **không gọi** `outcomeSound`/`SoundPlayer`, chỉ hiện thông báo FR-010 AC8 (FR-012 AC4).
- Online, mình bấm "Rời phòng"/quay lại và xác nhận khi ván đang chơi: phát `lose` rồi mới về màn chính (FR-012 AC4).

- `SoundPlayer` thật (`AudioSoundPlayer`) đọc `soundOn` mỗi lần phát; `false` → không làm gì. Lỗi phát → nuốt lỗi, ghi log.
- iOS: `AudioContext` với category `ambient` (tôn trọng nút im lặng). Test kiểm tra cấu hình này qua getter `audioContextForPlatform()` (FR-012 AC6; phần nghe thật là kiểm tra tay, NFR-008).
- `playSequence([place, win])` (FR-012 AC9): `AudioSoundPlayer` chờ sự kiện phát xong của `place` (hoặc tối đa độ dài file + 50 ms) rồi mới phát âm kết quả; không phát chồng. Test dùng `SoundPlayer` giả ghi lại thứ tự và thời điểm bắt đầu/kết thúc.
- Độ dài file (FR-012 AC3–AC5: thắng/thua 1–2 s, hòa 0,8–1,2 s): test đọc thời lượng file trong `assets/sounds/` (định dạng WAV PCM để đọc được độ dài từ header bằng Dart thuần, không cần thư viện).
- Không có API rung (FR-012 AC7).
- Controller chỉ gọi `place` cho nước `Accepted` (kể cả nước của máy và nước đối thủ online), không gọi cho `Rejected`.

## 6. `online` (phía app)

```dart
abstract interface class OnlineRepository {
  Future<void> ensureSignedIn();                              // signInAnonymously nếu chưa có session
  Future<RoomSnapshot> createRoom(BoardType type, String name);
  Future<RoomSnapshot> joinRoom(String code, String name);   // không có vào lại phòng (spec v1.1)
  Future<RoomSnapshot> makeMove(String roomId, Cell cell, int expectedSeq);
  Future<RoomSnapshot> resign(String roomId);
  Future<RoomSnapshot> requestRematch(String roomId);
  Future<void> leaveRoom(String roomId);
  Future<PresenceState> heartbeat(String roomId);             // realtime.md §3.3
  Future<RoomSnapshot> fetchRoom(String roomId);
  Future<List<Move>> fetchMoves(String roomId, int gameNo);
  Stream<RoomSnapshot> watchRoom(String roomId);              // UPDATE trên rooms
  Future<void> closeRoomChannel(String roomId);               // khi xuống nền / rời màn
  Future<bool> hasNetwork();
}
String normalizeRoomCode(String raw);   // upper-case, bỏ dấu cách và '-'; KHÔNG bỏ ký tự khác
bool isValidRoomCode(String code);      // ^[A-HJ-NP-Z2-9]{6}$ sau khi chuẩn hoá

class OnlineGameController {           // Riverpod Notifier<OnlineGameView>
  OnlineGameController({required OnlineRepository repo, required SoundPlayer sound,
                        Duration heartbeatEvery = const Duration(seconds: 4)});
  void onAppLifecycle(AppLifecycleState state);   // nền → dừng heartbeat, đóng kênh; foreground → heartbeat ngay, tải lại, mở kênh
  void tapCell(Cell cell);
  Future<void> resign();                          // sau khi UI xác nhận
  Future<void> requestRematch();
  Future<void> leave();                           // nút Rời phòng / quay lại có xác nhận
}
```

- `normalizeRoomCode("k7m-2qx")` → `"K7M2QX"`; `normalizeRoomCode("K7M2Q!")` → `"K7M2Q!"` (rồi `isValidRoomCode` = false → "Mã phòng không hợp lệ") (FR-008 AC6).

- Mọi lỗi của repository được ném ra dưới dạng `AppError` với mã ở `online-rpc.md` §3.
- `OnlineGameController` dùng `OnlineRepository` (tiêm qua Riverpod) nên test được bằng bản giả (mocktail).
- Kiểm tra ở client trước khi gọi mạng: `validateDisplayName`, `isValidRoomCode`, `hasNetwork` (FR-008 AC6–AC8).
- Heartbeat mỗi `heartbeatEvery` khi foreground; kết quả cập nhật `OnlineGameView.opponentOnline` (FR-010 AC1). `heartbeat` ném `AppError(notAPlayer | roomNotFound)` khi mình chưa gọi `leave()` → `lastError = AppError(leftByTimeout)`, view chuyển `exitedByTimeout = true`, UI hiện thông báo rồi về màn chính (FR-010 AC8). Lỗi mạng của heartbeat thì bỏ qua, thử lại ở chu kỳ sau (không có thông báo mới).
- Mở màn Cài đặt từ màn ván không gọi `onAppLifecycle` và không dừng heartbeat (FR-015 AC2).
- Không tự gửi lại nước thất bại (FR-009 AC5). Nếu sau đó sự kiện realtime cho thấy server đã nhận nước đó, bàn vẽ theo server.
- Đặt quân lạc quan: thêm `pendingMove` ngay; `makeMove` lỗi → xoá `pendingMove`, `lastError = AppError(sendFailed)` (FR-009 AC5).

## 7. `app`

```dart
const List<DeviceOrientation> kSupportedOrientations = [DeviceOrientation.portraitUp];
```

- `main()` gọi `SystemChrome.setPreferredOrientations(kSupportedOrientations)` trước `runApp` (NFR-009). Cấu hình nền tảng cũng khoá dọc: `AndroidManifest.xml` có `android:screenOrientation="portrait"` ở activity chính; `ios/Runner/Info.plist` chỉ có `UIInterfaceOrientationPortrait` trong `UISupportedInterfaceOrientations` và `UISupportedInterfaceOrientations~ipad`, và `UIRequiresFullScreen = true` (iPad mới tôn trọng khoá xoay).
- Máy tính bảng dùng cùng bố cục với điện thoại, không có layout riêng.
- Test: widget test kiểm tra lời gọi `SystemChrome.setPreferredOrientations` qua kênh nền tảng giả; unit test đọc 2 file cấu hình trên dạng văn bản.

## Lịch sử thay đổi

| Ngày | Thay đổi | Lý do |
|---|---|---|
| 2026-12-08 | Bản đầu (theo spec v1.0) | Bước 3 lần 1 |
| 2026-12-08 | AI: (0,0) chốt, cách đo Dễ/Trung bình/Khó; `LocalGameController.dispose` + `gameToken` huỷ nước máy; không lưu ván offline; `SoundPlayer.playSequence`; độ dài file đọc từ WAV; `displayNameLength` theo grapheme; `normalizeRoomCode` chỉ bỏ dấu cách và `-`; `OnlineRepository`: bỏ `watchOpponentOnline` (Presence), `heartbeat` trả `PresenceState`, thêm `fetchRoom`, `closeRoomChannel`, `joinRoom` không vào lại; thêm `OnlineGameController` (vòng đời app, heartbeat); mục 7 `app` khoá màn dọc | Spec v1.1: FR-004 AC5–AC6, FR-007 AC3–AC6, AC8, FR-008 AC6, AC8, FR-010, FR-012 AC9, FR-015 AC3, NFR-009 |
| 2026-12-08 | Spec v1.2: ghi rõ âm thanh khi thắng/thua do rời phòng, không phát âm khi bị tính rời do mất kết nối; độ dài âm hòa 0,8–1,2 s lấy từ spec. Không đổi API | Spec v1.2: FR-012 AC3–AC5 (D4, D8, E4) |
| 2026-12-10 | §1: `GameMode` chuyển vào `game_core` (`local_play` export lại, tên và giá trị không đổi) | Converge phase 2: `outcomeSound` của `sound` cần `GameMode`, plan §3.1 không cho `sound` phụ thuộc `local_play` |
| 2026-12-10 | §3: gọi AI ngay khi tới lượt máy, đặt quân lúc max(trễ, tính xong); mốc 1,5 s tính từ lúc tới lượt; dự phòng 3×3 = đúng mức đã chọn; hộp xác nhận mở thì máy chờ | Mon chốt ở `P4-B7` (FR-007 AC6 ≤ 1,5 s; converge phase 3 mục 3) |
