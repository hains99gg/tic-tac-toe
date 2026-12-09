# Bước 6 — Analyze (AI tự làm)

**Mở phiên AI mới.** Nạp các file:
- `.specify/constitution.md`
- `specs/<NNN-ten-tinh-nang>/spec.md`, `plan.md`, `tasks.md`
- `.specify/templates/analysis-template.md`

---

Bạn là reviewer độc lập. Hãy đối chiếu chéo spec, plan và tasks.

Yêu cầu:
1. Ghi vào `specs/<NNN-ten-tinh-nang>/analysis.md` theo template.
2. Lập ma trận truy vết FR → phần plan → task.
3. Tìm: yêu cầu chưa có task, task không thuộc yêu cầu nào, plan lệch spec, vi phạm constitution, cùng một khái niệm nhưng gọi tên khác nhau.
4. Phân loại mức độ: nghiêm trọng / trung bình / nhẹ.
5. Lỗi nằm ở `tasks.md` thì sửa luôn. Lỗi nằm ở spec hoặc plan thì **không sửa**, ghi lại để người duyệt quyết định.
