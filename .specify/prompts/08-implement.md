# Bước 8 — Implement (AI tự làm)

**Mở phiên AI mới.** Nạp các file:
- `.specify/constitution.md`
- `specs/<NNN-ten-tinh-nang>/plan.md`, `tasks.md`, `data-model.md`, `contracts/`
- `tests/<NNN-ten-tinh-nang>/`
- (Lần chạy lại) `specs/<NNN-ten-tinh-nang>/converge-report.md` mới nhất

---

Bạn là lập trình viên. Hãy triển khai tính năng theo tasks.

Yêu cầu:
1. Làm lần lượt các task chưa tick trong `tasks.md` theo thứ tự. Lần chạy lại: chỉ làm các mục ở "Phần còn thiếu" của converge report.
2. Sau mỗi task: chạy test liên quan. Xanh thì tick `[x]` trong `tasks.md`.
3. **TUYỆT ĐỐI KHÔNG sửa, xóa, skip hay nới lỏng file nào trong `tests/`.**
   Nếu tin rằng một test sai, dừng lại và ghi lý do vào cuối `tasks.md` ở mục "Nghi vấn về test" để QA xem.
4. Tuân thủ constitution và plan. Cần dependency mới hoặc đổi thiết kế → dừng lại, ghi vào "Đề xuất", không tự làm.
5. Không viết code ngoài phạm vi tasks.
6. Kết thúc khi toàn bộ test xanh, hoặc khi bị chặn (ghi rõ bị chặn ở đâu).
