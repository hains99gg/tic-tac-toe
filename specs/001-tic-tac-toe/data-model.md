---
feature: 001-tic-tac-toe
spec_version: spec.md v1.2 (approved bởi Mon, 2026-12-08)
plan: plan.md (approved 2026-12-08, đồng bộ spec v1.2)
status: approved
---

# Data model: App Tic-tac-toe

> Bản theo spec v1.1 lưu ở `archive/plan-v1.1/data-model.md`; bản theo spec v1.0 ở `archive/plan-v1.0/data-model.md`.

Hai phần: (1) mô hình trong app, Dart, dùng chung cho mọi chế độ; (2) mô hình trên server, PostgreSQL (Supabase), chỉ cho chế độ online. Không có lịch sử ván hay tỉ số ở bất kỳ đâu (FR-004 AC4).

## 1. Trong app (Dart)

### 1.1 Kiểu cơ bản (`game_core`, Dart thuần)

| Kiểu | Định nghĩa | Ghi chú |
|---|---|---|
| `Mark` | enum `x`, `o`; `Mark.other` | X luôn đi trước |
| `Cell` | record `({int x, int y})` | 3×3: `0 ≤ x, y ≤ 2`, `(0,0)` góc trên trái, `x` theo cột, `y` theo hàng. Vô hạn: `−10000 ≤ x, y ≤ 10000`, `(0,0)` là ô gốc, `y` tăng xuống dưới |
| `BoardType` | enum `classic3x3` (`winLength = 3`), `infinite` (`winLength = 5`) | Tên chuỗi `classic3x3` / `infinite` dùng chung với server |
| `Move` | `({Cell cell, Mark mark})` | Thứ tự trong `GameState.moves` là thứ tự đi |
| `GameResult` | sealed: `Ongoing`, `Win(Mark winner, List<Cell> line, EndReason reason)`, `Draw` | `line` rỗng khi thắng do đầu hàng/rời phòng |
| `EndReason` | enum `line`, `resign`, `leave` | `resign`, `leave` chỉ có ở online |
| `MoveRejection` | enum `occupied`, `gameOver`, `outOfBounds`, `notYourTurn` | Kết quả khi nước đi không hợp lệ; trạng thái giữ nguyên |

### 1.2 `GameState` (bất biến)

| Trường | Kiểu | Bất biến |
|---|---|---|
| `boardType` | `BoardType` | không đổi trong ván |
| `cells` | `Map<Cell, Mark>` (không sửa được) | mỗi ô tối đa 1 quân |
| `moves` | `List<Move>` | `moves.length == cells.length` |
| `turn` | `Mark` | ván mới = `x`; luân phiên sau mỗi nước hợp lệ |
| `result` | `GameResult` | ≠ `Ongoing` thì không nhận thêm nước |
| `lastMove` | `Move?` | dùng cho nút "Về nước cuối" (FR-003 AC7) |

Quy tắc kết thúc:
- **Thắng:** sau mỗi nước, đếm quân cùng loại liên tiếp qua nước vừa đặt theo 4 hướng (ngang, dọc, 2 chéo). Tổng ≥ `winLength` → `Win`. `line` là toàn bộ dãy liên tiếp đó (có thể 6+ quân ở bàn vô hạn, FR-003 AC3).
- **Hòa:** chỉ ở 3×3, khi 9 ô đầy và không thắng. Bàn vô hạn không bao giờ hòa.
- Thứ tự kiểm tra khi đặt: `gameOver` → `outOfBounds` → `occupied` → (online) `notYourTurn`.

### 1.3 Cấu hình ván offline (`local_play`)

| Kiểu | Trường | Mặc định |
|---|---|---|
| `GameMode` | enum `vsAi`, `localTwoPlayer`, `online`. Khai báo ở `game_core` (để `sound` dùng cho `outcomeSound` mà không phụ thuộc `local_play`), `local_play` export lại | — |
| `Difficulty` | enum `easy`, `medium`, `hard`. Khai báo ở `ai` (để `createAi` dùng mà `ai` không phụ thuộc `local_play`), `local_play` export lại | `medium` (FR-006 AC1) |
| `LocalGameConfig` | `mode`, `boardType`, `difficulty` (chỉ `vsAi`), `humanMark` (chỉ `vsAi`; `x` = người đi trước) | `humanMark = x` |
| `LocalGameView` | `GameState state`, `bool inputLocked` (máy đang nghĩ), `bool aiThinking` | — |

