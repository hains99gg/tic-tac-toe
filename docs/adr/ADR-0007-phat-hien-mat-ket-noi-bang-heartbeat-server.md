# ADR-0007: Phát hiện mất kết nối bằng heartbeat lưu trên server, đánh giá lười trong RPC

- **Trạng thái:** accepted
- **Ngày:** 2026-12-08
- **Người quyết định:** Mon (Tech lead)
- **Liên quan:** specs/001-tic-tac-toe (spec v1.1, giữ nguyên ở v1.2: FR-010 AC1, AC5–AC8; FR-011 AC4); thay phần Presence và dọn phòng 90 s của plan bản spec v1.0

## Bối cảnh

Spec v1.1 bỏ vào lại phòng và đổi mất kết nối thành luật chơi: mất mạng, tắt app hoặc app ở nền **liên tục quá 60 s** = rời phòng = thua; đối thủ phải thấy "Đối thủ đang offline" trong ≤ 15 s và thấy "Đối thủ đã rời phòng" không muộn hơn 75 s; dưới 60 s thì vẫn chơi tiếp. Kết quả thua/thắng do mất kết nối ảnh hưởng ván đấu, nên theo FR-009 AC4 phải do **server** quyết định, client bị sửa không được tự tuyên bố đối thủ đã rời. Không có server riêng (ADR-0003, ADR-0004), chi phí 0đ.

## Các phương án

1. **Heartbeat RPC 4 s vào bảng `player_presence`; mọi RPC tự kiểm tra hết hạn (đánh giá lười); `pg_cron` mỗi phút làm lưới an toàn** — ưu: server là nguồn sự thật duy nhất, thời gian theo một đồng hồ (server); không thêm thành phần; người còn kết nối tự "kéo" việc phát hiện nên đạt ≤ 13 s / ≤ 68 s mà không cần cron nhanh; test được bằng cách lùi `last_seen_at`; heartbeat không sửa dòng `rooms` nên không sinh sự kiện realtime; nhược: 15 RPC/phút mỗi máy (pin, băng thông nhỏ); khi không ai gọi thì phòng trống tồn tại thêm ≤ 60 s; sai số bằng 1 chu kỳ (vùng 60–64 s).
2. **Realtime Presence (như plan v1.0) + client báo "đối thủ rời" sau 60 s** — ưu: ít RPC, có sẵn trong `supabase_flutter`; nhược: server không kiểm chứng được lời báo của client (client sửa code tự xử thắng); Presence chỉ thấy rớt khi socket đóng, mất mạng thật có thể mất 30–60 s mới thấy → khó đạt ≤ 15 s; kênh Presence công khai theo `room_id` có thể bị giả; nếu cả 2 cùng mất kết nối thì không ai báo.
3. **Heartbeat + `pg_cron` chạy mỗi 5 giây ghi cờ online vào dòng `rooms`, đẩy qua realtime** — ưu: mô hình đẩy, không phụ thuộc người kia còn gọi; nhược: ≈ 17 000 lần chạy cron/ngày trên gói Free và bảng log `cron.job_run_details` phình nhanh; mỗi lần đổi cờ sửa dòng `rooms` → thêm sự kiện realtime; nhiều thành phần chuyển động hơn mà vẫn cần heartbeat.
4. **Edge Function hoặc server riêng giữ kết nối WebSocket** — loại theo ADR-0003/ADR-0004 (thêm thành phần, cold start, chi phí).

## Quyết định

Chọn phương án 1. Tham số: heartbeat H = 4 s (chỉ khi foreground), offline T_off = 9 s, rời T_leave = 64 s (= 60 s + H), cron mỗi phút. Logic rời do hết hạn dùng chung hàm `remove_player` với `leave_room`. Bỏ Realtime Presence khỏi app. Chi tiết: `contracts/realtime.md` §3, `contracts/online-rpc.md` §0, `data-model.md` §2.3.

## Lý do

Đơn giản nhất mà vẫn để server quyết định (FR-009 AC4, constitution §5), đạt mọi ngưỡng thời gian của FR-010 bằng tính toán (≤ 13 s, ≥ 60 s, ≤ 68 s), không thêm dependency hay dịch vụ (NFR-003), và bỏ được điểm yếu "kênh Presence giả được" của thiết kế cũ.

## Hệ quả

- Tích cực: một nguồn sự thật; test server không phải chờ thời gian thật; bảng `player_presence` có khoá chính `user_id` bảo đảm luôn "mỗi người 1 phòng" (FR-008 AC9).
- Đánh đổi: tải RPC tăng (2 máy × 15 lần/phút mỗi phòng); vùng xám 60–64 s; chủ phòng chuyển sang app khác để gửi mã quá 60 s sẽ mất phòng (hệ quả trực tiếp của spec).
- Khi nào cần xem lại: > 50 phòng chơi cùng lúc (≈ 25 RPC/s chỉ cho heartbeat); spec cần sai số < 2 s; Supabase giới hạn số request của gói Free; hoặc cần thông báo đẩy khi app ở nền.

## Lịch sử thay đổi

| Ngày | Thay đổi |
|---|---|
| 2026-12-08 | Tạo mới khi đồng bộ plan với spec v1.1 (proposed) |
| 2026-12-08 | accepted: Mon (Tech lead) duyệt cùng plan |
