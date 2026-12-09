---
tài liệu: Quy trình SDD 9 bước của dự án
nguồn: sdd-workspace.zip do Mon gửi ngày 2026-12-08 (bản đầy đủ: `/mnt/project-files/sdd-workspace/`)
updated: 2026-12-08
---

# Quy trình Spec-Driven Development — 9 bước

AI làm cả 9 bước, **người duyệt 5 bước** (1, 2, 3, 4, 7). Dự án có 1 người nên **Mon giữ cả 3 vai PO, Tech lead và QA**.

## Nguyên tắc

1. **File là nguồn sự thật.** Mỗi bước ghi kết quả ra file. Bước sau chỉ đọc file, không đọc lịch sử chat.
2. **Mỗi bước mở một phiên AI mới**, chỉ nạp đúng các file input của bước đó. Trong project này: mỗi bước = một thread mới.
3. **Mỗi bước có người duyệt = một Pull Request**, người giữ vai tương ứng approve.
4. **Test đã khoá thì không sửa** ở bước Implement. CODEOWNERS và CI (`lock-tests.yml`) bảo vệ quy tắc này.
5. **Truy vết bằng mã `FR-xxx`**: spec → task → test → báo cáo Converge.

## Bảng hợp đồng giữa các bước

| Bước | AI đóng vai | Đọc | Ghi | Người duyệt |
|---|---|---|---|---|
| 1 Specify | Chuyên viên phân tích nghiệp vụ | constitution, ý tưởng, `spec-template.md` | `spec.md` (`status: draft`) | PO |
| 2 Clarify | Reviewer nghiệp vụ | `spec.md` (+ `checklist.md` nếu quay lại từ bước 4) | `spec.md`: mục Clarifications + sửa thân spec, `status: clarifying` | PO (đổi `approved`) |
| 3 Plan | Kiến trúc sư | constitution, `spec.md` đã approved, `docs/adr/`, `plan-template.md`, `adr-template.md` | `plan.md`, `data-model.md`, `contracts/`, ADR mới | Tech lead |
| 4 Checklist | Kỹ sư QA | constitution, `spec.md`, `plan.md`, `checklist-template.md` | `checklist.md` (pass/fail) | QA |
| 5 Tasks | — | `spec.md`, `plan.md`, `data-model.md`, `contracts/`, `tasks-template.md` | `tasks.md` | AI tự làm |
| 6 Analyze | Reviewer độc lập | constitution, spec, plan, tasks, `analysis-template.md` | `analysis.md` | AI tự làm |
| 7 Test | Kỹ sư kiểm thử | constitution (mục Kiểm thử), `spec.md`, `contracts/`, `data-model.md` — **không** đọc tasks hay code | `tests/NNN-.../` | QA → **khoá test** |
| 8 Implement | Lập trình viên | constitution, plan, tasks, data-model, contracts, tests (+ converge report lần trước) | `src/`, tick `tasks.md` | AI tự làm |
| 9 Converge | Reviewer độc lập | `spec.md`, `src/`, kết quả test, `converge-report-template.md` — **không** đọc tasks | `converge-report.md` | AI tự làm |

**Vòng lặp:**
- Bước 4 không đạt → quay lại bước 2 sửa `spec.md`, rồi chạy lại từ bước 3.
- Bước 9 còn thiếu → `converge-report.md` là input cho lần chạy bước 8 tiếp theo.

## Yêu cầu chính của từng bước

**1 Specify.** Chỉ mô tả cái gì/vì sao. Mỗi FR có mã và ít nhất 1 AC Given/When/Then, có cả trường hợp lỗi. Không dùng từ mơ hồ nếu không có con số. Không tự giả định: ghi vào "Câu hỏi còn mở", ưu tiên câu hỏi dạng A/B/C. Có mục "Ngoài phạm vi".

**2 Clarify.** Tối đa 10 câu hỏi quan trọng nhất, xếp theo ảnh hưởng, kèm lựa chọn và đề xuất; hỏi từng câu một. Sau khi PO trả lời: ghi cặp hỏi/đáp vào "Clarifications" kèm FR bị ảnh hưởng, **sửa thân spec** để người đọc không cần đọc Clarifications vẫn hiểu đúng, xoá câu đã trả lời khỏi "Câu hỏi còn mở".

**3 Plan.** Ít nhất **3 phương án**, A là cách đơn giản nhất; bảng so sánh nêu nhược điểm thật. Chọn theo constitution và spec. Nêu dấu hiệu khi nào cần thiết kế phức tạp hơn. `data-model.md`, `contracts/` nếu có. Không thêm dependency ngoài danh sách. Mục **Phản biện** ≥ 5 điểm yếu. Trả lời: tải tăng 10 lần, một thành phần phụ thuộc lỗi, rollback thế nào. ADR cho quyết định toàn dự án. Bảng truy vết mọi FR/NFR.

**4 Checklist.** Điền checklist (S1–S7 spec, P1–P3 plan, T1–T2 khả năng kiểm thử), mỗi mục Đạt/Không đạt kèm trích dẫn. Phác thảo thử test cho từng AC. Liệt kê trường hợp biên spec chưa nói. **Không sửa spec/plan**, chỉ báo cáo.

