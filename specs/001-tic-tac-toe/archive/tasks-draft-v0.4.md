---
feature: 001-tic-tac-toe
version: 0.4 (bản nháp sớm, khớp quy trình 9 bước)
status: Draft
updated: 2026-12-08
input: spec.md v0.4, plan.md v0.2 (nháp)
---

# Tasks — chia theo phase

**Ký hiệu:** 🪟 làm được trên Windows · 🍎 cần MacBook · 🪟🍎 cả hai · `[T]` = **bước 7**: viết test tự động từ spec (test phải fail), Mon (QA) duyệt PR rồi **khoá**; bước 8 không được sửa.

**Mốc đã chốt (Q2 – phương án A):** v0.1 = Phase 0–3 sau **3 ngày** (mọi chế độ offline trên 3×3 + âm thanh + giao diện sáng/tối). Toàn bộ phạm vi xong sau **7 ngày**.

**Nguyên tắc test (NFR-008):** mọi tính năng có test tự động, mỗi AC ít nhất 1 test, tên `test_FR_xxx_ACy_...`. Mon duyệt test case trước khi implement.

> **Bản nháp sớm.** `tasks.md` chính thức được AI tự sinh ở **bước 5 (Tasks)** theo `tasks-template.md` (bảng ID / Mô tả / Yêu cầu / Phụ thuộc / Trạng thái), sau khi plan được duyệt ở bước 3 và checklist đạt ở bước 4. Bản này dùng để ước lượng lịch và chia việc Windows/Mac.

**Khớp với quy trình 9 bước** (xem `process-9-steps.md`; Mon giữ vai PO, Tech lead, QA):

| Bước | Làm khi nào | Ai duyệt | Nhánh |
|---|---|---|---|
| 1 Specify | ✅ xong (spec v0.1) | Mon (PO) | `spec/001-tic-tac-toe` |
| 2 Clarify | ✅ xong — spec v1.0 `approved` (Mon, 2026-12-08) | Mon (PO) | `spec/001-tic-tac-toe` |
| 3 Plan | Sau khi spec approved, 1 lần cho cả app | Mon (Tech lead) | `plan/001-tic-tac-toe` |
| 4 Checklist | 1 lần; không đạt → quay lại bước 2 | Mon (QA) | `check/001-tic-tac-toe` |
| 5 Tasks | 1 lần, chia task theo phase bên dưới | AI tự làm | `check/001-tic-tac-toe` |
| 6 Analyze | 1 lần | AI tự làm | `check/001-tic-tac-toe` |
| 7 Test | **Lặp theo từng phase 1–5**: chỉ viết test cho các FR của phase đó (Mon đã chọn 2026-12-08) → Mon duyệt → **khoá** | Mon (QA) | `test/001-tic-tac-toe-pN` |
| 8 Implement | Theo phase, sau khi test của phase đã khoá | AI tự làm | `impl/001-tic-tac-toe-pN` |
| 9 Converge | Cuối mỗi phase (đối chiếu các FR của phase) và một lần cuối cho toàn app | AI tự làm | `impl/001-tic-tac-toe-pN` |

Mỗi bước chạy trong **một thread mới**, chỉ nạp đúng file input của bước đó. Repo GitHub được tạo ở Phase 0 (T-004) với cấu trúc của bộ `sdd-workspace` (`.specify/`, `specs/`, `tests/`, `docs/adr/`, `.github/`); các file đã duyệt trước đó được commit làm mốc đầu tiên.

---

## Phase 0 — Học Dart & chuẩn bị môi trường (ngày 1)

### 0A. Lộ trình Dart cho người biết JavaScript (≈ 4–5 giờ, 🪟🍎)

