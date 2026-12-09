# Contract: Realtime, Presence, heartbeat, dọn phòng

## 1. Kênh của một phòng

Mỗi máy mở **1 channel** tên `room:<room_id>` khi vào màn phòng (chờ hoặc ván), đóng khi rời màn.

| Loại | Cấu hình | Dùng cho |
|---|---|---|
| Postgres Changes | `event: UPDATE`, `schema: public`, `table: rooms`, `filter: id=eq.<room_id>` | Mọi thay đổi ván: khách vào, nước đi, kết quả, chơi lại (FR-008 AC2, FR-009 AC1, AC4, FR-011) |
| Presence | `track({"user_id": auth.uid()})` | Đối thủ online/offline (FR-010 AC1) |

- Bảng `rooms` nằm trong publication `supabase_realtime`; `moves` thì không (không cần).
- RLS áp dụng cho Postgres Changes: chỉ người chơi trong phòng nhận được sự kiện.
- Payload = dòng `rooms` mới (`online-rpc.md` §2), nhỏ hơn nhiều giới hạn payload.

## 2. Quy tắc phía client

1. **Vào màn phòng / kết nối lại:** gọi `join_room` (hoặc dùng `room_state` vừa có) → `fetchMoves(room_id, game_no)` → mở channel. Nhờ thứ tự này không lỡ nước đi.
2. **Nhận UPDATE:**
   - `move_count == local + 1` → áp `last_move` vào bàn, phát `place` (nếu không phải nước mình đã đặt lạc quan).
   - `move_count > local + 1` hoặc `game_no` đổi → tải lại `moves`.
   - `result` chuyển từ null sang có giá trị → hiển thị kết quả, phát âm thanh theo `outcomeSound`.
   - Người chơi bên kia thành null → "Đối thủ đã rời phòng".
3. **Presence:** đối thủ không có trong presence state > 5 s → "Đối thủ đang offline"; quay lại → ẩn.
4. Kênh lỗi / rớt: thư viện tự kết nối lại; khi trạng thái về `subscribed`, chạy lại bước 1.

## 3. Heartbeat và dọn phòng (FR-010 AC5–AC6)

| Tham số | Giá trị |
|---|---|
| Chu kỳ `heartbeat` khi app đang mở màn phòng | 20 s (và gọi ngay khi vào màn / app quay lại foreground) |
| Ngưỡng coi là im lặng | 90 s |
| Lịch `pg_cron` gọi `cleanup_stale_rooms('90 seconds')` | mỗi phút (`* * * * *`) |
| Thời gian tối đa từ lúc cả 2 im lặng đến khi phòng bị xoá | 90 s + 60 s = **150 s** (≤ 3 phút) |

- Đường chính: `leave_room` xoá ngay khi người cuối rời (FR-010 AC5).
- Chỉ heartbeat khi app ở foreground; app xuống nền thì ngừng (người kia vẫn giữ phòng sống).
- Sau khi phòng bị xoá, `join_room` với mã đó → `ROOM_NOT_FOUND`.

## 4. Thời gian mục tiêu

| Việc | Mục tiêu | Yêu cầu |
|---|---|---|
| Từ `join_room` thành công tới khi cả 2 máy vào màn ván | ≤ 2 s | FR-008 AC2 |
| Từ `make_move` trả về tới khi máy đối thủ vẽ quân | ≤ 1 s | FR-009 AC1 |

Test server đo 2 mốc này với 2 client thật trên project `ttt-test`.
