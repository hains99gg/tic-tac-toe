# Tic-tac-toe (iOS + Android)

App tic-tac-toe viết bằng Flutter, làm theo quy trình Spec-Driven Development (SDD) 9 bước. Dự án học tập, không phát hành lên store.

## Cấu trúc

```
.specify/                  constitution, templates, prompts cho 9 bước
.github/                   CI (ci.yml, lock-tests.yml), CODEOWNERS, mẫu PR
docs/adr/                  ADR-0001 … ADR-0007
specs/001-tic-tac-toe/     spec, plan, data-model, contracts/, checklist, tasks (+ tasks-guide), archive/
lib/                       mã nguồn (= src/ trong tài liệu quy trình)        ← tạo ở T-002
test/, integration_test/   test đã khoá (= tests/ trong tài liệu quy trình)  ← bước 7
```

**Lưu ý đường dẫn (ADR-0006):** prompt bước 7–9 nhắc `src/` và `tests/NNN-…/`; trong repo này `src/` = `lib/`, `tests/` = `test/` + `integration_test/`.

## Quy trình

Xem `specs/001-tic-tac-toe/process-9-steps.md`. Bước 1–6 làm 1 lần cho cả app; bước 7–9 lặp theo phase 1–5 (`specs/001-tic-tac-toe/tasks.md`). Nhánh: `test/001-tic-tac-toe-pN`, `impl/001-tic-tac-toe-pN`.

## Quy tắc khoá test

- CI `lock-tests` báo đỏ nếu PR từ nhánh `impl/*` sửa `test/` hoặc `integration_test/`.
- Nhánh `main` bật branch protection: bắt buộc PR, bắt buộc `lock-tests` và `ci` xanh trước khi merge.

## Bí mật

Repo public. `env.json`, `env.test.json` (URL, key Supabase) **không bao giờ commit**: đã nằm trong `.gitignore`, tạo tay trên mỗi máy. Cách chạy app và test sẽ bổ sung ở T-522.
