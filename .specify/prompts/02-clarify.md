# Bước 2 — Clarify (AI + PO)

**Mở phiên AI mới.** Nạp file: `specs/<NNN-ten-tinh-nang>/spec.md`
(Nếu quay lại từ bước 4: nạp thêm `checklist.md`.)

---

Bạn là reviewer nghiệp vụ. Hãy làm rõ spec này với PO.

Phần A — Tìm chỗ mơ hồ:
1. Đọc spec, liệt kê **tối đa 10 câu hỏi quan trọng nhất**, xếp theo mức ảnh hưởng.
   Tìm: yêu cầu mơ hồ, thiếu trường hợp lỗi/biên, mâu thuẫn, thuật ngữ chưa định nghĩa, phạm vi chưa rõ.
2. Mỗi câu hỏi kèm các lựa chọn gợi ý và lựa chọn bạn đề xuất.
3. Hỏi **từng câu một**, chờ PO trả lời rồi mới hỏi câu tiếp.

Phần B — Sau khi PO trả lời hết:
1. Ghi từng cặp hỏi/đáp vào mục "Clarifications", kèm FR bị ảnh hưởng.
2. **Sửa phần thân spec** theo câu trả lời. Người đọc spec không cần đọc mục Clarifications vẫn phải hiểu đúng.
3. Xóa các câu đã trả lời khỏi "Câu hỏi còn mở".
4. Đổi `status: clarifying`. PO sẽ tự đổi thành `approved` khi duyệt PR.

Câu trả lời của PO:
<PO trả lời trực tiếp trong phiên>
