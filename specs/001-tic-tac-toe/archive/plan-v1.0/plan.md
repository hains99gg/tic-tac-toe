---
feature: 001-tic-tac-toe
spec_version: spec.md v1.0 (approved bởi Mon, 2026-12-08)
status: approved         # draft | approved
approved_by: Mon (Tech lead)
date: 2026-12-08
---

# Plan: App Tic-tac-toe (iOS + Android)

> Bước 3 của quy trình SDD. Input: `constitution.md` v0.1, `spec.md` v1.0, `plan-template.md`, `adr-template.md`.
> Trong repo, file này nằm ở `specs/001-tic-tac-toe/plan.md`; ADR nằm ở `docs/adr/`. Thư mục `sdd-plan/adr/` là bản chờ duyệt của các ADR đó.
> Bản nháp sớm trước khi có quy trình 9 bước được lưu ở `archive/plan-draft-v0.2.md` (chỉ để tham khảo, không còn hiệu lực).

Các file đi kèm:

| File | Nội dung |
|---|---|
| [data-model.md](data-model.md) | Mô hình dữ liệu trong app (Dart) và trên server (PostgreSQL), quy tắc hợp lệ, trạng thái phòng |
| [contracts/game-core-api.md](contracts/game-core-api.md) | API công khai của các module Dart: luật chơi, AI, cài đặt, âm thanh, kiểm tra input |
| [contracts/online-rpc.md](contracts/online-rpc.md) | Hợp đồng 7 hàm RPC trên Supabase: input, output, mã lỗi, quy tắc |
| [contracts/realtime.md](contracts/realtime.md) | Kênh realtime, Presence, heartbeat, dọn phòng |
| [contracts/test-fixtures.md](contracts/test-fixtures.md) | Định dạng bộ test vector dùng chung cho Dart và server |
| [adr/](adr/) | ADR-0001 → ADR-0006 |

## 1. Tóm tắt cách làm

Một app **Flutter** duy nhất cho iOS và Android, chia module theo nghiệp vụ (modular monolith). Luật chơi và AI là **Dart thuần**, không phụ thuộc Flutter, nên test được độc lập và chạy AI trong Isolate để UI không giật. Hai chế độ offline (đấu máy, 2 người cùng máy) không cần mạng và không khởi tạo backend. Chế độ online dùng **Supabase Free** mà không có server riêng: mọi thay đổi ván online đi qua **hàm PostgreSQL (RPC)**, server kiểm tra lượt, ô, kết quả; client chỉ được đọc (RLS) và nhận cập nhật bằng Realtime trên **một dòng `rooms`**. Phòng trống bị xoá ngay khi người cuối rời, hoặc bởi job `pg_cron` khi hết nhịp heartbeat.

## 2. Phương án đã cân nhắc

Phần offline (luật, AI, UI, cài đặt) gần như không có lựa chọn thật: Flutter + Dart thuần là cách đơn giản nhất (ADR-0001, ADR-0002). Quyết định khó là **ai làm trọng tài cho ván online** (FR-009 AC2–AC4 bắt buộc server quyết định), nên các phương án khác nhau ở phần đó.

| Phương án | Ưu điểm | Nhược điểm | Độ phức tạp |
|---|---|---|---|
| **A. Supabase "server mỏng trong Postgres"**: bảng `rooms`/`moves`, RLS chỉ cho đọc, 7 hàm RPC PL/pgSQL `security definer` làm trọng tài, Realtime Postgres Changes trên dòng `rooms` + Presence, `pg_cron` dọn phòng | Không phải viết, deploy hay giữ server nào; miễn phí; đúng PostgreSQL trong constitution; migration + rollback bằng file SQL; mọi kiểm tra nằm trong 1 transaction có khoá dòng nên không có tranh chấp; ít thành phần nhất | **Luật thắng phải viết 2 lần** (Dart cho offline, PL/pgSQL cho online) và có thể lệch nhau; Mon phải học thêm PL/pgSQL; khó debug hơn Dart (chỉ có log trên dashboard); test server cần project Supabase thật trên mạng (không có Docker thì không chạy local được); project free tự tạm dừng sau 7 ngày không dùng | **Thấp** |
| B. Supabase + **Edge Functions** (TypeScript/Deno) làm trọng tài, client nhận cập nhật qua Realtime Broadcast | Viết logic bằng TypeScript, Mon đã quen JS; log và debug dễ hơn PL/pgSQL; vẫn miễn phí (500k lượt gọi/tháng) | Luật thắng thành **bản thứ 3** ở ngôn ngữ thứ 3, và vẫn cần DB để lưu trạng thái cho việc vào lại phòng; thêm toolchain Deno + deploy function; cold start vài trăm ms mỗi nước làm sát giới hạn ≤ 1 s (FR-009 AC1); chống ghi đồng thời phải tự làm; nhiều thành phần hơn A | Trung bình |
| C. **Server Dart tự viết** (`shelf` + WebSocket) dùng chung package `game_core` với app, host trên gói free (Render/Fly/Cloud Run) | **Một bản luật duy nhất** cho offline và online; toàn bộ là Dart; trạng thái ván trong bộ nhớ, rất nhanh | Render free ngủ sau 15 phút, khởi động lại 30–60 s → vỡ FR-008 AC2 (≤ 2 s); Cloud Run/Fly đòi thẻ thanh toán (rủi ro NFR-003); phải tự làm danh tính, vào lại phòng, dọn phòng, lưu trạng thái khi server khởi động lại; thêm 4–6 dependency chưa được duyệt; vượt xa 7 ngày với người mới học Dart | Cao |
| D. (Loại) Client tự quyết: Realtime Broadcast thuần, hoặc Firebase Spark chỉ dùng Security Rules | Đơn giản và nhanh nhất | **Không đạt spec**: client sửa được kết quả, không có server xác định thắng thua (FR-009 AC2, AC4). Firebase Spark không có Cloud Functions; viết luật 5 quân liên tiếp bằng Security Rules là không khả thi | — |