### 1.4 Cài đặt (`settings`)

| Trường | Kiểu | Mặc định | Khoá `shared_preferences` | Hợp lệ |
|---|---|---|---|---|
| `soundOn` | `bool` | `true` | `settings.sound_on` | — |
| `themePreference` | enum `system`, `light`, `dark` | `system` | `settings.theme` (chuỗi `system`/`light`/`dark`) | giá trị lạ → `system` |
| `displayName` | `String` | `''` | `settings.display_name` | sau `trim()`: 1–20 ký tự **người đọc thấy** (grapheme, một emoji = 1) (FR-008 AC8) |

Đọc lỗi hoặc giá trị sai kiểu → dùng mặc định, không làm app lỗi.

Không có khoá nào lưu ván offline hay phòng online đang chơi (FR-004 AC6, FR-010 AC8): tắt app rồi mở lại luôn vào màn hình chính.

### 1.5 Online phía app (`online`)

| Kiểu | Trường chính |
|---|---|
| `RoomRole` | enum `host`, `guest` |
| `RoomStatus` | enum `waiting`, `playing`, `finished` |
| `RoomSnapshot` | `roomId`, `code`, `boardType` (hiện trên màn ván cho cả 2 người, FR-001 AC2), `status`, `myRole`, `myMark` (Mark?), `myName`, `opponentName` (String?), `opponentInRoom` (đối thủ còn trong phòng; `false` → "Đối thủ đã rời phòng", ẩn "Chơi lại", FR-011 AC4), `gameNo`, `nextTurn`, `moveCount`, `lastMove`, `result` (`X`/`O`/`draw`/null), `endReason`, `winLine`, `rematchByMe`, `rematchByOpponent` |
| `PresenceState` | `status`, `gameNo`, `moveCount`, `opponentInRoom`, `opponentOnline` — kết quả `heartbeat` (`contracts/realtime.md` §3.3) |
| `OnlineGameView` | `RoomSnapshot room`, `GameState board` (dựng lại từ `moves` của `gameNo` hiện tại), `bool opponentOnline` (từ `heartbeat` gần nhất; `false` → "Đối thủ đang offline", FR-010 AC1), `bool inBackground`, `bool exitedByTimeout` (FR-010 AC8), `Move? pendingMove` (đặt lạc quan, chờ server), `AppError? lastError` |
| `AppError` | mã lỗi (bảng ở `contracts/online-rpc.md` §3) + thông điệp tiếng Việt |

`RoomSnapshot` được dựng từ JSON `room_state` mà mọi RPC trả về và mỗi sự kiện realtime mang theo (`contracts/online-rpc.md` §2).

## 2. Trên server (PostgreSQL, Supabase)

### 2.1 Bảng `rooms`

| Cột | Kiểu | Ràng buộc / mặc định | Ý nghĩa |
|---|---|---|---|
| `id` | `uuid` | PK, `gen_random_uuid()` | |
| `code` | `text` | `unique`, `not null`, `check (code ~ '^[A-HJ-NP-Z2-9]{6}$')` | 6 ký tự, bỏ `0 O 1 I` |
| `board_type` | `text` | `not null`, `in ('classic3x3','infinite')` | |
| `status` | `text` | `not null`, mặc định `'waiting'`, `in ('waiting','playing','finished')` | |
| `host_id` | `uuid` | null được (chủ phòng đã rời) | `auth.uid()` người tạo |
| `host_name` | `text` | `char_length` 1–20 | |
| `guest_id` | `uuid` | null được; `<> host_id` | |
| `guest_name` | `text` | `char_length` 1–20 hoặc null | |
| `x_player` | `uuid` | `not null` | ai cầm X ở ván hiện tại (ván 1 = `host_id`) |
| `game_no` | `int` | `not null`, mặc định 1 | tăng 1 mỗi lần chơi lại |
| `next_turn` | `text` | `in ('X','O')`, mặc định `'X'` | |
| `move_count` | `int` | `not null`, mặc định 0 | số nước của ván hiện tại |
| `last_move` | `jsonb` | null được | `{"seq":n,"x":..,"y":..,"mark":"X"}` |
| `result` | `text` | `in ('X','O','draw')` hoặc null | null khi chưa xong |
| `end_reason` | `text` | `in ('line','draw','resign','leave')` hoặc null | |
| `win_line` | `jsonb` | null được | `[[x,y],...]` |
| `rematch_host` | `bool` | mặc định `false` | |
| `rematch_guest` | `bool` | mặc định `false` | |
| `created_at`, `updated_at` | `timestamptz` | mặc định `now()` | |

