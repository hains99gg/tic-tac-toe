# ADR-0001: Dùng Flutter cho iOS và Android

- **Trạng thái:** accepted
- **Ngày:** 2026-12-08
- **Người quyết định:** Mon (Tech lead)
- **Liên quan:** specs/001-tic-tac-toe

## Bối cảnh

Một người làm, cần app chạy trên cả iOS và Android (NFR-001), chi phí 0đ (NFR-003), mục tiêu chính là học. Thời hạn 7 ngày cho đủ phạm vi. Bàn vô hạn cần vẽ tự do và mượt (NFR-005).

## Các phương án

1. **Flutter (Dart)** — ưu: 1 codebase, `CustomPainter` vẽ bàn vô hạn thuận tiện, công cụ test widget có sẵn, Mon chủ động chọn để học; nhược: phải học Dart từ đầu.
2. **React Native** — ưu: Mon đã biết JavaScript; nhược: vẽ canvas hiệu năng cao cần thêm thư viện (Skia), không phải mục tiêu học của Mon.
3. **Native Swift + Kotlin** — ưu: hiệu năng và API gốc; nhược: gấp đôi công, không khả thi trong 7 ngày với 1 người.

## Quyết định

Flutter kênh stable, ngôn ngữ Dart. Phiên bản Flutter khoá bằng FVM (`.fvmrc`) cho cả 2 máy.

## Lý do

Một codebase là cách duy nhất vừa thời hạn; Flutter đáp ứng NFR-001, NFR-005 mà không cần thêm thư viện vẽ; đúng mục tiêu học của Mon.

## Hệ quả

- Tích cực: một bộ test cho cả 2 nền tảng; luật chơi và AI viết bằng Dart thuần chạy được trong Isolate.
- Đánh đổi: thời gian học Dart nằm trong 7 ngày; build iOS chỉ làm được trên Mac.
- Khi nào cần xem lại: cần tính năng nền tảng mà Flutter không hỗ trợ tốt (chưa thấy trong spec).
