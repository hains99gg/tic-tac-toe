# Contract: RPC online (Supabase / PostgreSQL)

> Cập nhật theo spec v1.2 (bản theo spec v1.1 ở `archive/plan-v1.1/contracts/online-rpc.md`). Bản theo spec v1.0 lưu ở `archive/plan-v1.0/contracts/online-rpc.md`.
> Client gọi bằng `supabase.rpc('<tên>', params: {...})`. Mọi hàm: `security definer`, `set search_path = ''`, chỉ role `authenticated` được `execute`. Client **không** có quyền ghi trực tiếp vào bảng (RLS, `data-model.md` §2.6).
> Mỗi hàm chạy trong 1 transaction và khoá dòng `rooms` liên quan bằng `select ... for update` trước khi kiểm tra.

## 0. Bước chung của mọi hàm có `p_room_id` hoặc `p_code`

Sau khi khoá dòng phòng, **trước** mọi kiểm tra khác:
1. `expire_stale_players(room_id)` — gỡ người chơi im lặng quá `T_leave` (64 s), như `realtime.md` §3.2. Nếu phòng bị xoá ở bước này → hàm trả `ROOM_NOT_FOUND`.
2. Nếu người gọi vẫn là người chơi của phòng → `player_presence.last_seen_at = now()` (mọi RPC đều là "liên lạc thành công").

Đọc phòng (`rooms`) và nước đi (`moves`) thì client `select` thẳng, có RLS (`data-model.md` §2.6); không cần RPC.

## 1. Danh sách hàm

| Hàm | Tham số | Trả về | Yêu cầu |
|---|---|---|---|
| `create_room` | `p_board_type text`, `p_name text` | `room_state` | FR-008 AC1, AC4–AC6, AC8, AC9 |
| `join_room` | `p_code text`, `p_name text` | `room_state` | FR-008 AC2–AC3, AC5–AC6, AC8–AC10 |
| `make_move` | `p_room_id uuid`, `p_x int`, `p_y int`, `p_expected_seq int` | `room_state` | FR-009 AC2–AC4 |
| `resign` | `p_room_id uuid` | `room_state` | FR-010 AC3 |
| `request_rematch` | `p_room_id uuid` | `room_state` | FR-011 AC1–AC4 |
| `leave_room` | `p_room_id uuid` | `void` | FR-001 AC3, FR-010 AC4–AC5 |
| `heartbeat` | `p_room_id uuid` | `presence_state` | FR-010 AC1, AC6–AC8 |
| `cleanup_stale_rooms` | — | `int` (số người chơi đã bị gỡ) | FR-010 AC5–AC6. **Không** cấp cho client; gọi bởi `pg_cron` và test server (service role) |

Hàm nội bộ (không cấp `execute` cho ai ngoài owner): `expire_stale_players(p_room_id uuid)`, `remove_player(p_room_id uuid, p_user uuid)` (logic chung của `leave_room` và hết hạn), `normalize_room_code(text)`, `display_name_length(text)`.

### `create_room`
1. Kiểm tra đăng nhập, tên (`data-model.md` §2.4), loại bàn.
2. Người gọi đang có dòng trong `player_presence` → chạy `expire_stale_players` cho phòng đó; nếu vẫn còn ở phòng đó → `ALREADY_IN_ROOM` (FR-008 AC9).
3. Sinh mã ngẫu nhiên 6 ký tự từ bảng 32 ký tự `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`; trùng thì thử lại, tối đa 5 lần (`CODE_GENERATION_FAILED`).
4. Tạo phòng `status = waiting`, `host_id = auth.uid()`, `x_player = host_id`; thêm `player_presence(user_id, room_id, last_seen_at = now())`. Nếu insert vào `player_presence` vướng khoá chính (gọi đồng thời) → `ALREADY_IN_ROOM`.

### `join_room`
1. `normalize_room_code(p_code)`: `upper`, bỏ dấu cách và `-`; kiểm tra `^[A-HJ-NP-Z2-9]{6}$` (`INVALID_CODE`). Kiểm tra tên.
2. Người gọi đang ở một phòng (kể cả **chính phòng này**) → xử lý như `create_room` bước 2 → `ALREADY_IN_ROOM`. **Không có nhánh vào lại phòng** (spec v1.1, FR-010).
3. Khoá phòng theo mã; không có → `ROOM_NOT_FOUND`. Bước chung §0 (hết hạn chủ phòng đang chờ → phòng bị xoá → `ROOM_NOT_FOUND`).
4. `status = finished` → `ROOM_FINISHED`. Đã có `guest_id` → `ROOM_FULL`. Hai người gọi cùng lúc: khoá dòng làm người thứ 2 thấy `guest_id` đã có → `ROOM_FULL` (FR-008 AC10).
5. Gán `guest_id`, `guest_name`, `status = playing`; thêm `player_presence` cho khách.

