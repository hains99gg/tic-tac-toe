# ADR-0004: Server quyết định ván online qua RPC PostgreSQL

- **Trạng thái:** accepted
- **Ngày:** 2026-12-08
- **Người quyết định:** Mon (Tech lead)
- **Liên quan:** specs/001-tic-tac-toe

## Bối cảnh

FR-009 AC2–AC4: client bị sửa cũng không đi sai lượt được; kết quả do server xác định, 2 máy thấy như nhau. Không có server riêng (ADR-0003). Hai người có thể gửi nước gần như đồng thời.

## Các phương án

1. **RPC PL/pgSQL `security definer` + RLS chỉ đọc** — ưu: kiểm tra và ghi trong 1 transaction có khoá dòng, không thêm thành phần; nhược: luật thắng có bản thứ 2 bằng SQL, PL/pgSQL khó debug.
2. **Supabase Edge Functions (TypeScript)** — ưu: ngôn ngữ quen; nhược: bản luật thứ 3, cold start, phải tự lo tranh chấp ghi.
3. **Client ghi thẳng, server chỉ kiểm bằng RLS/trigger** — ưu: ít code; nhược: không xác định được thắng thua ở server một cách rõ ràng, khó báo lỗi có mã.

## Quyết định

Client không có quyền `insert/update/delete`. Mọi thay đổi qua 7 hàm RPC (`contracts/online-rpc.md`), mỗi hàm khoá dòng `rooms`, tự kiểm tra người chơi hết hạn (ADR-0007), kiểm tra, ghi, tính thắng/hòa. Rời phòng do mất kết nối quá 60 s cũng do server quyết định, không do client báo. Client đặt quân lạc quan rồi theo `room_state` của server. Realtime chỉ phát `UPDATE` của dòng `rooms` (chứa `last_move`, `move_count`). Bộ `win_cases.json` chạy cho cả Dart và RPC để khoá sự tương đương.

## Lý do

Đơn giản nhất mà vẫn đáp ứng FR-009; constitution mục 5 (kiểm tra mọi input từ bên ngoài).

## Hệ quả

- Tích cực: không thể gian lận bằng cách sửa client; không có tranh chấp nhờ khoá dòng; gửi lại an toàn nhờ `expected_seq`.
- Đánh đổi: luật thắng tồn tại 2 bản; logic online khó debug hơn.
- Khi nào cần xem lại: thêm luật mới phải chạy trên server, cần hẹn giờ mỗi nước, hoặc lệch Dart/SQL lần thứ 2 (plan mục 2).

## Lịch sử thay đổi

| Ngày | Thay đổi | Lý do |
|---|---|---|
| 2026-12-08 | accepted | Bước 3 lần 1 (spec v1.0) |
| 2026-12-08 | Quyết định ghi thêm: mọi RPC tự kiểm tra hết hạn; thua do mất kết nối do server quyết định. Không đổi phương án | Spec v1.1, FR-010 AC6 |