| Bước | Nội dung | So với JS | Thời gian |
|---|---|---|---|
| 1 | [dart.dev/language](https://dart.dev/language) + DartPad: biến `var/final/const`, kiểu tĩnh | `let/const`, nhưng có kiểu và kiểm tra lúc biên dịch | 45' |
| 2 | **Null safety**: `String?`, `!`, `??`, `?.` | Giống `?.`/`??` của JS nhưng bắt buộc | 30' |
| 3 | Class, constructor có tên, `final` field, `copyWith`, `==`/`hashCode` | Class ES6 nhưng chặt hơn | 45' |
| 4 | Collection: `List`, `Map`, `Set`, `.map().where().toList()`, records `(int, int)`, pattern matching `switch` | `Array.map/filter`; record ~ tuple | 45' |
| 5 | `Future`, `async/await`, `Stream`, `compute`/Isolate | `Promise` ≈ `Future`; `Stream` ≈ Observable; Isolate ≈ Web Worker | 45' |
| 6 | Flutter cơ bản: `StatelessWidget`/`StatefulWidget`, `build`, layout `Row/Column/Stack`, `setState` | Giống React component + state | 1 giờ |
| 7 | Riverpod: `Provider`, `NotifierProvider`, `ref.watch/read` | Giống React context + hook | 45' |
| 8 | `flutter_test`: `test()`, `expect`, `testWidgets`, `tester.tap`, `pump` | Giống Jest + React Testing Library | 30' |

Bài tập kiểm tra: viết hàm `checkWin` cho 3×3 trên DartPad kèm 3 test.

### 0B. Cài môi trường

| Mã | Việc | Máy |
|---|---|---|
| T-001 | Cài Flutter SDK (stable), Android Studio, tạo Android Emulator (API 34), `flutter doctor` xanh phần Android | 🪟 |
| T-002 | Cài Flutter cùng phiên bản, Xcode + iOS Simulator, CocoaPods, Android Studio; `flutter doctor` xanh hết | 🍎 |
| T-003 | Cài FVM trên cả 2 máy, chốt phiên bản trong `.fvmrc` | 🪟🍎 |
| T-004 | Tạo repo GitHub private, `flutter create tic_tac_toe --platforms=ios,android`, `.gitattributes`, `.gitignore` (env*.json), `analysis_options.yaml`, copy `constitution.md` + `specs/` + `docs/adr/` vào repo | 🪟 |
| T-005 | Clone về Mac, chạy app mẫu trên iOS Simulator; commit `ios/Podfile.lock` | 🍎 |
| T-006 | Tạo cấu trúc thư mục `lib/modules/...` theo plan 3.1 | 🪟 |

---

## Phase 1 — Lõi luật chơi + 2 người cùng máy trên 3×3 (ngày 2)

| Mã | Việc | FR | Máy |
|---|---|---|---|
| T-101 `[T]` | Unit test luật 3×3: lượt đầu X, ô đã có quân, 8 đường thắng, hòa, ván xong không đặt được, không có undo | FR-002 AC1–6 | 🪟 |
| T-102 | `game_core`: `Mark`, `Cell`, `GameState` bất biến, `checkWin(lastMove, k)` | FR-002 | 🪟 |
| T-103 `[T]` | Widget test: màn chính 3 chế độ + Cài đặt; chọn loại bàn; xác nhận rời ván | FR-001 | 🪟 |
| T-104 | Màn hình chính, màn chọn loại bàn (Vô hạn tạm khoá "Sắp có") | FR-001 | 🪟 |
| T-105 `[T]` | Widget test: hiển thị lượt, tô đường thắng, thông báo ai thắng (không có tỉ số), Ván mới có xác nhận giữa chừng, chạy không cần mạng | FR-004, FR-005 | 🪟 |
| T-106 | Widget bàn 3×3 + màn ván 2 người cùng máy | FR-004, FR-005 | 🪟 |
| T-107 | Chạy test + kiểm tra trên iOS Simulator, sửa lỗi riêng iOS (safe area) | — | 🍎 |

## Phase 2 — Cài đặt: theme + âm thanh (ngày 3, sáng)

| Mã | Việc | FR | Máy |
|---|---|---|---|
| T-201 `[T]` | Test: theme mặc định theo hệ thống, đổi theo hệ thống khi đang mở, Sáng/Tối cố định, lưu sau khởi động lại; âm thanh mặc định bật, tắt có hiệu lực ngay, lưu lại; Cài đặt mở từ ván không mất ván | FR-013, 014, 015 | 🪟 |
| T-202 | `settings`: `SettingsRepository` (shared_preferences) + `SettingsNotifier` | FR-013–015 | 🪟 |
| T-203 | Theme Material 3 sáng/tối, `themeMode` theo cài đặt | FR-014 | 🪟 |
| T-204 `[T]` | Test âm thanh: đặt quân hợp lệ phát `place`, không hợp lệ không phát; bảng đầy đủ `outcomeSound` (thắng → vui, thua → buồn, hòa → trung tính cho cả 2, 2 người cùng máy có người thắng → vui); tắt âm thì không phát gì; audio context "ambient" | FR-012 | 🪟 |
| T-205 | Chọn 4 âm thanh CC0 (đặt quân kiểu quân cờ gỗ, thắng vui, thua buồn, hòa trung tính) → **Mon nghe thử và chọn**; `SoundService` + CREDITS | FR-012 | 🪟 |
| T-206 | Kiểm tra trên iOS: nút im lặng (kiểm tra tay duy nhất), Dark Mode | FR-012 AC6 | 🍎 |

## Phase 3 — Đấu với máy trên 3×3 (ngày 3, chiều) → **v0.1**

| Mã | Việc | FR | Máy |
|---|---|---|---|
| T-301 `[T]` | Test AI: Dễ chỉ đi ô trống; Trung bình thắng ngay/chặn; Khó không bao giờ thua (duyệt toàn bộ cây) | FR-006 AC2–4 | 🪟 |
| T-302 | `ai_3x3.dart`: random / heuristic / minimax | FR-006 | 🪟 |
| T-303 `[T]` | Widget test: chọn mức + đi trước/sau, máy đi sau 0,3–0,8s, khoá bàn khi máy nghĩ, âm thanh thắng/thua đúng phía người chơi | FR-006 AC1, AC5, FR-012 | 🪟 |
| T-304 | Màn chọn mức khó, controller đấu máy | FR-006 | 🪟 |
| T-305 | Kiểm tra toàn bộ v0.1 trên iOS + Android, tag `v0.1` | — | 🍎 |

## Phase 4 — Bàn vô hạn: offline + AI (ngày 4–5)

| Mã | Việc | FR | Máy |
|---|---|---|---|
| T-401 `[T]` | Unit test: 5 thắng, 6 thắng, 4 chưa thắng, 4 hướng, giới hạn ±10 000; tạo `win_cases.json` dùng chung | FR-003 AC2–4, AC8 | 🪟 |
| T-402 | `InfiniteBoard` (Map thưa), `checkWin` k=5 | FR-003 | 🪟 |
| T-403 `[T]` | Widget test: căn giữa (0,0), vuốt không đặt quân, chạm thì đặt, giới hạn zoom, nút Về nước cuối | FR-003 AC1, AC5–7 | 🪟 |
| T-404 | Widget bàn vô hạn: `CustomPainter` vẽ vùng nhìn thấy + pan/zoom; mở khoá cho 2 người cùng máy | FR-003, FR-005 | 🪟 |
| T-405 `[T]` | Test AI vô hạn: luôn thắng ngay; Trung bình luôn chặn bốn/ba mở; `infinite_puzzles.json` (≥ 20 thế) Khó ≥ 90%; tự đấu 50 ván Khó vs Trung bình ≥ 80%; ≤ 1,5s | FR-007 | 🪟 |
| T-406 | `ai_infinite.dart`: ứng viên, hàm đánh giá, 3 mức, alpha-beta + iterative deepening, `compute` | FR-007 | 🪟 |
| T-407 `[T]` | `integration_test` hiệu năng: cuộn bàn 300 quân, AI không làm giật UI | NFR-005, FR-007 AC6 | 🪟🍎 |

## Phase 5 — Online trong phòng (ngày 6–7)

| Mã | Việc | FR | Máy |
|---|---|---|---|
| T-501 | Tạo **2 project Supabase Free** (`ttt-dev` để chạy app, `ttt-test` cho test tự động), bật Anonymous Sign-ins, bật `pg_cron`; tạo `env.json` + `env.test.json` trên cả 2 máy | — | 🪟🍎 |
| T-502 | Migration `0001_init.sql` + `0001_init_down.sql` (bảng, RLS, cột `last_seen`) | FR-008–010 | 🪟 |
| T-503 `[T]` | Test server tự động với 2 client ẩn danh: tạo/vào phòng, mã sai/đầy/đã xong, chủ phòng đi trước, sai lượt, ô đã có, ván xong, kết quả do server, `win_cases.json`, đầu hàng, rời phòng = thua, rời hết → phòng bị xoá ngay, hết heartbeat → job dọn xoá phòng, chơi lại → người thua đi trước, hòa → người đi sau đi trước | FR-008–011 | 🪟 |
| T-504 | RPC: `create_room`, `join_room`, `make_move` (check thắng PL/pgSQL), `resign`, `request_rematch`, `heartbeat`, `leave_room`; job `pg_cron` dọn phòng | FR-008–011 | 🪟 |
| T-505 `[T]` | Unit test `OnlineGameController` (repository giả): nhận nước đối thủ, optimistic + gỡ quân khi lỗi, đối thủ offline, vào lại phòng, chờ đối thủ đồng ý chơi lại, âm thanh thắng/thua đúng phía | FR-008–012 | 🪟 |
| T-506 | `SupabaseRoomRepository` (RPC + Realtime + Presence + heartbeat 30s) | FR-008–010 | 🪟 |
| T-507 | UI: tên hiển thị, Tạo phòng (sao chép mã), Vào phòng, phòng chờ, ván online, Đầu hàng, Rời phòng, Chơi lại | FR-008–011 | 🪟 |
| T-508 | Chạy thử iOS Simulator ↔ Android Emulator (bổ sung cho test tự động, không thay thế) | — | 🍎 |

## Phase 6 — Hoàn thiện (ngày 7, tối)

| Mã | Việc | Máy |
|---|---|---|
| T-601 `[T]` | `integration_test` luồng chính offline trên emulator | 🪟🍎 |
| T-602 | Rà ma trận FR/AC ↔ test: mọi AC có test tự động (ngoại lệ duy nhất FR-012 AC6) | 🪟 |
| T-603 | README: cách chạy, tạo env.json, restore Supabase khi bị tạm dừng | 🪟 |

## Lịch 7 ngày

| Ngày | Ban ngày — Windows | Buổi tối — Mac |
|---|---|---|
| 1 | Bước 3–6 (plan, checklist, tasks, analyze) + học Dart (0A), T-001, T-004, T-006 | T-002, T-003, T-005 |
| 2 | Phase 1 (bước 7 test → Mon duyệt/khoá → bước 8 code → bước 9) | T-107 |
| 3 | Phase 2 + Phase 3 | T-206, T-305 → **v0.1** |
| 4 | Phase 4: luật + bàn vô hạn (T-400 → T-404) | Kiểm tra bàn vô hạn trên iOS |
| 5 | Phase 4: AI vô hạn (T-405 → T-407) | T-407 trên iOS |
| 6 | Phase 5: Supabase + RPC + test server (T-500 → T-504) | Sửa lỗi, đọc tài liệu Realtime |
| 7 | Phase 5: app online (T-505 → T-507) | T-508, Phase 6 |

Lịch này sát (ước lượng ban đầu 8–9 ngày). Nếu trễ, phần cắt đầu tiên là tinh chỉnh AI vô hạn mức Khó và test hiệu năng; v0.1 sau ngày 3 vẫn là mốc an toàn.