**Chọn: A.** **Lý do:** phương án đơn giản nhất vẫn đáp ứng FR-009 (server quyết định); chi phí 0đ (NFR-003); dùng PostgreSQL và migration/rollback đúng constitution mục 2 và 5; không thêm dependency ngoài các package đã duyệt. Nhược điểm lớn nhất (luật thắng 2 bản) được khoá bằng bộ test vector chung chạy cho cả Dart và server (`contracts/test-fixtures.md`).

**Dấu hiệu cần chuyển sang phương án phức tạp hơn:**
- Có thêm **luật thứ 2 phải chạy trên server** (ví dụ "chặn 2 đầu" trong mục Ngoài phạm vi), hoặc lần thứ 2 phát hiện Dart và SQL lệch nhau → cân nhắc C (một bản luật) hoặc B.
- Cần **hẹn giờ mỗi nước** hay logic chạy theo thời gian trên server (hiện ngoài phạm vi) → Postgres không hợp, chuyển B hoặc C.
- **> 100 phòng chơi cùng lúc** (≈ 200 kết nối Realtime, giới hạn gói Free) hoặc p95 thời gian nhận nước > 1 s → đổi Postgres Changes sang Broadcast phát từ trigger DB, sau đó mới tính tới gói trả phí.
- Hạn mức Realtime gói Free (tin nhắn/tháng, 100 tin/giây) dùng > 70% → giảm tần suất heartbeat/Presence trước khi đổi kiến trúc.

## 3. Thiết kế

### 3.1 Module

Mỗi module chỉ gọi module khác qua API công khai (file `<module>.dart` export); không đọc thẳng dữ liệu của module khác (constitution mục 2).

| Module | Nội dung | Được phụ thuộc vào | Flutter? |
|---|---|---|---|
| `game_core` | `Mark`, `Cell`, `BoardType`, `GameState`, luật 3×3 và vô hạn, kiểm tra thắng/hòa, giới hạn toạ độ | — | **Không** (Dart thuần) |
| `ai` | AI 3×3 (Dễ / Trung bình / Khó minimax), AI vô hạn (heuristic + alpha-beta có giới hạn thời gian) | `game_core` | **Không** |
| `settings` | `AppSettings`, lưu/đọc bằng `shared_preferences`, kiểm tra tên hiển thị | — | Có |
| `sound` | `SoundService` bọc `audioplayers`; hàm thuần `outcomeSound(...)` | `settings`, `game_core` | Có |
| `board_ui` | Widget bàn 3×3, bàn vô hạn (pan/zoom, vẽ vùng nhìn thấy), tô đường thắng | `game_core` | Có |
| `local_play` | Màn chính, chọn chế độ/bàn/mức, controller đấu máy và 2 người cùng máy | `game_core`, `ai`, `board_ui`, `sound` | Có |
| `online` | `OnlineRepository` (interface) + `SupabaseOnlineRepository`, controller phòng, màn tạo/vào phòng/ván online | `game_core`, `board_ui`, `sound`, `settings` | Có; **chỉ module này import `supabase_flutter`** |
| `app` | `main.dart`, theme sáng/tối, điều hướng (Navigator mặc định), `ProviderScope` | tất cả | Có |

API chi tiết: `contracts/game-core-api.md`.

### 3.2 Cấu trúc repo