Ràng buộc bảng: `check (host_id is not null or guest_id is not null)` (phòng không còn ai phải bị xoá, không tồn tại ở trạng thái trống).

Index: `unique(code)`; `(host_id)`, `(guest_id)` cho RLS.

v1.1: bỏ 2 cột `host_seen_at`, `guest_seen_at` (chuyển sang `player_presence`, §2.3) để heartbeat không sửa dòng `rooms` và không sinh sự kiện realtime.

### 2.2 Bảng `moves`

| Cột | Kiểu | Ràng buộc |
|---|---|---|
| `room_id` | `uuid` | FK → `rooms.id` `on delete cascade` |
| `game_no` | `int` | `not null` |
| `seq` | `int` | `not null`, ≥ 1 |
| `x`, `y` | `int` | `not null`, `between -10000 and 10000` |
| `mark` | `text` | `in ('X','O')` |
| `created_at` | `timestamptz` | mặc định `now()` |

Khoá chính `(room_id, game_no, seq)`; `unique (room_id, game_no, x, y)` (một ô một quân, cũng là index cho việc đếm thắng). Khi chơi lại, các nước của ván cũ bị xoá (không lưu lịch sử).

### 2.3 Bảng `player_presence` (mới ở v1.1, ADR-0007)

| Cột | Kiểu | Ràng buộc | Ý nghĩa |
|---|---|---|---|
| `user_id` | `uuid` | **PK** | mỗi người chơi ở tối đa 1 phòng (FR-008 AC9) — khoá chính bảo đảm ngay cả khi gọi đồng thời |
| `room_id` | `uuid` | `not null`, FK → `rooms.id` `on delete cascade` | |
| `last_seen_at` | `timestamptz` | `not null`, mặc định `now()` | lần liên lạc thành công cuối (mọi RPC của người này), theo đồng hồ server |

Index: `(room_id)`; `(last_seen_at)` cho `cleanup_stale_rooms`.

Bất biến: có dòng `player_presence(u, r)` ⇔ `u` là `host_id` hoặc `guest_id` của phòng `r`. Mọi thêm/gỡ người chơi (`create_room`, `join_room`, `remove_player`) sửa cả 2 trong cùng transaction.

Không nằm trong publication realtime. Client không đọc trực tiếp (không có policy `select`); trạng thái online của đối thủ chỉ đi qua `heartbeat`.

Hằng số dùng chung (hàm SQL `immutable`, đổi được bằng migration): `T_off = 9 s`, `T_leave = 64 s` (`contracts/realtime.md` §3.1).

### 2.4 Quy tắc hợp lệ trên server (NFR-007)

| Input | Quy tắc | Mã lỗi |
|---|---|---|
| Người gọi | `auth.uid()` không null | `NOT_AUTHENTICATED` |
| Tên hiển thị | bỏ khoảng trắng 2 đầu (`regexp_replace(p_name, '^\s+|\s+$', '', 'g')`), rồi `display_name_length` trong 1–20. `display_name_length` đếm gần đúng grapheme: gộp mỗi cặp ký tự cờ (U+1F1E6–1F1FF) thành 1, bỏ dấu tổ hợp U+0300–036F, ZWJ U+200D, bộ chọn biến thể U+FE00–FE0F, màu da U+1F3FB–1F3FF, ký tự thẻ U+E0020–E007F, ký tự kế sau ZWJ; rồi `char_length`. Khớp Dart trên mọi ca trong `input_cases.json` | `INVALID_NAME` |
| Mã phòng | `upper(p_code)`, bỏ dấu cách và `-`, rồi khớp `^[A-HJ-NP-Z2-9]{6}$` (ký tự khác không bị bỏ mà làm mã sai) | `INVALID_CODE` |
| Một phòng mỗi người | người gọi chưa có dòng `player_presence` (sau khi hết hạn lười) | `ALREADY_IN_ROOM` |
| Loại bàn | `classic3x3` hoặc `infinite` | `INVALID_BOARD_TYPE` |
| Toạ độ | 3×3: `0..2`; vô hạn: `-10000..10000` | `OUT_OF_BOUNDS` |
| Quyền | người gọi là `host_id` hoặc `guest_id` của phòng | `NOT_A_PLAYER` |

### 2.5 Trạng thái phòng

