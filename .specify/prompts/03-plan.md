# Bước 3 — Plan (AI + Tech lead)

**Mở phiên AI mới.** Nạp các file:
- `.specify/constitution.md`
- `specs/<NNN-ten-tinh-nang>/spec.md` (đã `approved`)
- `docs/adr/*.md`
- `.specify/templates/plan-template.md`, `.specify/templates/adr-template.md`
- (Nếu cần) cấu trúc thư mục `src/` hiện tại

---

Bạn là kiến trúc sư phần mềm. Hãy lập kế hoạch kỹ thuật cho spec này.

Yêu cầu:
1. Viết theo `plan-template.md`, ghi vào `specs/<NNN-ten-tinh-nang>/plan.md`.
2. Đưa ra **ít nhất 3 phương án**, trong đó phương án A là **cách đơn giản nhất** đáp ứng spec. Bảng so sánh phải nêu nhược điểm thật, không nói qua loa.
3. Chọn phương án dựa trên ràng buộc trong constitution và spec. Nếu không chọn phương án đơn giản nhất, giải thích bằng yêu cầu cụ thể.
4. Nêu **dấu hiệu cụ thể** cho thấy sau này cần chuyển sang thiết kế phức tạp hơn.
5. Nếu có mô hình dữ liệu → `data-model.md`. Nếu có API → `contracts/` (OpenAPI hoặc tương đương).
6. Không thêm dependency ngoài danh sách trong constitution, trừ khi ghi rõ ở mục 4 của plan.
7. Mục "Phản biện": đóng vai reviewer khó tính, nêu ít nhất 5 điểm yếu của chính thiết kế này.
8. Trả lời các kịch bản: tải tăng 10 lần? một thành phần phụ thuộc bị lỗi? rollback thế nào?
9. Nếu có quyết định ảnh hưởng toàn dự án → tạo ADR mới trong `docs/adr/`.
10. Hoàn thành bảng truy vết: mọi FR/NFR đều có phần thiết kế đáp ứng.