```
tic_tac_toe/
├─ .specify/               constitution, templates, prompts (bộ sdd-workspace)
├─ .github/                CODEOWNERS, workflows/lock-tests.yml, workflows/ci.yml
├─ docs/adr/               ADR-0001 … ADR-0006
├─ specs/001-tic-tac-toe/  spec, plan, data-model, contracts/, checklist, tasks, analysis, converge-report
├─ lib/                    (= src/ của quy trình, ADR-0006)
│  ├─ main.dart
│  ├─ app/
│  └─ modules/{game_core,ai,settings,sound,board_ui,local_play,online}/
├─ test/                   unit + widget test (khoá ở bước 7)
│  ├─ fixtures/            win_cases.json, infinite_puzzles.json
│  └─ server/              test gọi Supabase project test thật (tag `server`)
├─ integration_test/       luồng chính + hiệu năng trên emulator (khoá ở bước 7)
├─ supabase/
│  ├─ migrations/          0001_init.sql, 0002_cron.sql
│  └─ rollback/            0001_init_down.sql, 0002_cron_down.sql
├─ assets/sounds/          place, win, lose, draw + CREDITS.md
├─ env.example.json        mẫu, giá trị giả
└─ .fvmrc, .gitattributes, .gitignore, analysis_options.yaml, dart_test.yaml
```

### 3.3 Luồng chính

**Offline (đấu máy, 2 người cùng máy):**

```mermaid
sequenceDiagram
  participant U as Người chơi
  participant UI as board_ui
  participant C as LocalGameController
  participant G as game_core
  participant AI as ai (Isolate)
  participant S as SoundService
  U->>UI: chạm ô (onTapUp, không phải vuốt)
  UI->>C: play(cell)
  C->>G: state.play(cell)
  alt hợp lệ
    G-->>C: GameState mới
    C->>S: place
    opt ván kết thúc
      C->>S: outcomeSound(result, mode, mySide)
    end
    opt đến lượt máy
      C->>C: khoá bàn, chờ 0,3–0,8 s
      C->>AI: compute(chooseMove, state)
      AI-->>C: cell
      C->>G: state.play(cell)
      C->>S: place (+ âm kết quả nếu hết ván)
    end
  else không hợp lệ
    G-->>C: MoveRejection (không đổi lượt, không âm thanh)
  end
```

**Online:**

```mermaid
sequenceDiagram
  participant A as Máy A (chủ phòng)
  participant DB as Supabase (RPC + Postgres)
  participant RT as Realtime
  participant B as Máy B
  A->>DB: create_room(board_type, name)
  DB-->>A: room_state (code, status=waiting)
  B->>DB: join_room(code, name)
  DB-->>B: room_state (status=playing)
  DB-->>RT: UPDATE rooms
  RT-->>A: room_state mới → vào ván
  A->>A: đặt quân lạc quan
  A->>DB: make_move(room_id, x, y, expected_seq)
  DB->>DB: khoá dòng, kiểm tra lượt/ô/bàn, ghi moves, tính thắng/hòa, cập nhật rooms
  DB-->>A: room_state (xác nhận)
  DB-->>RT: UPDATE rooms (last_move, move_count, result)
  RT-->>B: room_state → vẽ quân, phát âm thanh
  Note over A,B: Gửi lỗi → A gỡ quân, báo "Gửi thất bại, thử lại"
```

Điểm thiết kế chính của phần online (chi tiết ở `contracts/`):
- **Một sự kiện realtime duy nhất:** client chỉ nghe `UPDATE` trên dòng `rooms` của mình. Dòng này chứa `move_count` và `last_move`; nếu `move_count` nhảy quá 1 (lỡ sự kiện) thì client tải lại `moves`. Không phải ghép 2 luồng sự kiện.
- **Ghi chỉ qua RPC:** RLS chỉ có policy `select` cho người chơi trong phòng; không có policy `insert/update/delete`, nên client bị sửa code cũng không ghi thẳng được.
- **Chống ghi trùng/đồng thời:** `make_move` khoá dòng `rooms` (`for update`) và nhận `expected_seq`; gửi lại đúng nước đã được ghi thì trả về trạng thái hiện tại thay vì báo lỗi.
- **Vào lại phòng (FR-010 AC2):** danh tính ẩn danh Supabase lưu trên máy; `join_room` với mã phòng mình đang ở trả về trạng thái hiện tại.
- **Đối thủ offline (FR-010 AC1):** Realtime Presence.
- **Dọn phòng (FR-010 AC5–AC6):** đường chính là `leave_room` xoá ngay khi người cuối rời; đường dự phòng là heartbeat 20 s + job `pg_cron` mỗi phút xoá phòng mà mọi người chơi đều im quá 90 s → chậm nhất ≈ 150 s (< 3 phút).

### 3.4 Bàn vô hạn (FR-003, NFR-005)
- Quân lưu thưa `Map<Cell, Mark>`; không cấp phát lưới.
- Widget dùng `InteractiveViewer.builder` (có sẵn trong Flutter SDK) + `CustomPainter` chỉ vẽ các ô trong vùng nhìn thấy. Ô gốc 40 px, `minScale` 0.5, `maxScale` 2.0 → ô hiển thị 20–80 px (AC5).
- Đặt quân bằng `onTapUp`, đổi toạ độ màn hình sang toạ độ ô bằng ma trận nghịch đảo; Flutter tự huỷ tap khi cử chỉ đã thành vuốt (AC6).
- Mở ván căn giữa ô (0,0) (AC1). Nút "Về nước cuối" animate tới nước cuối (AC7). Ô ngoài ±10 000 bị `game_core` từ chối (AC8).

