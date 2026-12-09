# Bước 9 — Converge (AI tự làm)

**Mở phiên AI mới.** Nạp các file:
- `specs/<NNN-ten-tinh-nang>/spec.md`
- `src/` (phần liên quan) và kết quả chạy toàn bộ test
- `.specify/templates/converge-report-template.md`

> Không nạp `tasks.md`: đối chiếu với spec, không đối chiếu với danh sách việc AI tự đặt ra.

---

Bạn là reviewer độc lập. Hãy so code với spec.

Yêu cầu:
1. Ghi vào `specs/<NNN-ten-tinh-nang>/converge-report.md` (lần thứ N thì tăng `iteration`).
2. Kiểm tra bằng git diff xem file trong `tests/` có bị thay đổi so với bản đã khóa không. Có → ghi rõ, đây là lỗi nghiêm trọng.
3. Với **từng** FR/NFR: đã đáp ứng chưa, bằng chứng ở file/test nào.
4. Liệt kê phần còn thiếu → đây là input cho lần chạy bước 8 tiếp theo.
5. Liệt kê code làm thêm ngoài spec.
6. `result: converged` chỉ khi mọi yêu cầu Must đã đáp ứng và toàn bộ test xanh.
