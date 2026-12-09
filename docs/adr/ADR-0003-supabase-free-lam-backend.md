# ADR-0003: Supabase Free làm backend online

- **Trạng thái:** accepted
- **Ngày:** 2026-12-08
- **Người quyết định:** Mon (Tech lead)
- **Liên quan:** specs/001-tic-tac-toe

## Bối cảnh

Chế độ online (FR-008 – FR-011) cần: danh tính không đăng ký (FR-008 AC5), đồng bộ ≤ 1 s, logic phía server (FR-009), phát hiện mất kết nối và dọn phòng tự động (FR-010 AC1, AC5–AC8, spec v1.1). Chi phí 0đ, không gắn thẻ (NFR-003). Constitution: database mặc định PostgreSQL, mọi thay đổi schema có migration và rollback.

## Các phương án

1. **Supabase Free** — ưu: PostgreSQL, Realtime, đăng nhập ẩn danh, hàm SQL và `pg_cron` chạy miễn phí, migration bằng file SQL; nhược: project tự tạm dừng sau 7 ngày không dùng, logic server viết bằng PL/pgSQL.
2. **Firebase Spark** — ưu: SDK Flutter trưởng thành, realtime tốt; nhược: Cloud Functions cần gói Blaze (gắn thẻ), không có logic server trên gói free; NoSQL, không có migration chuẩn.
3. **Server tự host** — xem ADR-0004 và plan mục 2 phương án C.

## Quyết định

Supabase gói Free, 2 project: `ttt-dev` (chạy app) và `ttt-test` (test tự động). Client dùng `supabase_flutter` dòng 2.x, chỉ trong module `online`, khởi tạo lười khi vào chế độ online.

## Lý do

Khớp PostgreSQL và yêu cầu migration của constitution; có logic server miễn phí để đáp ứng FR-009; không cần thẻ thanh toán. Quy mô 1–2 người còn rất xa giới hạn gói Free (200 kết nối Realtime đồng thời).

## Hệ quả

- Tích cực: không phải vận hành server; RLS + RPC đủ chống gian lận.
- Đánh đổi: phải restore project sau thời gian không dùng; phụ thuộc một nhà cung cấp; test server cần Internet.
- Khi nào cần xem lại: Supabase đổi điều khoản gói Free (bỏ ẩn danh, bỏ `pg_cron`, giới hạn project); hoặc > 100 phòng đồng thời.

## Lịch sử thay đổi

| Ngày | Thay đổi | Lý do |
|---|---|---|
| 2026-12-08 | accepted | Bước 3 lần 1 (spec v1.0) |
| 2026-12-08 | Bỏ "Presence" khỏi phần ưu điểm; bối cảnh ghi FR-010 v1.1. Quyết định không đổi. Cách phát hiện mất kết nối xem ADR-0007 | Spec v1.1 |