### 3.5 AI (FR-006, FR-007)
- **3×3:** Dễ = ngẫu nhiên ô trống. Trung bình = thắng ngay → chặn → ngẫu nhiên. Khó = minimax đầy đủ có ghi nhớ (≤ 9! nút, tức thì).
- **Vô hạn:** ứng viên = ô trống cách quân có sẵn ≤ 2 ô (bàn trống → (0,0), xem mục 9). Hàm đánh giá chấm mẫu trên các đoạn 5 ô đi qua ứng viên (năm > bốn mở > bốn bị chặn ≈ ba mở > …), cộng điểm tấn công + phòng thủ. Mọi mức: có nước thắng ngay thì đi luôn (AC2). Dễ/Trung bình đúng như AC3/AC4. Khó = alpha-beta + iterative deepening, giữ 10 ứng viên tốt nhất mỗi tầng, ngân sách **1,0 s** (dư 0,5 s cho AC6 ≤ 1,5 s).
- AI là hàm thuần `chooseMove(GameState) → Cell`, nhận `Random` có seed và `AiLimits` (thời gian hoặc độ sâu cố định) để test lặp lại được và chạy nhanh. Controller gọi qua `compute()` (Isolate) để UI vẫn cuộn/chạm được (AC6).
- Độ trễ 0,3–0,8 s (FR-006 AC5) do controller thêm, lấy từ `Random` tiêm vào; test dùng đồng hồ giả của `flutter_test`.

### 3.6 Âm thanh (FR-012, FR-013)
- `SoundService` có 4 hiệu ứng `place`, `win`, `lose`, `draw`. `place` dùng `AudioPool` của `audioplayers` để trễ thấp (≤ 100 ms, AC1); nạp sẵn khi mở app.
- Một chỗ gọi duy nhất trong mỗi controller: quân được **chấp nhận** → `place`; ván kết thúc → `outcomeSound(result, mode, mySide)` (hàm thuần, test hết bảng trường hợp).
- Công tắc tắt → service không phát gì. iOS dùng audio context `ambient` để tôn trọng nút im lặng (AC6); Android theo âm lượng media. Không rung.
- File âm thanh CC0 (Kenney.nl hoặc Freesound lọc CC0), nguồn ghi ở `assets/sounds/CREDITS.md` (AC8). Mon nghe thử và chọn.

### 3.7 Giao diện và cài đặt (FR-001, FR-014, FR-015)
- Material 3, `ColorScheme.fromSeed` sáng/tối; `MaterialApp.themeMode` theo `AppSettings.themePreference` (mặc định `system`; Flutter tự đổi khi hệ thống đổi). Màu chữ, quân X/O chọn để tương phản ≥ 4.5:1 ở cả 2 chế độ; widget test tính tỉ lệ tương phản từ `ColorScheme`.
- Cài đặt mở bằng `Navigator.push` đè lên màn ván nên ván không mất (FR-015 AC2).
- Điều hướng bằng Navigator mặc định (≈ 8 màn), không thêm package router.

### 3.8 Cấu hình và secret (NFR-004)
- `env.json` (gitignore) chứa `SUPABASE_URL`, `SUPABASE_ANON_KEY`; chạy `flutter run --dart-define-from-file=env.json`. `env.test.json` cho project test, có thêm `SUPABASE_SERVICE_ROLE_KEY` của **riêng project test** để test gọi `cleanup_stale_rooms` (khoá này là secret thật, chỉ nằm trên máy, không bao giờ dùng trong app). Commit `env.example.json` giá trị giả.
- Supabase chỉ khởi tạo khi người chơi vào chế độ online lần đầu, nên thiếu `env.json` hoặc mất mạng không ảnh hưởng chế độ offline (NFR-002).

### 3.9 Mô hình dữ liệu và hợp đồng
- **Mô hình dữ liệu:** xem `data-model.md`.
- **API / hợp đồng:** xem `contracts/`.

> Lưu ý cho bước 7: bước Test chỉ đọc `spec.md`, `data-model.md`, `contracts/` (không đọc plan). Vì vậy mọi tên hàm, enum, mã lỗi, khoá lưu trữ và điểm tiêm phụ thuộc mà test cần đều được ghi trong `data-model.md` và `contracts/`.

### 3.10 Chiến lược kiểm thử

