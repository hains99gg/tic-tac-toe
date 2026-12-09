# Contract: RPC online (Supabase / PostgreSQL)

> Client gọi bằng `supabase.rpc('<tên>', params: {...})`. Mọi hàm: `security definer`, `set search_path = ''`, chỉ role `authenticated` được `execute`. Client **không** có quyền ghi trực tiếp vào bảng (RLS, `data-model.md` §2.5).
> Mỗi hàm chạy trong 1 transaction và khoá dòng `rooms` liên quan bằng `select ... for update` trước khi kiểm tra.

## 1. Danh sách hàm

| Hàm | Tham số | Trả về | Yêu cầu |
|---|---|---|---|
| `create_room` | `p_board_type text`, `p_name text` | `room_state` | FR-008 AC1, AC4–AC6, AC8 |
| `join_room` | `p_code text`, `p_name text` | `room_state` | FR-008 AC2–AC3, AC5–AC6, AC8; FR-010 AC2 |
| `make_move` | `p_room_id uuid`, `p_x int`, `p_y int`, `p_expected_seq int` | `room_state` | FR-009 AC2–AC4 |
| `resign` | `p_room_id uuid` | `room_state` | FR-010 AC3 |
| `request_rematch` | `p_room_id uuid` | `room_state` | FR-011 |
| `leave_room` | `p_room_id uuid` | `void` | FR-010 AC4–AC5 |
| `heartbeat` | `p_room_id uuid` | `void` | FR-010 AC6 |
| `cleanup_stale_rooms` | `p_stale interval default '90 seconds'` | `int` (số phòng đã xoá) | FR-010 AC6. **Không** cấp cho client; gọi bởi `pg_cron` và test server (service role) |

### `create_room`
1. Kiểm tra đăng nhập, tên, loại bàn.
2. Sinh mã ngẫu nhiên 6 ký tự từ bảng 32 ký tự `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`; trùng thì thử lại, tối đa 5 lần (`CODE_GENERATION_FAILED`).
3. Tạo phòng `status = waiting`, `host_id = auth.uid()`, `x_player = host_id`.

### `join_room`
1. Chuẩn hoá `upper(trim(p_code))`, kiểm tra định dạng, kiểm tra tên.
2. Không có phòng → `ROOM_NOT_FOUND`.
3. Người gọi **đã là** `host_id` hoặc `guest_id` → trả `room_state` (vào lại phòng, mọi `status`), cập nhật `*_seen_at`.
4. `status = finished` → `ROOM_FINISHED`. Đã có `guest_id` → `ROOM_FULL`.
5. Gán `guest_id`, `guest_name`, `guest_seen_at = now()`, `status = playing`.

### `make_move`
1. Phòng tồn tại và người gọi là người chơi (`ROOM_NOT_FOUND`, `NOT_A_PLAYER`).
2. **Gửi lại:** nếu đã có nước `seq = p_expected_seq` ở ván hiện tại, đúng toạ độ và đúng quân của người gọi → trả `room_state` hiện tại, không ghi gì.
3. `status <> playing` → `GAME_NOT_PLAYING`. Quân của người gọi (`X` nếu `auth.uid() = x_player`) khác `next_turn` → `NOT_YOUR_TURN`. `p_expected_seq <> move_count + 1` → `STALE_STATE`.
4. Ngoài biên → `OUT_OF_BOUNDS`; ô đã có quân → `CELL_OCCUPIED`.
5. Ghi `moves`, `move_count + 1`, `last_move`, đổi `next_turn`.
6. Đếm 4 hướng qua nước vừa đặt; ≥ 3 (3×3) hoặc ≥ 5 (vô hạn) → `status = finished`, `result = mark`, `end_reason = line`, `win_line`. 3×3 đủ 9 nước không thắng → `result = draw`, `end_reason = draw`.

### `resign`
`status = playing` (nếu không: `GAME_NOT_PLAYING`) → `finished`, `result` = quân đối thủ, `end_reason = resign`.

### `request_rematch`
1. `status = finished` (nếu không: `GAME_NOT_FINISHED`); đối thủ còn trong phòng (nếu không: `OPPONENT_LEFT`).
2. Bật cờ `rematch_host` hoặc `rematch_guest` của người gọi (gọi lại nhiều lần không sao).
3. Đủ 2 cờ → ván mới: xoá `moves` ván cũ, `game_no + 1`, `x_player` theo quy tắc `data-model.md` §2.4, `next_turn = X`, `move_count = 0`, `last_move/result/end_reason/win_line = null`, 2 cờ về `false`, `status = playing`.

