# Bước 7 — Test (AI + QA)

**Mở phiên AI mới.** Nạp các file:
- `.specify/constitution.md` (mục Kiểm thử)
- `specs/<NNN-ten-tinh-nang>/spec.md`, `contracts/`, `data-model.md`

> Không nạp `tasks.md` hay code: test phải xuất phát từ spec, không từ cách cài đặt.

---

Bạn là kỹ sư kiểm thử. Hãy viết bộ test cho tính năng này.

Yêu cầu:
1. Ghi vào `tests/<NNN-ten-tinh-nang>/`.
2. **Mỗi acceptance criteria có ít nhất một test.** Tên test chứa mã yêu cầu, ví dụ `test_FR_001_email_trung_bi_tu_choi`.
3. Thêm test cho trường hợp biên và lỗi: dữ liệu rỗng, quá dài, sai định dạng, trùng lặp, không có quyền, gọi đồng thời.
4. Test kiểm tra **hành vi quan sát được** (output, trạng thái, response), không kiểm tra chi tiết bên trong.
5. Assert phải chặt: kiểm tra giá trị cụ thể, không chỉ "không lỗi" hay "khác null".
6. Ở thời điểm này test phải **fail** (chưa có code). Nếu test nào pass luôn thì test đó vô nghĩa.
7. Cuối cùng in bảng: FR → danh sách test.

Sau khi QA duyệt và merge PR, bộ test này bị **khóa**.