| Lớp | Cách test | Yêu cầu |
|---|---|---|
| Luật chơi | Unit test Dart thuần | FR-002, FR-003 AC2–4, AC8, FR-004 |
| AI | Unit test có seed; Khó 3×3 duyệt toàn bộ cây; vô hạn dùng `infinite_puzzles.json` + 50 ván tự đấu ở chế độ độ sâu cố định | FR-006, FR-007 |
| Cài đặt, theme, âm thanh | Unit + widget test, `SharedPreferences.setMockInitialValues`, `SoundService` giả (mocktail), `platformDispatcher.platformBrightnessTestValue` | FR-012 – FR-015 |
| UI | Widget test | FR-001, FR-003 AC1, AC5–7, FR-004, FR-005, FR-006 AC1, AC5 |
| Online phía app | Unit test controller với `OnlineRepository` giả (mocktail) | FR-008 – FR-011 phía client, FR-009 AC5 |
| Online phía server | Test Dart tạo 2 client Supabase ẩn danh gọi RPC thật trên project **ttt-test**; dọn phòng gọi thẳng `cleanup_stale_rooms(interval)` thay vì chờ cron | FR-008 – FR-011, FR-009 AC2–4, FR-010 AC4–6 |
| Dart = SQL | `win_cases.json` chạy qua `game_core` và qua `make_move` | FR-003, FR-009 AC4 |
| Hiệu năng | `integration_test` trên emulator: cuộn bàn 300 quân, đo khung hình; AI Khó ≤ 1,5 s | NFR-005, FR-007 AC6 |

- Tên test: `test('test_FR_002_AC3_<mo_ta>', ...)` (constitution mục 6).
- `dart_test.yaml` khai báo tag `server` và `perf`; CI chạy `flutter test --exclude-tags server,perf`; test server chạy tay trên máy có `env.test.json`.
- Kiểm tra tay duy nhất: nghe thật khi gạt nút im lặng iOS (FR-012 AC6); test tự động chỉ kiểm tra audio context là `ambient`.

### 3.11 Làm việc trên 2 máy (ADR-0005)
- Windows (ban ngày): code Dart, unit/widget test, Android Emulator, Supabase. Mac (buổi tối): iOS Simulator, phần riêng iOS, test online iOS ↔ Android.
- GitHub private, push cuối mỗi buổi; FVM `.fvmrc` cùng phiên bản Flutter; `.gitattributes` ép LF; commit `pubspec.lock` và `ios/Podfile.lock`; `env*.json` tạo tay trên mỗi máy.

### 3.12 Thứ tự phase (để bước 5 chia task)

| Phase | Nội dung | FR | Mốc |
|---|---|---|---|
| 0 | Môi trường 2 máy, repo, khung module, CI | — | Ngày 1 |
| 1 | `game_core` 3×3, màn chính, 2 người cùng máy 3×3 | FR-001, 002, 004, 005 | Ngày 2 |
| 2 | Cài đặt, theme, âm thanh | FR-012 – 015 | Ngày 3 |
| 3 | AI 3×3 | FR-006 | Ngày 3 → **v0.1 offline 3×3** |
| 4 | Bàn vô hạn + AI vô hạn | FR-003, 007, NFR-005 | Ngày 4–5 |
| 5 | Online | FR-008 – 011 | Ngày 6–7 |

## 4. Dependency mới

Mon đã duyệt 4 package app + 1 dev ở bước Clarify (Q10). Phiên bản dưới đây là ràng buộc tối thiểu (kiểm tra trên pub.dev ngày 2026-12-08); phiên bản thật chốt bằng `pubspec.lock` ở task tạo repo.

| Thư viện | Phiên bản | Lý do | Đã duyệt |
|---|---|---|---|
| `flutter_riverpod` | ^3.4 | State + tiêm phụ thuộc (thay repository/service bằng bản giả khi test). Không dùng codegen | [x] Q10 |
| `shared_preferences` | ^2.5 | Lưu âm thanh, theme, tên hiển thị (FR-013 AC3, FR-014 AC3, FR-008 AC5) | [x] Q10 |
| `audioplayers` | ^6.8 | Phát 4 âm thanh, `AudioPool`, audio context iOS `ambient` | [x] Q10 |
| `supabase_flutter` | ^2.18 (dòng 2.x) | Auth ẩn danh, RPC, Realtime, Presence. **Chưa lên 3.0**: bản 3.0 mới ra tháng 11/2026 với nhiều thay đổi breaking (Realtime đổi sang Stream, `anonKey` → `publishableKey`), tài liệu và ví dụ còn ít. Xem lại khi có lý do | [x] Q10 |
| `mocktail` (dev) | ^1.0 | Giả `OnlineRepository`, `SoundService` trong test | [x] Q10 |
| `flutter_lints` (dev) | theo SDK | Lint; có sẵn khi `flutter create` | [x] Mon duyệt 2026-12-08 |
| `flutter_test`, `integration_test` (dev) | theo SDK | Thuộc Flutter SDK, không phải package ngoài | [x] Mon duyệt 2026-12-08 |

Công cụ (không phải package của app, đều miễn phí): FVM (khoá phiên bản Flutter), Supabase CLI qua `npx` (tuỳ chọn, có thể thay bằng SQL Editor trên dashboard), GitHub Actions cho CI.

**Không dùng:** package router, Flame/game engine, `fake_async` riêng (dùng đồng hồ giả của `flutter_test`), pgTAP (test server viết bằng Dart).

