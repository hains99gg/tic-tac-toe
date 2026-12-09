# ADR-0006: Đường dẫn mã và test theo chuẩn Flutter

- **Trạng thái:** accepted
- **Ngày:** 2026-12-08
- **Người quyết định:** Mon (Tech lead)
- **Liên quan:** specs/001-tic-tac-toe

## Bối cảnh

Bộ sdd-workspace dùng `src/` cho mã và `tests/NNN-.../` cho test đã khoá; CI `lock-tests.yml` và CODEOWNERS bảo vệ `tests/`. Flutter mặc định dùng `lib/`, `test/` và `integration_test/`; `flutter test` chỉ tìm test trong `test/`.

## Các phương án

1. **Theo chuẩn Flutter, sửa CI và CODEOWNERS** — ưu: công cụ Flutter chạy không cần cấu hình; nhược: lệch tên thư mục so với tài liệu quy trình.
2. **Giữ `tests/` của workspace** — ưu: đúng tài liệu; nhược: phải truyền đường dẫn cho mọi lệnh `flutter test`, `integration_test` không chạy được ngoài thư mục chuẩn, dễ quên.

## Quyết định

`lib/` thay cho `src/`; test đã khoá nằm ở `test/` (gồm `test/fixtures/`, `test/server/`) và `integration_test/`. Sửa `lock-tests.yml` để chặn nhánh `impl/*` sửa `test/` và `integration_test/`; sửa CODEOWNERS tương ứng. Thêm `ci.yml` chạy `flutter analyze` và `flutter test --exclude-tags server,perf`.

## Lý do

Mon đã chốt test Flutter đặt trong `test/`; ít cấu hình nhất.

## Hệ quả

- Tích cực: lệnh mặc định của Flutter chạy đúng toàn bộ test.
- Đánh đổi: prompt bước 7–9 phải hiểu `tests/` = `test/` + `integration_test/` (ghi chú trong README repo).
- Khi nào cần xem lại: dự án có thêm tính năng thứ 2 cần tách test theo `NNN-` (khi đó dùng thư mục con `test/001-tic-tac-toe/`).