**5 Tasks.** Task nhỏ (< 1 giờ làm của người), mỗi task gắn `FR-xxx`, ghi phụ thuộc, thứ tự, đánh dấu task song song. Không tạo task ngoài spec/plan.

**6 Analyze.** Ma trận FR → plan → task. Tìm yêu cầu thiếu task, task không thuộc yêu cầu nào, plan lệch spec, vi phạm constitution, thuật ngữ không thống nhất. Phân loại nghiêm trọng/trung bình/nhẹ. Lỗi ở tasks thì sửa luôn; lỗi ở spec/plan thì ghi lại cho người duyệt.

**7 Test.** Mỗi AC ≥ 1 test, tên chứa mã yêu cầu. Thêm test biên và lỗi (rỗng, quá dài, sai định dạng, trùng, không có quyền, gọi đồng thời). Test hành vi quan sát được, assert chặt. Lúc này test phải **fail**. In bảng FR → test. QA duyệt và merge → **khoá**.

**8 Implement.** Làm lần lượt task chưa tick; xong task thì chạy test liên quan, xanh thì tick. **Tuyệt đối không sửa/xoá/skip/nới lỏng test.** Nghi test sai → ghi "Nghi vấn về test" cuối `tasks.md`. Cần dependency mới hoặc đổi thiết kế → dừng, ghi "Đề xuất".

**9 Converge.** Kiểm tra `tests/` có bị sửa so với bản khoá không (có là lỗi nghiêm trọng). Đối chiếu từng FR/NFR với bằng chứng. Liệt kê phần thiếu (input cho bước 8) và phần làm thêm ngoài spec. `converged` chỉ khi mọi yêu cầu Must đạt và toàn bộ test xanh.

## Quy ước nhánh và PR

| Bước | Nhánh |
|---|---|
| 1–2 | `spec/NNN-ten` |
| 3 | `plan/NNN-ten` |
| 4–6 | `check/NNN-ten` |
| 7 | `test/NNN-ten` |
| 8–9 | `impl/NNN-ten` |

CI chặn mọi PR nhánh `impl/*` có sửa file trong `tests/`.

## Áp dụng cho dự án tic-tac-toe

- **Cấu trúc repo** theo bộ workspace: `.specify/` (constitution, templates, prompts), `specs/001-tic-tac-toe/`, `tests/001-tic-tac-toe/`, `docs/adr/`, `.github/`. Với Flutter, `src/` chính là `lib/` và test Dart nằm trong `test/`; khi tạo repo cần chỉnh `lock-tests.yml` và CODEOWNERS cho đúng đường dẫn test thật (xem câu hỏi Q16 trong README).
- **Trước khi có repo** (repo tạo ở task T-004): Mon duyệt bước 1–2 trong thread, mình ghi `approved_by`/`date` vào file; khi tạo repo thì commit các file đã duyệt làm mốc đầu tiên.
- **Cách chạy (Mon chọn 2026-12-08):** bước 1–6 làm 1 lần cho cả app; bước 7–9 lặp theo từng phase 1–5 (mỗi phase chỉ test các FR của phase đó), Converge cuối cùng cho toàn app.
- **Trạng thái hiện tại (2026-12-08):** bước 1 Specify xong (spec v0.1), bước 2 Clarify xong (Q1–Q15), spec v1.0 `approved` bởi Mon (PO) ngày 2026-12-08. Bước 3 Plan `approved` bởi Mon (Tech lead) ngày 2026-12-08 (`plan.md`, `data-model.md`, `contracts/`, ADR-0001 → 0006 accepted). Bước 4 Checklist xong (`checklist.md`, `result: fail`, Mon (QA) đã trả lời C1–C10, B1–B16). Bước 2 lần 2 xong: spec v1.1 `approved` bởi Mon (PO) ngày 2026-12-08. Bước 3 lần 2 (đồng bộ plan với spec v1.1) **approved** bởi Mon (Tech lead) ngày 2026-12-08 (ADR-0007 accepted); bản plan cũ ở `archive/plan-v1.0/`. Bước 4 lần 2 xong (`checklist.md` run 2, `result: fail` nhỏ, Mon (QA) đồng ý toàn bộ đề xuất D1–D8, E1–E5). Bước 2 lần 3 xong: spec v1.2 `approved` bởi Mon (PO) ngày 2026-12-08 (bản v1.1 ở `archive/spec-v1.1.md`). Bước 3 lần 3 (đồng bộ nhẹ plan với spec v1.2, không đổi thiết kế) **approved** bởi Mon (Tech lead) ngày 2026-12-08; bản plan v1.1 ở `archive/plan-v1.1/`. Bước 4 lần 3 xong: `checklist.md` run 3 `result: pass`, Mon (QA) duyệt ngày 2026-12-08 (bản lần 2 ở `archive/checklist-spec-v1.1.md`). Bước 5 Tasks xong: `tasks.md` viết lại theo template (bản nháp cũ ở `archive/tasks-draft-v0.4.md`), chờ Mon xem. Tiếp theo: bước 6 Analyze.
