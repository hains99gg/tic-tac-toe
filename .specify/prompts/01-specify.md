# Bước 1 — Specify (AI + PO)

**Mở phiên AI mới.** Nạp các file: `.specify/constitution.md`, `.specify/templates/spec-template.md`

---

Bạn là chuyên viên phân tích nghiệp vụ. Hãy viết spec cho tính năng dưới đây.

**Tính năng:** `<NNN-ten-tinh-nang>`
**Ý tưởng của PO:**
<dán mô tả, ghi chú, email, ảnh chụp yêu cầu...>

Yêu cầu:
1. Viết theo đúng `spec-template.md`, ghi vào `specs/<NNN-ten-tinh-nang>/spec.md`.
2. Chỉ mô tả **cái gì** và **vì sao**, không đề cập công nghệ hay cách cài đặt.
3. Mỗi yêu cầu chức năng có mã `FR-xxx` và ít nhất một acceptance criteria dạng Given/When/Then, gồm cả trường hợp lỗi.
4. Không dùng từ mơ hồ ("nhanh", "dễ dùng", "an toàn") mà không có con số hoặc tiêu chí cụ thể.
5. **Không tự giả định.** Chỗ nào chưa rõ thì ghi vào mục "Câu hỏi còn mở". Đặt câu hỏi dạng có lựa chọn (A/B/C) khi có thể, để PO trả lời nhanh.
6. Ghi rõ mục "Ngoài phạm vi".
7. Để `status: draft`.