```mermaid
stateDiagram-v2
  [*] --> waiting: create_room
  waiting --> playing: join_room (khách)
  waiting --> [*]: chủ phòng leave_room hoặc im > 64 s (xoá)
  playing --> finished: make_move thắng hoặc hòa / resign / 1 người leave_room hoặc im > 64 s
  finished --> playing: request_rematch của cả 2 (game_no + 1)
  finished --> [*]: người cuối rời (leave_room hoặc im > 64 s) (xoá)
  playing --> [*]: cả 2 cùng im > 64 s ở cùng lần đánh giá (xoá, không ghi kết quả)
```

**Ai cầm X (đi trước):**
- Ván 1: `x_player = host_id` (FR-008 AC4).
- Chơi lại (FR-011): nếu `result = 'draw'` → người cầm O ván trước cầm X; nếu có người thắng (kể cả do `resign`/`leave`) → **người thua** cầm X. Hệ quả: X thắng → đổi bên; O thắng → giữ nguyên; hòa → đổi bên.

**Rời phòng** (`remove_player`, dùng chung cho `leave_room` và hết hạn 64 s): người rời bị gỡ khỏi `host_id`/`guest_id` và `player_presence`. Đang `playing` → `status = finished`, `result` = quân của đối thủ, `end_reason = 'leave'`. Không còn ai → xoá phòng (và `moves`, `player_presence` theo cascade) trong cùng transaction. Không có vào lại phòng: người đã bị gỡ gọi `join_room` cùng mã sẽ nhận `ROOM_FINISHED` (nếu đối thủ còn ở phòng đã kết thúc) hoặc `ROOM_NOT_FOUND`.

### 2.6 Quyền (RLS)

| Bảng | `select` | `insert` / `update` / `delete` |
|---|---|---|
| `rooms` | `auth.uid() in (host_id, guest_id)` | không có policy → bị chặn; chỉ hàm `security definer` ghi |
| `moves` | có phòng tương ứng mà `auth.uid()` là người chơi | như trên |
| `player_presence` | không có policy → client không đọc được | như trên |

Hàm RPC: `security definer`, `set search_path = ''`; `revoke execute ... from public, anon`; `grant execute ... to authenticated` (người dùng ẩn danh của Supabase có role `authenticated`). `cleanup_stale_rooms` và các hàm nội bộ (`expire_stale_players`, `remove_player`, …) không cấp quyền cho client; chỉ `pg_cron` và test server (qua role `service_role` của project test) gọi được. Test server cũng dùng `service_role` để lùi `player_presence.last_seen_at`.

### 2.7 Dữ liệu cá nhân

Chỉ lưu tên hiển thị do người chơi nhập và UUID ẩn danh; bị xoá cùng phòng. Không lưu email, thiết bị hay vị trí.

## Lịch sử thay đổi

| Ngày | Thay đổi | Lý do |
|---|---|---|
| 2026-12-08 | Bản đầu (theo spec v1.0), Mon (Tech lead) duyệt cùng plan | Bước 3 lần 1 |
| 2026-12-08 | Thêm bảng `player_presence` (§2.3), bỏ `host_seen_at`/`guest_seen_at` khỏi `rooms`; thêm `PresenceState`, `opponentInRoom`, `exitedByTimeout`; tên đếm theo grapheme (client) và gần đúng grapheme (server); chuẩn hoá mã chỉ bỏ dấu cách và `-`; `ALREADY_IN_ROOM`; trạng thái phòng theo ngưỡng 64 s; không lưu ván/phòng trên máy; đánh số lại §2.4–2.7 | Spec v1.1: FR-004 AC6, FR-008 AC6, AC8, AC9, FR-010 AC1, AC5–AC8, FR-011 AC4 |
| 2026-12-08 | Đối chiếu spec v1.2: không đổi bảng, cột hay quy tắc. Đếm tên gần đúng ở server (§2.4) và ngưỡng 64 s nay đúng chữ spec | Spec v1.2: FR-008 AC8 (D3), FR-010 AC6 (D2) |
| 2026-12-10 | §1.3: `GameMode` khai báo ở `game_core` (`local_play` export lại). Không đổi trường hay giá trị | Converge phase 2: `sound` cần `GameMode` nhưng không được phụ thuộc `local_play` (plan §3.1) |
| 2026-12-10 | §1.3: `Difficulty` khai báo ở `ai` (`local_play` export lại). Không đổi giá trị hay mặc định | Converge phase 3: `ai` không được phụ thuộc `local_play` (plan §3.1), khớp `test/helpers/ui_hooks_p3.dart` |
