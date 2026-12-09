---
version: 0.3
owner: Mon (Tech lead)
updated: 2026-12-09
---

# Constitution — Luật chung của dự án

> Mọi bước trong quy trình đều phải đọc và tuân theo file này.
> Chỉ Tech lead được sửa. Mỗi lần sửa thì tăng `version` và ghi lý do ở cuối file.

## 1. Bối cảnh dự án

- **Mục tiêu sản phẩm:** app Game tic-tac-toe hoàn chỉnh chạy được trên nền tảng ios và android
- **Đội:** 1 người
- **Thời hạn bản đầu tiên:** 3 ngày
- **Quy mô dự kiến năm đầu:** 1–2 người dùng thử
- **Ngân sách hạ tầng:** free/ 0đ
- **Đặc thù nghiệp vụ:** realtime (chế độ online)

## 2. Nguyên tắc kiến trúc

- Đơn giản trước, phức tạp khi có bằng chứng. Mọi đề xuất phức tạp hơn mặc định phải nêu lý do bằng số liệu hoặc yêu cầu cụ thể.
- Mặc định: **modular monolith**, chia module theo nghiệp vụ, module không truy cập trực tiếp dữ liệu của module khác.
- Database mặc định: Supabase (PostgreSQL), xem ADR-0003.
- Mọi quyết định kiến trúc quan trọng phải có ADR trong `docs/adr/`.

## 3. Công nghệ

- Ngôn ngữ / framework: Dart / Flutter bản stable, khoá phiên bản bằng FVM (file `.fvmrc`).
- Thư viện được phép dùng: đúng bảng mục 4 "Dependency mới" trong `plan.md` của feature (hiện là `specs/001-tic-tac-toe/plan.md`). Bảng đó là nguồn chính; danh sách dưới đây chỉ để tra nhanh, theo plan ngày 2026-12-09:
  - App: `flutter_riverpod`, `shared_preferences`, `audioplayers`, `supabase_flutter`, `material_ui`.
  - Dev: `mocktail`, `flutter_lints`, `flutter_test`, `integration_test`.
  - Không dùng: xem dòng "Không dùng" ở mục 4 của plan (ví dụ `cupertino_icons`).
- **Không thêm dependency mới** khi chưa được Tech lead duyệt trong `plan.md`.

## 4. Chuẩn code

- Định dạng / lint: `dart format` + `flutter_lints` (cấu hình trong `analysis_options.yaml`). `flutter analyze` và `flutter test` phải xanh trước khi push.
- Đặt tên: tên file `snake_case.dart`, class `PascalCase`, hàm/biến `camelCase`.
- Xử lý lỗi: lỗi online đổi thành `AppError` có mã, theo `contracts/online-rpc.md`.
- Logging: log bằng `dart:developer`. Không log anon key; user id chỉ log 6 ký tự đầu.

## 5. Bảo mật và dữ liệu

- Không commit secret. Secret lấy từ biến môi trường.
- Mọi input từ bên ngoài phải được kiểm tra hợp lệ.
- Mọi thay đổi schema phải có migration và cách rollback.

## 6. Kiểm thử

- Mỗi acceptance criteria trong spec phải có ít nhất một test.
- Test đặt tên theo mã yêu cầu, dạng `test_FR_xxx_ACy_...`, ví dụ `test_FR_001_AC2_...` (giống plan, NFR-008).
- Đường dẫn test: `test/` và `integration_test/` (ADR-0006).
- Test ở bước 7 sau khi QA duyệt thì **khóa**: bước Implement không được sửa.

## 7. Quy tắc làm việc cho AI

- Chỉ đọc các file được liệt kê trong prompt của bước hiện tại.
- Không tự đoán khi spec mơ hồ: ghi câu hỏi ra, không tự giả định.
- Không làm việc ngoài phạm vi spec. Ý tưởng thêm thì ghi vào mục "Đề xuất" để người duyệt quyết định.
- Luôn ghi mã yêu cầu `FR-xxx` khi tạo task, test, báo cáo.

## Lịch sử thay đổi

| Version | Ngày | Thay đổi | Lý do |
|---|---|---|---|
| 0.1 | <YYYY-MM-DD> | Khởi tạo | |
| 0.2 | 2026-12-09 | Điền §1 (quy mô, đặc thù), §3 (ngôn ngữ, thư viện được phép), §4 (chuẩn code), thêm đường dẫn test ở §6, điền `owner`, `updated` | Q2 của `specs/001-tic-tac-toe/analysis.md`: chép đề xuất ở plan §9 để bước 8 Implement có chuẩn code |
| 0.3 | 2026-12-09 | §2 database = Supabase (PostgreSQL); §6 tên test thêm mã AC (`test_FR_xxx_ACy_...`) | Mon duyệt 2026-12-09: bỏ placeholder ở §2, thống nhất tên test với plan trước bước 7 |
