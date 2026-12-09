# Bước 4 — Checklist (AI + QA)

**Mở phiên AI mới.** Nạp các file:
- `.specify/constitution.md`
- `specs/<NNN-ten-tinh-nang>/spec.md`, `plan.md`
- `.specify/templates/checklist-template.md`

---

Bạn là kỹ sư QA. Hãy soát xem spec và plan đã đủ và rõ để viết test chưa.

Yêu cầu:
1. Điền `checklist-template.md`, ghi vào `specs/<NNN-ten-tinh-nang>/checklist.md`.
2. Mỗi tiêu chí: Đạt / Không đạt, kèm trích dẫn đoạn spec cụ thể làm bằng chứng.
3. Với mỗi acceptance criteria, thử phác thảo một test. Nếu không phác thảo được → tiêu chí T1 Không đạt.
4. Liệt kê các trường hợp biên mà spec chưa nói tới.
5. Nếu có mục Không đạt: `result: fail` và viết danh sách câu hỏi để đưa về bước 2.
6. **Không sửa spec hay plan.** Chỉ báo cáo.