## 5. Rủi ro và cách xử lý

| Rủi ro | Ảnh hưởng | Cách xử lý |
|---|---|---|
| Luật thắng Dart và PL/pgSQL lệch nhau | Kết quả online khác bản offline | `win_cases.json` chạy qua cả 2; với online, server là nguồn sự thật |
| Mon mới học Dart, Riverpod, PL/pgSQL trong 7 ngày | Trễ phase 4–5 | v0.1 sau 3 ngày là mốc an toàn; cắt trước tiên: tinh chỉnh AI vô hạn Khó và test hiệu năng |
| AI vô hạn Khó khó đạt 90% thế cờ + 80% thắng | Phase 4 kéo dài | Bộ thế cờ cố định từ đầu; tinh chỉnh hàm đánh giá có giới hạn thời gian |
| Project Supabase Free tự tạm dừng sau 7 ngày không dùng | Online và test server lỗi khi quay lại | Ghi cách Restore trong README; test server báo rõ khi không kết nối được project |
| Máy công ty không có Docker | Không chạy Supabase local | Dùng project cloud `ttt-test` riêng cho test |
| Emulator trên Windows chậm (không có tăng tốc phần cứng) | Test hiệu năng fail giả | Ghi cấu hình emulator chuẩn; test `perf` chạy trên đúng cấu hình đó |
| Lỗi chỉ có trên iOS phát hiện chậm 1 buổi | Sửa trễ | Phần riêng iOS (âm thanh, safe area) kiểm tra ngay buổi tối cùng ngày |

## 6. Migration và rollback

**Có thay đổi schema** (chỉ phần online, phase 5).

- `supabase/migrations/0001_init.sql`: bảng `rooms`, `moves`, index, RLS, 7 hàm RPC, quyền `execute` chỉ cho role `authenticated`, thêm `rooms` vào publication `supabase_realtime`.
- `supabase/migrations/0002_cron.sql`: bật extension `pg_cron`, hàm `cleanup_stale_rooms()`, job chạy mỗi phút.
- Mỗi file có file ngược trong `supabase/rollback/` (`0002_cron_down.sql`: huỷ job, xoá hàm; `0001_init_down.sql`: bỏ khỏi publication, xoá hàm, xoá bảng). Rollback theo thứ tự ngược.
- Áp dụng trên `ttt-test` trước, test server xanh rồi mới áp dụng trên `ttt-dev`. Cách chạy: SQL Editor hoặc `npx supabase db push`.
- Dữ liệu chỉ là phòng đang chơi (không có lịch sử, FR-004 AC4), nên rollback làm mất phòng đang mở là chấp nhận được; ghi rõ trong file down.
- Sửa hàm sau này: migration mới dùng `create or replace function`, file down chứa bản hàm cũ.

**Rollback app:** mỗi phase merge vào `main` có tag (`v0.1`, `v0.2`…); rollback bằng `git revert` hoặc build lại từ tag. App không lên store nên không có bản cũ trên máy người dùng, nhưng trong cùng phase, hàm RPC mới phải tương thích với client cũ (chỉ thêm tham số có mặc định).

## 7. Phản biện

> Đóng vai reviewer khó tính.

1. **Luật thắng có 2 bản.** Test vector chung chỉ bắt được trường hợp có trong file; một lỗi biên (ví dụ đường chéo chạm giới hạn ±10 000) vẫn có thể lọt. Đây là cái giá trực tiếp của việc chọn A thay vì C.
2. **Test server phụ thuộc Internet và một project cloud.** Chậm hơn (mỗi RPC 100–300 ms), có thể đỏ vì mạng chứ không vì code, và hỏng khi project bị tạm dừng. Không chạy trong CI vì cần secret của project test, nghĩa là CI không bảo vệ phần server; chỉ dựa vào Mon chạy tay.
3. **Heartbeat + cron là cơ chế xấp xỉ.** Khi cả 2 máy khoá màn hình quá 90 s (iOS ngắt WebSocket khi app xuống nền), phòng bị xoá dù người chơi chỉ tạm nghỉ. Spec chấp nhận (FR-010 AC6) nhưng người chơi sẽ bất ngờ. Mỗi máy còn gửi 3 RPC/phút chỉ để báo "còn sống".
4. **Danh tính ẩn danh gắn với bản cài.** Gỡ app hoặc xoá dữ liệu là mất quyền vào lại phòng. Người dùng ẩn danh tích luỹ trong `auth.users` không bao giờ được dọn; đăng nhập ẩn danh không có CAPTCHA nên có thể bị spam (Supabase khuyến nghị bật CAPTCHA; bỏ qua vì là dự án học).
5. **Kênh Presence là kênh công khai đặt tên theo `room_id`.** Ai biết `room_id` (UUID, khó đoán) đều vào kênh được và giả "đang online". Không ảnh hưởng nước đi (đã qua RPC) nhưng có thể làm sai trạng thái "Đối thủ đang offline". Cách chặt hơn (Realtime Authorization, kênh private) để dành.
6. **Logic nghiệp vụ nằm trong PL/pgSQL**: không có breakpoint, lỗi hiện dưới dạng chuỗi exception. Với người mới, sửa `make_move` có thể tốn gấp đôi ước tính.
7. **Yêu cầu hiệu năng đo trên "máy ảo Android tầm trung"** (NFR-005, FR-007 AC6) phụ thuộc máy chạy emulator. Cùng một code có thể đạt trên Mac và không đạt trên máy công ty; test dễ "lúc xanh lúc đỏ".
8. **Test AI vô hạn tốn thời gian.** 50 ván tự đấu với 1 s/nước có thể mất 30+ phút. Plan dùng chế độ độ sâu cố định để test nhanh và lặp lại được, nhưng khi đó test không đo đúng cấu hình chạy thật (giới hạn thời gian).
9. **Riverpod 3 cho người mới** thêm một lớp khái niệm (provider, ref, notifier) giữa lúc đang học Dart. `setState` đủ cho offline; Riverpod chỉ thật sự có lợi ở online và khi test (ADR-0002).
10. **Lịch 7 ngày không có dự phòng.** Ước lượng ban đầu 8–9 ngày; phase 5 (online) nằm cuối nên dễ bị dồn ép nhất, trong khi lại rủi ro nhất.

