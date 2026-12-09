# Contract: Realtime, heartbeat, mất kết nối, dọn phòng

> Cập nhật theo spec v1.2 (FR-010 AC1, AC5–AC8; FR-011 AC4); bản theo spec v1.1 ở `archive/plan-v1.1/contracts/realtime.md`. Bản theo spec v1.0 lưu ở `archive/plan-v1.0/contracts/realtime.md`.
> v1.1 **bỏ Realtime Presence**: trạng thái "đang offline" và "rời phòng do mất kết nối" đều do server tính từ heartbeat (ADR-0007).

## 1. Kênh của một phòng

Mỗi máy mở **1 channel** tên `room:<room_id>` khi vào màn phòng (chờ hoặc ván) **và app đang ở foreground**; đóng khi rời màn hoặc khi app xuống nền.

| Loại | Cấu hình | Dùng cho |
|---|---|---|
| Postgres Changes | `event: UPDATE`, `schema: public`, `table: rooms`, `filter: id=eq.<room_id>` | Mọi thay đổi ván: khách vào, nước đi, kết quả, chơi lại, đối thủ rời (FR-008 AC2, FR-009 AC1, AC4, FR-010 AC4, AC6, FR-011) |

- Bảng `rooms` nằm trong publication `supabase_realtime`; `moves` và `player_presence` thì **không** (heartbeat không sinh sự kiện realtime).
- RLS áp dụng cho Postgres Changes: chỉ người chơi còn trong phòng nhận được sự kiện. Người đã bị gỡ khỏi phòng không nhận sự kiện nữa; họ biết mình đã rời qua kết quả của `heartbeat` (mục 3).
- Payload = dòng `rooms` mới (`online-rpc.md` §2).

## 2. Quy tắc phía client

1. **Vào màn phòng** (sau `create_room` / `join_room` thành công) **hoặc quay lại foreground**: gọi `heartbeat` trước. Thành công → `fetchRoom` + `fetchMoves(room_id, game_no)` → mở channel → bắt đầu bộ hẹn giờ heartbeat. Thứ tự này đảm bảo không lỡ nước đi (FR-010 AC7).
2. **Nhận UPDATE:**
   - `move_count == local + 1` → áp `last_move` vào bàn, phát `place` (nếu không phải nước mình đã đặt lạc quan).
   - `move_count > local + 1` hoặc `game_no` đổi → tải lại `moves`.
   - `result` chuyển từ null sang có giá trị → hiển thị kết quả, phát âm thanh theo `outcomeSound`.
   - `id` của đối thủ (`host_id` hoặc `guest_id`) thành null → "Đối thủ đã rời phòng"; nếu ván đã kết thúc: ẩn "Chơi lại", chỉ còn "Rời phòng" (FR-010 AC4, AC6, FR-011 AC4).
3. **Kênh lỗi / rớt:** thư viện tự kết nối lại; khi trạng thái về `subscribed`, chạy lại bước 1.
4. **App xuống nền** (`AppLifecycleState.hidden` / `paused`): dừng heartbeat, đóng channel, **không** gọi `leave_room`. Màn Cài đặt mở từ trong ván không phải là xuống nền: heartbeat vẫn chạy (FR-015 AC2).
5. **App bị tắt:** không lưu `room_id` ở đâu cả; mở lại app luôn vào màn hình chính (FR-010 AC8, không có vào lại phòng).

## 3. Heartbeat và phát hiện mất kết nối (FR-010 AC1, AC6–AC8)

### 3.1 Tham số

| Ký hiệu | Tham số | Giá trị | Nằm ở |
|---|---|---|---|
| H | Chu kỳ client gọi `heartbeat` (chỉ khi foreground, trong màn phòng hoặc Cài đặt mở từ màn phòng) | **4 s**; gọi ngay khi vào màn / quay lại foreground; mỗi lần gọi timeout 3 s, không gọi chồng | client |
| T_off | Ngưỡng coi người chơi là "đang offline" | **9 s** kể từ lần liên lạc thành công cuối (`last_seen_at`) | server |
| T_leave | Ngưỡng coi người chơi là "rời phòng do mất kết nối" | **64 s** kể từ `last_seen_at` (= 60 s + H) | server |
| — | Lịch `pg_cron` gọi `cleanup_stale_rooms()` | mỗi phút (`* * * * *`) | server |

"Liên lạc thành công" = **mọi** RPC của người chơi đó (không chỉ `heartbeat`) đều cập nhật `player_presence.last_seen_at = now()` theo đồng hồ server. Client không gửi giờ của mình.

### 3.2 Ai phát hiện

Server **đánh giá lười**: mọi RPC có khoá dòng phòng (`join_room`, `make_move`, `resign`, `request_rematch`, `leave_room`, `heartbeat`) chạy `expire_stale_players(room_id)` trước khi làm việc chính. Vì người còn kết nối gọi `heartbeat` mỗi 4 s, người mất kết nối được phát hiện trong ≤ 4 s sau khi quá ngưỡng. Khi **không ai** gọi (cả 2 mất kết nối, hoặc chủ phòng mất kết nối lúc đang chờ), job `pg_cron` mỗi phút làm thay.

`expire_stale_players(room_id)`: với mỗi người chơi trong phòng có `now() - last_seen_at > T_leave`, chạy đúng logic `leave_room` cho người đó (đang `playing` → đối thủ thắng, `end_reason = 'leave'`; gỡ khỏi phòng; không còn ai → xoá phòng). Nếu cả 2 cùng quá ngưỡng ở cùng lần đánh giá → phòng bị xoá luôn, không ghi kết quả (spec mục 8, điểm suy ra 2).

