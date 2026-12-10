# Tic-tac-toe (iOS + Android)

App tic-tac-toe viết bằng Flutter, làm theo quy trình Spec-Driven Development (SDD) 9 bước. Dự án học tập, không phát hành lên store.

## Cấu trúc

```
.specify/                  constitution, templates, prompts cho 9 bước
.github/                   CI (ci.yml, lock-tests.yml), CODEOWNERS, mẫu PR
docs/adr/                  ADR-0001 … ADR-0007
specs/001-tic-tac-toe/     spec, plan, data-model, contracts/, checklist, tasks (+ tasks-guide), archive/
lib/                       mã nguồn (= src/ trong tài liệu quy trình)
test/, integration_test/   test đã khoá (= tests/ trong tài liệu quy trình)  ← bước 7
```

**Lưu ý đường dẫn (ADR-0006):** prompt bước 7–9 nhắc `src/` và `tests/NNN-…/`; trong repo này `src/` = `lib/`, `tests/` = `test/` + `integration_test/`.

## Quy trình

Xem `specs/001-tic-tac-toe/process-9-steps.md`. Bước 1–6 làm 1 lần cho cả app; bước 7–9 lặp theo phase 1–5 (`specs/001-tic-tac-toe/tasks.md`). Nhánh: `test/001-tic-tac-toe-pN`, `impl/001-tic-tac-toe-pN`.

## Quy tắc khoá test

- CI `lock-tests` báo đỏ nếu PR từ nhánh `impl/*` sửa `test/` hoặc `integration_test/`.
- Nhánh `main` bật branch protection: bắt buộc PR, bắt buộc `lock-tests` và `ci` xanh trước khi merge.

## Bí mật

Repo public. `env.json`, `env.test.json` (URL, key Supabase) **không bao giờ commit**: đã nằm trong `.gitignore`, tạo tay trên mỗi máy.

## Chạy app và test (T-522)

### Tạo `env*.json`

Ở gốc repo, chép `env.example.json` thành 2 file (đều đã bị `.gitignore` bỏ qua):

| File | Project Supabase | Khoá |
|---|---|---|
| `env.json` | `ttt-dev` (app chạy thật) | `SUPABASE_URL`, `SUPABASE_ANON_KEY` |
| `env.test.json` | `ttt-test` (chỉ cho test server) | như trên + `SUPABASE_SERVICE_ROLE_KEY` của **riêng** `ttt-test` |

Lấy giá trị ở dashboard Supabase → Project Settings → API Keys. `SUPABASE_ANON_KEY` dùng khoá publishable (`sb_publishable_…`) hoặc khoá `anon` cũ; `SUPABASE_SERVICE_ROLE_KEY` dùng khoá secret (`sb_secret_…`) hoặc khoá `service_role` cũ. Không bao giờ đưa khoá secret vào `env.json` hay vào app.

### Chạy app

```
flutter run --dart-define-from-file=env.json
```

Thiếu `env.json` thì 2 chế độ offline vẫn chạy; chỉ Chơi online báo "Máy chủ không phản hồi".

### Project Supabase bị tạm dừng

Project gói Free tự tạm dừng sau 7 ngày không dùng; khi đó online và test server lỗi kết nối. Vào dashboard Supabase, mở project, bấm **Restore project**, chờ vài phút cho tới khi trạng thái là Healthy rồi chạy lại.

### Áp dụng / rollback migration

File nằm trong `supabase/migrations/` và `supabase/rollback/`. Dashboard → SQL Editor → New query, dán **toàn bộ** nội dung từng file rồi Run, theo thứ tự:

- Áp dụng: `0001_init.sql` → `0002_cron.sql` (cần bật extension `pg_cron`; file tự `create extension if not exists`).
- Rollback: `0002_cron_down.sql` → `0001_init_down.sql` (xoá hết bảng và dữ liệu online).

Làm trên `ttt-test` trước, chạy test server xanh rồi mới làm trên `ttt-dev`.

### Chạy test

```
flutter test --exclude-tags server,perf                 # như CI, không cần mạng
flutter test --tags server --concurrency=1              # gọi ttt-test thật, cần env.test.json
flutter test integration_test/perf_infinite_test.dart -d <emulator> --tags perf   # đo hiệu năng
```

Test server dùng đăng nhập ẩn danh; phiên được lưu ở `build/server_test_sessions/` để lần sau dùng lại (Supabase giới hạn khoảng 30 lần đăng ký ẩn danh mỗi giờ mỗi IP). Nếu bị báo vượt giới hạn, chờ 1 giờ rồi chạy lại.