### `make_move`
1. Bước chung §0. Người gọi không phải người chơi → `NOT_A_PLAYER`.
2. **Gọi lại đúng nước đã ghi:** nếu đã có nước `seq = p_expected_seq` ở ván hiện tại, đúng toạ độ và đúng quân của người gọi → trả `room_state` hiện tại, không ghi gì. (Client **không** tự gửi lại, FR-009 AC5; nhánh này chỉ để người chơi chạm lại ô sau lỗi mạng mà server thật ra đã nhận.)
3. `status <> playing` → `GAME_NOT_PLAYING`. Quân của người gọi (`X` nếu `auth.uid() = x_player`) khác `next_turn` → `NOT_YOUR_TURN`. `p_expected_seq <> move_count + 1` → `STALE_STATE`.
4. Ngoài biên → `OUT_OF_BOUNDS`; ô đã có quân → `CELL_OCCUPIED`.
5. Ghi `moves`, `move_count + 1`, `last_move`, đổi `next_turn`.
6. Đếm 4 hướng qua nước vừa đặt; ≥ 3 (3×3) hoặc ≥ 5 (vô hạn) → `status = finished`, `result = mark`, `end_reason = line`, `win_line`. 3×3 đủ 9 nước không thắng → `result = draw`, `end_reason = draw`.

### `resign`
Bước chung §0. `status = playing` (nếu không: `GAME_NOT_PLAYING`) → `finished`, `result` = quân đối thủ, `end_reason = resign`.

### `request_rematch`
1. Bước chung §0. `status = finished` (nếu không: `GAME_NOT_FINISHED`); đối thủ còn trong phòng (nếu không: `OPPONENT_LEFT`, FR-011 AC4).
2. Bật cờ `rematch_host` hoặc `rematch_guest` của người gọi (gọi lại nhiều lần không sao).
3. Đủ 2 cờ → ván mới: xoá `moves` ván cũ, `game_no + 1`, `x_player` theo quy tắc `data-model.md` §2.5, `next_turn = X`, `move_count = 0`, `last_move/result/end_reason/win_line = null`, 2 cờ về `false`, `status = playing`.

### `leave_room` (= `remove_player` cho người gọi)
1. Bước chung §0. Không phải người chơi → không làm gì (idempotent, không lỗi).
2. Đang `playing` → `finished`, `result` = quân đối thủ, `end_reason = leave`.
3. Gỡ người gọi (`host_id`/`guest_id` = null; tên giữ lại để hiển thị), xoá dòng `player_presence` của người gọi. Đối thủ đang bật cờ chơi lại thì cờ về `false`. Không còn ai → `delete` phòng (cascade `moves`, `player_presence`).

### `heartbeat`
1. Bước chung §0 (gồm cả hết hạn của **chính người gọi** nếu đã im quá 64 s, ví dụ app quay lại từ nền sau 70 s).
2. Không phải người chơi → `NOT_A_PLAYER`; phòng đã bị xoá → `ROOM_NOT_FOUND`. Client hiểu cả hai là "đã rời do mất kết nối" (`realtime.md` §3.3).
3. Trả `presence_state` (`realtime.md` §3.3). `opponent_online = now() - last_seen_at(đối thủ) <= interval '9 seconds'`.

### `cleanup_stale_rooms`
Với mọi phòng có người chơi im quá 64 s: khoá phòng, chạy `expire_stale_players`. Trả số người đã bị gỡ. Chạy bởi `pg_cron` mỗi phút; là lưới an toàn khi không còn ai gọi RPC (cả 2 mất kết nối, hoặc chủ phòng đang chờ mất kết nối).

## 2. `room_state` (JSON trả về và payload realtime)

Là dòng `rooms` dạng JSON:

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

Sự kiện realtime (Postgres Changes) mang toàn bộ dòng `rooms`; client tự suy ra `myRole`, `myMark` từ `auth.uid()`. `board_type` luôn có, để màn ván online hiện loại bàn của phòng cho cả người vào phòng (FR-001 AC2).

## 3. Mã lỗi

Hàm `raise exception '<MÃ>' using errcode = 'P0001'`. Client đọc `PostgrestException.message` để ra `AppError`. Chữ trong ngoặc kép có ở spec thì phải khớp đúng từng ký tự.