### `leave_room`
1. Không phải người chơi → không làm gì (idempotent, không lỗi).
2. Đang `playing` → `finished`, `result` = quân đối thủ, `end_reason = leave`.
3. Gỡ người gọi (`host_id`/`guest_id` = null). Không còn ai → `delete` phòng (cascade `moves`).

### `heartbeat`
Cập nhật `host_seen_at` hoặc `guest_seen_at = now()` của người gọi. Không phải người chơi → `NOT_A_PLAYER` (client hiểu là phòng đã mất).

### `cleanup_stale_rooms`
Xoá mọi phòng mà **mọi người chơi còn trong phòng** có `*_seen_at < now() - p_stale` (người đã rời coi như im lặng). Trả về số phòng đã xoá.

## 2. `room_state` (JSON trả về và payload realtime)

Là dòng `rooms` dạng JSON, **bỏ** `host_seen_at`, `guest_seen_at`; thêm trường tính sẵn cho người gọi:

```json
{
  "id": "uuid", "code": "K7M2QX", "board_type": "infinite", "status": "playing",
  "host_id": "uuid", "host_name": "Mon", "guest_id": "uuid", "guest_name": "Bạn",
  "x_player": "uuid", "game_no": 1, "next_turn": "O", "move_count": 1,
  "last_move": {"seq": 1, "x": 0, "y": 0, "mark": "X"},
  "result": null, "end_reason": null, "win_line": null,
  "rematch_host": false, "rematch_guest": false
}
```

Sự kiện realtime (Postgres Changes) mang toàn bộ dòng `rooms`; client tự suy ra `myRole`, `myMark` từ `auth.uid()`.

## 3. Mã lỗi

Hàm `raise exception '<MÃ>' using errcode = 'P0001'`. Client đọc `PostgrestException.message` để ra `AppError`.

| Mã | Khi nào | Thông điệp hiển thị (tiếng Việt) |
|---|---|---|
| `NOT_AUTHENTICATED` | chưa có phiên | "Không xác thực được, thử lại" |
| `INVALID_NAME` | tên rỗng hoặc > 20 ký tự | "Tên hiển thị phải từ 1 đến 20 ký tự" |
| `INVALID_CODE` | mã sai định dạng | "Mã phòng gồm 6 chữ hoặc số" |
| `INVALID_BOARD_TYPE` | loại bàn lạ | "Loại bàn không hợp lệ" |
| `CODE_GENERATION_FAILED` | 5 lần sinh mã đều trùng | "Không tạo được phòng, thử lại" |
| `ROOM_NOT_FOUND` | không có phòng | "Không tìm thấy phòng" |
| `ROOM_FULL` | phòng đã đủ 2 người | "Phòng đã đủ người" |
| `ROOM_FINISHED` | phòng đã kết thúc | "Phòng đã kết thúc" |
| `NOT_A_PLAYER` | không phải người trong phòng | "Bạn không ở trong phòng này" |
| `GAME_NOT_PLAYING` | ván chưa bắt đầu hoặc đã xong | "Ván đã kết thúc" |
| `GAME_NOT_FINISHED` | xin chơi lại khi ván chưa xong | "Ván chưa kết thúc" |
| `OPPONENT_LEFT` | xin chơi lại khi đối thủ đã rời | "Đối thủ đã rời phòng" |
| `NOT_YOUR_TURN` | sai lượt | "Chưa đến lượt bạn" |
| `STALE_STATE` | `expected_seq` lệch | "Bàn cờ đã thay đổi, đang tải lại" (client tải lại) |
| `OUT_OF_BOUNDS` | ngoài biên | "Ô nằm ngoài bàn" |
| `CELL_OCCUPIED` | ô đã có quân | "Ô đã có quân" |
| (client) `network` | không có mạng | "Không có kết nối mạng" |
| (client) `sendFailed` | gửi nước thất bại | "Gửi thất bại, thử lại" |
| (client) `serverUnavailable` | timeout / project tạm dừng | "Máy chủ không phản hồi" |