## 8. Kịch bản

### 8.1 Tải tăng 10 lần
Tải dự kiến 1–2 người thử (1 phòng). Gấp 10 lần ≈ 10 phòng, 20 máy:
- Realtime: 20 kết nối / 200 cho phép. Tin nhắn: mỗi nước 1 UPDATE tới 2 máy, cộng Presence và heartbeat ≈ vài tin/giây, xa giới hạn 100 tin/giây.
- Database: mỗi `make_move` là 1 transaction nhỏ khoá 1 dòng; các phòng không tranh chấp nhau.
- Kết luận: **không cần đổi gì**. Điểm nghẽn đầu tiên khi tăng tiếp là số kết nối Realtime (≈ 100 phòng), xem dấu hiệu ở mục 2.

### 8.2 Một thành phần phụ thuộc bị lỗi

| Thành phần lỗi | Hệ quả | Cách xử lý trong thiết kế |
|---|---|---|
| Supabase sập / bị tạm dừng / mất mạng | Chỉ chế độ online không dùng được | Supabase khởi tạo lười, chỉ trong `online`; báo "Không có kết nối mạng" hoặc "Máy chủ không phản hồi" (FR-008 AC7); 2 chế độ offline không bị ảnh hưởng (NFR-002) |
| Realtime rớt giữa ván | Không thấy nước đối thủ | `supabase_flutter` tự kết nối lại; khi kết nối lại, client tải lại `rooms` + `moves` rồi mới nghe tiếp |
| RPC lỗi khi đặt quân | Quân hiện trên máy mình nhưng server chưa nhận | Gỡ quân, báo "Gửi thất bại, thử lại" (FR-009 AC5); gửi lại an toàn nhờ `expected_seq` |
| `pg_cron` không chạy | Phòng trống không bị xoá sau 3 phút | Không ảnh hưởng ván đang chơi; `leave_room` vẫn xoá ngay; test server gọi `cleanup_stale_rooms()` trực tiếp để phát hiện lỗi hàm |
| `audioplayers` lỗi | Không có tiếng | `SoundService` bắt lỗi, ghi log, game vẫn chạy |
| `shared_preferences` lỗi hoặc dữ liệu hỏng | Mất cài đặt | Đọc lỗi → dùng mặc định (âm thanh bật, theme hệ thống, tên rỗng) |
| AI Isolate lỗi hoặc quá giờ | Máy không đi | Hết 1,5 s → controller dùng nước của mức Trung bình |

### 8.3 Rollback
Xem mục 6: mỗi migration có file down; app rollback bằng tag git. Không có dữ liệu lâu dài cần giữ.

## 9. Điểm spec chưa nói rõ (chuyển cho bước 4 Checklist)

Theo constitution mục 7, plan không tự quyết các điểm này mà ghi lại. Plan dùng giá trị đề xuất trong ngoặc để thiết kế không bị chặn; Mon xác nhận ở bước 4, hoặc quay lại bước 2 nếu muốn đổi.

