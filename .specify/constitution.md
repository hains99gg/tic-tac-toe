---
version: 0.1
owner: <Tech lead>
updated: <YYYY-MM-DD>
---

# Constitution — Luật chung của dự án

> Mọi bước trong quy trình đều phải đọc và tuân theo file này.
> Chỉ Tech lead được sửa. Mỗi lần sửa thì tăng `version` và ghi lý do ở cuối file.

## 1. Bối cảnh dự án

- **Mục tiêu sản phẩm:** app Game tic-tac-toe hoàn chỉnh chạy được trên nên tảng ios và android
- **Đội:** 1 người
- **Thời hạn bản đầu tiên:** 3 ngày
- **Quy mô dự kiến năm đầu:** 
- **Ngân sách hạ tầng:** free/ 0đ
- **Đặc thù nghiệp vụ:** <realtime / tài chính / dữ liệu nhạy cảm / đa tenant / không có>

## 2. Nguyên tắc kiến trúc

- Đơn giản trước, phức tạp khi có bằng chứng. Mọi đề xuất phức tạp hơn mặc định phải nêu lý do bằng số liệu hoặc yêu cầu cụ thể.
- Mặc định: **modular monolith**, chia module theo nghiệp vụ, module không truy cập trực tiếp dữ liệu của module khác.
- Database mặc định: <PostgreSQL>.
- Mọi quyết định kiến trúc quan trọng phải có ADR trong `docs/adr/`.

## 3. Công nghệ

- Ngôn ngữ / framework: <...>
- Thư viện được phép dùng: <...>
- **Không thêm dependency mới** khi chưa được Tech lead duyệt trong `plan.md`.

## 4. Chuẩn code

- Định dạng / lint: <công cụ, cấu hình>
- Đặt tên: <quy ước>
- Xử lý lỗi: <quy ước>
- Logging: <quy ước, không log dữ liệu nhạy cảm>

## 5. Bảo mật và dữ liệu

- Không commit secret. Secret lấy từ biến môi trường.
- Mọi input từ bên ngoài phải được kiểm tra hợp lệ.
- Mọi thay đổi schema phải có migration và cách rollback.

## 6. Kiểm thử

- Mỗi acceptance criteria trong spec phải có ít nhất một test.
- Test đặt tên theo mã yêu cầu, ví dụ `test_FR_001_...`.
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