| Mã | Khi nào | Thông điệp hiển thị (tiếng Việt) | Nguồn chữ |
|---|---|---|---|
| `NOT_AUTHENTICATED` | chưa có phiên | "Không xác thực được, thử lại" | plan |
| `INVALID_NAME` | tên sau khi cắt rỗng hoặc > 20 ký tự | lỗi tại ô nhập: "Tên hiển thị phải từ 1 đến 20 ký tự" | plan (spec chỉ yêu cầu báo tại ô nhập) |
| `INVALID_CODE` | mã sai định dạng | "Mã phòng không hợp lệ" | spec FR-008 AC6 |
| `INVALID_BOARD_TYPE` | loại bàn lạ | "Loại bàn không hợp lệ" | plan |
| `CODE_GENERATION_FAILED` | 5 lần sinh mã đều trùng | "Không tạo được phòng, thử lại" | plan |
| `ALREADY_IN_ROOM` | người gọi vẫn còn trong một phòng | "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút." | spec FR-008 AC9 |
| `ROOM_NOT_FOUND` | không có phòng (kể cả đã bị xoá) | "Không tìm thấy phòng" | spec FR-008 AC3, FR-010 AC5 |
| `ROOM_FULL` | phòng đã đủ 2 người | "Phòng đã đủ người" | spec FR-008 AC3, AC10 |
| `ROOM_FINISHED` | phòng đã kết thúc | "Phòng đã kết thúc" | spec FR-008 AC3 |
| `NOT_A_PLAYER` | không phải người trong phòng | "Bạn không ở trong phòng này" (với `heartbeat`: xem dòng `leftByTimeout`) | plan |
| `GAME_NOT_PLAYING` | ván chưa bắt đầu hoặc đã xong | "Ván đã kết thúc" | plan |
| `GAME_NOT_FINISHED` | xin chơi lại khi ván chưa xong | "Ván chưa kết thúc" | plan |
| `OPPONENT_LEFT` | xin chơi lại khi đối thủ đã rời | "Đối thủ đã rời phòng" | spec FR-011 AC4 |
| `NOT_YOUR_TURN` | sai lượt | "Chưa đến lượt bạn" | plan |
| `STALE_STATE` | `expected_seq` lệch | "Bàn cờ đã thay đổi, đang tải lại" (client tải lại) | plan |
| `OUT_OF_BOUNDS` | ngoài biên | "Ô nằm ngoài bàn" | plan |
| `CELL_OCCUPIED` | ô đã có quân | "Ô đã có quân" | plan |
| (client) `network` | không có mạng khi Tạo/Vào phòng | "Không có kết nối mạng" | spec FR-008 AC7 |
| (client) `sendFailed` | gửi nước thất bại | "Gửi thất bại, thử lại" | spec FR-009 AC5 |
| (client) `serverUnavailable` | timeout / project tạm dừng | "Máy chủ không phản hồi" | plan |
| (client) `leftByTimeout` | `heartbeat` trả `NOT_A_PLAYER` / `ROOM_NOT_FOUND` khi chưa tự rời | "Bạn đã rời phòng do mất kết nối quá 60 giây" | spec FR-010 AC8 |

Thông báo trạng thái (không phải lỗi): "Đang chờ đối thủ" (FR-008 AC1), "Đối thủ đang offline" (FR-010 AC1), "Đối thủ đã rời phòng" (FR-010 AC4, AC6, FR-011 AC4), "Đang chờ đối thủ đồng ý" (FR-011 AC2), kết quả "Bạn thắng" / "Bạn thua" / "Hòa" (FR-004 AC1).

## Lịch sử thay đổi

| Ngày | Thay đổi | Lý do |
|---|---|---|
| 2026-12-08 | Bản đầu (theo spec v1.0) | Bước 3 lần 1 |
| 2026-12-08 | Thêm bước chung §0 (hết hạn lười + cập nhật `last_seen_at`); **bỏ nhánh vào lại phòng** trong `join_room`; thêm `ALREADY_IN_ROOM` (FR-008 AC9); chuẩn hoá mã chỉ bỏ dấu cách và `-`; `INVALID_CODE` đổi chữ thành "Mã phòng không hợp lệ"; `heartbeat` trả `presence_state`; `cleanup_stale_rooms` dùng chung logic `remove_player`, không còn tham số; thêm mã client `leftByTimeout`; cột "Nguồn chữ" | Spec v1.1: FR-008 AC6, AC9, AC10, FR-010 AC1, AC6–AC8, bỏ AC2, FR-011 AC4 |
| 2026-12-08 | Spec v1.2: chữ `ALREADY_IN_ROOM` đã có trong spec, cột "Nguồn chữ" đổi từ "plan, chờ xác nhận" sang FR-008 AC9. Không đổi hàm, input, output hay mã lỗi | Spec v1.2: FR-008 AC9 (D1) |