1. **AI vô hạn đi trước trên bàn trống**: FR-007 AC3 nói "cách quân gần nhất ≤ 1 ô" nhưng bàn trống chưa có quân. (Đề xuất: mọi mức đặt ở (0,0).)
2. **"Thoát màn ván" trong FR-010 AC4** so với đưa app xuống nền / tắt app (FR-010 AC2 cho vào lại). (Đề xuất: chỉ nút Rời phòng và nút quay lại có xác nhận mới tính là rời phòng; mở Cài đặt, đưa app xuống nền hay bị tắt thì không.)
3. **Chơi lại khi đối thủ đã rời phòng**: FR-011 không nói. (Đề xuất: ẩn nút Chơi lại, hiện "Đối thủ đã rời phòng"; người còn lại chỉ có thể rời phòng.)
4. **"Máy ảo Android tầm trung"** (NFR-005, FR-007 AC6) chưa có cấu hình cụ thể. (Đề xuất: Pixel 6, API 34, 4 GB RAM, bật tăng tốc phần cứng.)
5. **FR-007 AC5** "nhìn trước nhiều nước trong giới hạn thời gian" và test tự đấu 50 ván. (Đề xuất: test tỉ lệ dùng độ sâu cố định để nhanh và lặp lại được; một test riêng kiểm tra giới hạn thời gian.)
6. Bảng lịch sử của spec có dòng 0.4 nằm sau dòng 1.0 (chỉ là thứ tự hiển thị).

## 10. Đề xuất cho constitution (Mon là Tech lead nên Mon sửa)

Constitution v0.1 còn trống mục 3 và 4. Đề xuất (ngoài phạm vi plan, chỉ ghi lại):
- Mục 1: Quy mô năm đầu = 1–2 người dùng thử; Đặc thù = realtime (chế độ online).
- Mục 3: Dart / Flutter stable (khoá bằng FVM); thư viện được phép = bảng mục 4 của plan.
- Mục 4: `dart format` + `flutter_lints`; `flutter analyze` và `flutter test` xanh trước khi push; tên file `snake_case.dart`, class `PascalCase`, hàm/biến `camelCase`; lỗi online đổi thành `AppError` có mã (`contracts/online-rpc.md`); log bằng `dart:developer`, không log anon key, chỉ log 6 ký tự đầu của user id.
- Mục 6: đường dẫn test là `test/` và `integration_test/` (ADR-0006).

## 11. Truy vết

| Yêu cầu | Phần thiết kế đáp ứng |
|---|---|
| FR-001 | 3.1 `local_play` (màn chính, chọn chế độ → chọn bàn), 3.7 điều hướng, hộp xác nhận rời ván |
| FR-002 | `game_core`; `contracts/game-core-api.md` (`GameState.play`, `MoveRejection`); không có API undo |
| FR-003 | 3.4 bàn vô hạn; `game_core` k = 5, giới hạn ±10 000; `data-model.md` §1 |
| FR-004 | `GameResult` + `winLine` trong `game_core`; `board_ui` tô đường thắng; "Ván mới" có xác nhận giữa chừng; không lưu lịch sử |
| FR-005 | `LocalGameController` chế độ `localTwoPlayer`; không khởi tạo Supabase (3.8) |
| FR-006 | 3.5 AI 3×3; độ trễ 0,3–0,8 s và khoá bàn trong controller |
| FR-007 | 3.5 AI vô hạn, Isolate, ngân sách 1,0 s; `infinite_puzzles.json` |
| FR-008 | `create_room`, `join_room` (`contracts/online-rpc.md`); auth ẩn danh; `validateDisplayName`, `normalizeRoomCode` ở client + kiểm tra ở server |
| FR-009 | `make_move` khoá dòng + `expected_seq`; RLS chỉ đọc; realtime dòng `rooms`; lạc quan + gỡ quân khi lỗi |
| FR-010 | Presence (AC1); `join_room` vào lại (AC2); `resign` (AC3); `leave_room` (AC4–5); heartbeat + `cleanup_stale_rooms` (AC6) |
| FR-011 | `request_rematch`: cờ 2 bên, quy tắc ai đi trước (`data-model.md` §2.4) |
| FR-012 | 3.6 `SoundService`, `AudioPool`, `outcomeSound`, audio context `ambient`, CREDITS.md |
| FR-013 | `AppSettings.soundOn` + `shared_preferences`; service đọc công tắc mỗi lần phát |
| FR-014 | 3.7 `themeMode` + `ThemePreference`; kiểm tra tương phản |
| FR-015 | Màn Cài đặt 3 mục, mở bằng `push` từ màn chính và màn ván |
| NFR-001 | Flutter iOS + Android; Android `minSdk` 26, iOS deployment target 13 |
| NFR-002 | Offline không phụ thuộc module `online`; Supabase khởi tạo lười |
| NFR-003 | Supabase Free, GitHub private + Actions free, âm thanh CC0, FVM |
| NFR-004 | `env.json` trong `.gitignore`, `--dart-define-from-file` |
| NFR-005 | 3.4 vẽ vùng nhìn thấy; `integration_test` tag `perf` |
| NFR-006 | `game_core`, `ai` là Dart thuần; unit test không cần chạy app |
| NFR-007 | Kiểm tra ở client (`validateDisplayName`, `normalizeRoomCode`, giới hạn toạ độ) và ở server (mọi RPC, `data-model.md` §2.3) |
| NFR-008 | 3.10 chiến lược test; tên `test_FR_xxx_ACy_...`; khoá `test/` + `integration_test/` (ADR-0006) |
