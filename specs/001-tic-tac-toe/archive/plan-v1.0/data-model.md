---
feature: 001-tic-tac-toe
spec_version: spec.md v1.0
plan: plan.md (approved 2026-12-08)
status: approved
---

# Data model: App Tic-tac-toe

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
| `GameMode` | enum `vsAi`, `localTwoPlayer`, `online` | — |
| `Difficulty` | enum `easy`, `medium`, `hard` | `medium` (FR-006 AC1) |
| `LocalGameConfig` | `mode`, `boardType`, `difficulty` (chỉ `vsAi`), `humanMark` (chỉ `vsAi`; `x` = người đi trước) | `humanMark = x` |
| `LocalGameView` | `GameState state`, `bool inputLocked` (máy đang nghĩ), `bool aiThinking` | — |

### 1.4 Cài đặt (`settings`)

| Trường | Kiểu | Mặc định | Khoá `shared_preferences` | Hợp lệ |
|---|---|---|---|---|
| `soundOn` | `bool` | `true` | `settings.sound_on` | — |
| `themePreference` | enum `system`, `light`, `dark` | `system` | `settings.theme` (chuỗi `system`/`light`/`dark`) | giá trị lạ → `system` |
| `displayName` | `String` | `''` | `settings.display_name` | sau `trim()`: 1–20 ký tự (FR-008 AC8) |

Đọc lỗi hoặc giá trị sai kiểu → dùng mặc định, không làm app lỗi.

### 1.5 Online phía app (`online`)

| Kiểu | Trường chính |
|---|---|
| `RoomRole` | enum `host`, `guest` |
| `RoomStatus` | enum `waiting`, `playing`, `finished` |
| `RoomSnapshot` | `roomId`, `code`, `boardType`, `status`, `myRole`, `myMark` (Mark?), `myName`, `opponentName` (String?), `opponentPresent` (đối thủ còn trong phòng), `gameNo`, `nextTurn`, `moveCount`, `lastMove`, `result` (`X`/`O`/`draw`/null), `endReason`, `winLine`, `rematchByMe`, `rematchByOpponent` |
| `OnlineGameView` | `RoomSnapshot room`, `GameState board` (dựng lại từ `moves` của `gameNo` hiện tại), `bool opponentOnline` (Presence), `Move? pendingMove` (đặt lạc quan, chờ server), `AppError? lastError` |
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
| `host_seen_at` | `timestamptz` | mặc định `now()` | nhịp heartbeat của chủ phòng |
| `guest_seen_at` | `timestamptz` | null được | nhịp heartbeat của khách |
| `created_at`, `updated_at` | `timestamptz` | mặc định `now()` | |

Ràng buộc bảng: `check (host_id is not null or guest_id is not null)` (phòng không còn ai phải bị xoá, không tồn tại ở trạng thái trống).

Index: `unique(code)`; `(host_id)`, `(guest_id)` cho RLS.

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

### 2.3 Quy tắc hợp lệ trên server (NFR-007)

| Input | Quy tắc | Mã lỗi |
|---|---|---|
| Người gọi | `auth.uid()` không null | `NOT_AUTHENTICATED` |
| Tên hiển thị | `trim` xong 1–20 ký tự | `INVALID_NAME` |
| Mã phòng | `upper(trim(code))` khớp `^[A-HJ-NP-Z2-9]{6}$` | `INVALID_CODE` |
| Loại bàn | `classic3x3` hoặc `infinite` | `INVALID_BOARD_TYPE` |
| Toạ độ | 3×3: `0..2`; vô hạn: `-10000..10000` | `OUT_OF_BOUNDS` |
| Quyền | người gọi là `host_id` hoặc `guest_id` của phòng | `NOT_A_PLAYER` |

### 2.4 Trạng thái phòng

```mermaid
stateDiagram-v2
  [*] --> waiting: create_room
  waiting --> playing: join_room (khách)
  waiting --> [*]: leave_room của chủ phòng / dọn phòng (xoá)
  playing --> finished: make_move thắng hoặc hòa / resign / leave_room
  finished --> playing: request_rematch của cả 2 (game_no + 1)
  finished --> [*]: người cuối rời / dọn phòng (xoá)
  playing --> [*]: dọn phòng khi cả 2 im > 90 s (xoá)
```

**Ai cầm X (đi trước):**
- Ván 1: `x_player = host_id` (FR-008 AC4).
- Chơi lại (FR-011): nếu `result = 'draw'` → người cầm O ván trước cầm X; nếu có người thắng (kể cả do `resign`/`leave`) → **người thua** cầm X. Hệ quả: X thắng → đổi bên; O thắng → giữ nguyên; hòa → đổi bên.

**Rời phòng:** người rời bị gỡ khỏi `host_id`/`guest_id`. Đang `playing` → `status = finished`, `result` = quân của đối thủ, `end_reason = 'leave'`. Không còn ai → xoá phòng (và `moves` theo cascade) trong cùng transaction.

### 2.5 Quyền (RLS)

| Bảng | `select` | `insert` / `update` / `delete` |
|---|---|---|
| `rooms` | `auth.uid() in (host_id, guest_id)` | không có policy → bị chặn; chỉ hàm `security definer` ghi |
| `moves` | có phòng tương ứng mà `auth.uid()` là người chơi | như trên |

Hàm RPC: `security definer`, `set search_path = ''`; `revoke execute ... from public, anon`; `grant execute ... to authenticated` (người dùng ẩn danh của Supabase có role `authenticated`). `cleanup_stale_rooms` không cấp quyền cho client; chỉ `pg_cron` và test server (qua role `service_role` của project test) gọi được.

### 2.6 Dữ liệu cá nhân

Chỉ lưu tên hiển thị do người chơi nhập và UUID ẩn danh; bị xoá cùng phòng. Không lưu email, thiết bị hay vị trí.
