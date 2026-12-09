---
feature: <NNN-ten-tinh-nang>
spec_version: <commit hoặc ngày của spec.md đã duyệt>
status: draft            # draft | approved
approved_by:
date:
---

# Plan: <Tên tính năng>

## 1. Tóm tắt cách làm

<3–5 câu.>

## 2. Phương án đã cân nhắc

| Phương án | Ưu điểm | Nhược điểm | Độ phức tạp |
|---|---|---|---|
| A. <đơn giản nhất> | | | Thấp |
| B. <...> | | | |
| C. <...> | | | |

**Chọn:** <A/B/C>. **Lý do:** <gắn với ràng buộc trong constitution và spec>

**Dấu hiệu cần chuyển sang phương án phức tạp hơn:** <ví dụ tải > X req/s, > N tenant...>

## 3. Thiết kế

- **Module bị ảnh hưởng / module mới:** <...>
- **Luồng chính:** <mô tả hoặc sơ đồ mermaid>
- **Mô hình dữ liệu:** xem `data-model.md`
- **API / hợp đồng:** xem `contracts/`

## 4. Dependency mới

| Thư viện | Phiên bản | Lý do | Đã duyệt |
|---|---|---|---|
| | | | [ ] |

## 5. Rủi ro và cách xử lý

| Rủi ro | Ảnh hưởng | Cách xử lý |
|---|---|---|
| | | |

## 6. Migration và rollback

<Có thay đổi schema không? Cách migrate, cách rollback.>

## 7. Phản biện

> AI tự đóng vai reviewer khó tính, nêu ít nhất 5 điểm yếu của thiết kế này.

1. <...>

## 8. Truy vết

| Yêu cầu | Phần thiết kế đáp ứng |
|---|---|
| FR-001 | <...> |