### 3.3 Kết quả `heartbeat` (`presence_state`)

```json
{ "status": "playing", "game_no": 1, "move_count": 7, "opponent_in_room": true, "opponent_online": false }
```

- `opponent_online = false` khi đối thủ còn trong phòng nhưng `now() - last_seen_at > T_off`. Client hiện "Đối thủ đang offline"; lần `heartbeat` sau có `true` thì ẩn (FR-010 AC1). Phòng đang chờ (chưa có đối thủ): `opponent_in_room = false`, `opponent_online = false`, client không hiện trạng thái offline.
- `game_no` / `move_count` khác bản trên máy → client tải lại (lưới an toàn nếu lỡ sự kiện realtime).
- Lỗi `NOT_A_PLAYER` hoặc `ROOM_NOT_FOUND` khi máy đang có phòng mà **chưa tự rời** → client hiện "Bạn đã rời phòng do mất kết nối quá 60 giây" và về màn hình chính (FR-010 AC8). Suy luận này đúng vì người chơi chỉ bị gỡ khỏi phòng bởi chính `leave_room` của mình hoặc bởi `expire_stale_players`, và phòng chỉ bị xoá khi đã không còn ai.

### 3.4 Thời gian bảo đảm

Gọi `d` là lúc máy thật sự mất kết nối (hoặc xuống nền); lần liên lạc thành công cuối `t0` thoả `d − H ≤ t0 ≤ d`. Bỏ qua độ trễ 1 RPC (≈ 0,1–0,5 s trong mạng chuẩn).

| Yêu cầu | Tính toán | Kết quả |
|---|---|---|
| FR-010 AC1: hiện "đang offline" ≤ 15 s | phát hiện khi `now > t0 + 9`, đối thủ hỏi mỗi 4 s → muộn nhất `d + 9 + 4` | **≤ 13 s** (+ 1 RPC) |
| FR-010 AC1: không báo nhầm khi mạng chỉ chậm | 1 heartbeat lỡ hoặc trễ ≤ 5 s vẫn chưa vượt 9 s | — |
| FR-010 AC7: mất kết nối **< 60 s** thì vẫn ở trong ván | bị tính rời khi `now > t0 + 64 ≥ d + 60` | **không bao giờ** bị tính rời trước 60 s |
| FR-010 AC6: mất kết nối **> 60 s** thì bị tính rời | tính rời khi `now > t0 + 64 ≤ d + 64` | chắc chắn bị tính rời nếu mất kết nối **> 64 s**; vùng 60–64 s tuỳ thời điểm heartbeat cuối (đúng spec v1.2, FR-010 AC6–AC7) |
| FR-010 AC6: đối thủ thấy "Đối thủ đã rời phòng" ≤ 75 s | `d + 64` + đối thủ hỏi mỗi 4 s (heartbeat hoặc sự kiện realtime UPDATE) | **≤ 68 s** (+ 1 RPC) |
| FR-010 AC5/AC6: phòng không còn ai bị xoá | do người cuối `leave_room` (ngay), do RPC của ai đó (lười), hoặc do cron | khi không ai gọi: ≤ 64 s + 60 s; mã phòng hết dùng được ngay khi có người thử `join_room` vì `join_room` cũng chạy `expire_stale_players` |

### 3.5 Kiểm thử (cho bước 7)

- Test server không chờ 64 s thật: dùng `service_role` của project `ttt-test` để lùi `player_presence.last_seen_at` (ví dụ `now() - interval '65 seconds'`), rồi cho client kia gọi `heartbeat` → kiểm tra kết quả. Tương tự với 10 s cho `opponent_online`, và 50 s cho AC7.
- `cleanup_stale_rooms()` gọi thẳng bằng `service_role` thay vì chờ cron.
- Phía app: `OnlineGameController` với `OnlineRepository` giả và đồng hồ giả của `flutter_test`; mô phỏng nền/foreground bằng `tester.binding.handleAppLifecycleStateChanged(...)`.

## 4. Thời gian mục tiêu khác

| Việc | Mục tiêu | Yêu cầu |
|---|---|---|
| Từ `join_room` thành công tới khi cả 2 máy vào màn ván | ≤ 2 s, ≥ 19/20 lần trong mạng chuẩn | FR-008 AC2 |
| Từ `make_move` trả về tới khi máy đối thủ vẽ quân | ≤ 1 s, ≥ 19/20 lần trong mạng chuẩn | FR-009 AC1 |

Test server đo 2 mốc này với 2 client thật trên project `ttt-test`, mỗi mốc 20 lần.

## Lịch sử thay đổi

| Ngày | Thay đổi | Lý do |
|---|---|---|
| 2026-12-08 | Bản đầu (theo spec v1.0): Presence, heartbeat 20 s, ngưỡng 90 s, chỉ dùng để dọn phòng | Bước 3 lần 1 |
| 2026-12-08 | Bỏ Presence; heartbeat 4 s vào bảng `player_presence`; ngưỡng offline 9 s, rời 64 s; server đánh giá lười trong mọi RPC + cron mỗi phút; `heartbeat` trả `presence_state`; quy tắc nền/foreground; bảng thời gian bảo đảm; cách test bằng lùi `last_seen_at`; đo 20 lần cho FR-008 AC2, FR-009 AC1 | Spec v1.1: FR-010 AC1, AC6–AC8, bỏ AC2; thuật ngữ "Mạng chuẩn" |
| 2026-12-08 | Spec v1.2: vùng 60–64 s nay là luật của spec, không còn trỏ tới plan §9. Không đổi tham số (H 4 s, T_off 9 s, T_leave 64 s) | Spec v1.2: FR-010 AC6–AC7 (D2) |
