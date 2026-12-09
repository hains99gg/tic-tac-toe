---
feature: 001-tic-tac-toe
version: 0.2 (cập nhật theo trả lời Q1–Q10, chờ Mon duyệt)
status: Draft
updated: 2026-12-08
input: spec.md v0.1, constitution.md v0.1
---

# Technical Plan — App Tic-tac-toe

> **Bản nháp sớm, viết trước khi có quy trình 9 bước.** Ở **bước 3 (Plan)**, file này sẽ được viết lại đúng `plan-template.md`: ≥ 3 phương án (A đơn giản nhất), mục Phản biện ≥ 5 điểm yếu, kịch bản tải ×10 / phụ thuộc lỗi / rollback, `data-model.md`, `contracts/`, ADR theo `adr-template.md` và bảng truy vết FR/NFR. Nội dung dưới đây là input tham khảo cho bước 3.

> File này mô tả **LÀM THẾ NÀO**. Mọi dependency liệt kê ở mục 4 là danh sách xin duyệt theo constitution mục 3: chưa duyệt thì không thêm.

## 1. Tóm tắt quyết định

| Chủ đề | Quyết định | ADR |
|---|---|---|
| Framework | Flutter (stable), ngôn ngữ Dart, 1 codebase cho iOS + Android | ADR-001 |
| Kiến trúc | Modular monolith theo nghiệp vụ; lõi luật chơi + AI là Dart thuần | ADR-002 |
| Quản lý state | Riverpod (`flutter_riverpod`, không dùng code generation) | ADR-002 |
| Backend online | **Supabase gói Free** (PostgreSQL + Realtime + Anonymous Auth) | ADR-003 |
| Ai quyết định nước đi online hợp lệ | Server (hàm PostgreSQL `make_move`) | ADR-004 |
| Đồng bộ 2 máy | Git + GitHub repo private, Flutter cùng phiên bản trên 2 máy | ADR-005 |

## 2. So sánh backend: Firebase vs Supabase (gói miễn phí)

| Tiêu chí | Firebase (Spark – miễn phí) | Supabase (Free) |
|---|---|---|
| Cơ sở dữ liệu | Firestore / Realtime Database (NoSQL) | **PostgreSQL** — khớp constitution ("Database mặc định: PostgreSQL") |
| Realtime | Rất tốt, SDK Flutter trưởng thành (FlutterFire) | Tốt: Postgres Changes + Presence qua `supabase_flutter` |
| Đăng nhập ẩn danh | Có | Có (Anonymous Sign-ins) |
| Logic phía server miễn phí | **Cloud Functions cần gói Blaze** (phải gắn thẻ thanh toán) → trên gói free chỉ còn Security Rules để kiểm tra | **Hàm PostgreSQL (RPC) chạy miễn phí** → kiểm tra lượt, ô trống, xác định thắng thua ngay trên server |
| Giới hạn free đáng chú ý | RTDB: 100 kết nối đồng thời; Firestore: 50k đọc / 20k ghi mỗi ngày | 500 MB DB, 200 kết nối realtime đồng thời, 2 project |
| Điểm trừ | Không có migration SQL; thiết lập iOS/Android cần file cấu hình riêng (`flutterfire configure`) | **Project bị tạm dừng sau 7 ngày không hoạt động** (vào dashboard bấm Restore là chạy lại, dữ liệu không mất) |
| Migration / rollback (constitution mục 5) | Không có khái niệm chuẩn | Có sẵn: `supabase/migrations/*.sql` qua Supabase CLI |

**Khuyến nghị: Supabase.** Lý do chính: (1) khớp PostgreSQL trong constitution và yêu cầu migration + rollback; (2) có logic server miễn phí để chặn gian lận và xác định thắng thua (FR-009 AC2–AC4) mà Firebase gói free không có; (3) Mon biết JS nên dùng Supabase CLI qua `npx` rất quen. Điểm trừ "tạm dừng sau 7 ngày" không đáng kể với dự án học tập. Quy mô 2 người/phòng còn rất xa mọi giới hạn.

Nguồn (kiểm tra ngày 2026-12-08, giới hạn có thể thay đổi): [Supabase – Project pausing](https://supabase.com/docs/guides/platform/free-project-pausing), [Supabase free tier 2026](https://automationatlas.io/answers/supabase-free-tier-limits-2026/), [Firebase pricing](https://firebase.google.com/pricing), [Firebase RTDB limits](https://firebase.google.com/docs/database/usage/limits).

## 3. Kiến trúc

### 3.1 Cấu trúc thư mục (modular monolith)

```
tic_tac_toe/
├─ lib/
│  ├─ main.dart                  # khởi tạo Supabase, ProviderScope, MaterialApp
│  ├─ app/                       # router (Navigator 2 đơn giản), theme sáng/tối
│  ├─ modules/
│  │  ├─ game_core/              # Dart THUẦN, không import Flutter
│  │  │  ├─ board.dart           # Board3x3, InfiniteBoard (Map<(int,int), Mark>)
│  │  │  ├─ rules.dart           # checkWin(board, lastMove, k) dùng chung k=3 / k=5
│  │  │  └─ game_state.dart      # trạng thái ván, lượt, kết quả, đường thắng
│  │  ├─ ai/                     # Dart THUẦN
│  │  │  ├─ ai_3x3.dart          # random / heuristic / minimax
│  │  │  └─ ai_infinite.dart     # heuristic pattern + alpha-beta có giới hạn thời gian
│  │  ├─ local_play/             # UI + controller cho đấu máy & 2 người cùng máy
│  │  ├─ online/                 # repository Supabase, controller phòng, UI phòng
│  │  ├─ board_ui/               # widget bàn 3×3, bàn vô hạn (CustomPainter + pan/zoom)
│  │  └─ settings/               # âm thanh, theme, tên hiển thị (shared_preferences)
│  └─ shared/                    # sound_service, widget dùng chung
├─ test/                         # unit + widget test, tên theo FR-xxx
├─ integration_test/             # luồng chính chạy trên emulator
├─ supabase/
│  ├─ migrations/                # 0001_init.sql, ...
│  └─ rollback/                  # 0001_init_down.sql, ...
├─ docs/adr/                     # ADR-001 … ADR-005
├─ specs/001-tic-tac-toe/        # spec.md, plan.md, tasks.md
├─ assets/sounds/click.wav
├─ env.example.json              # mẫu cấu hình, KHÔNG chứa giá trị thật
└─ .gitattributes, .gitignore, analysis_options.yaml
```

**Quy tắc module:** `online`, `local_play` chỉ gọi `game_core` và `ai` qua API công khai; không module nào đọc trực tiếp dữ liệu của module khác. `game_core` và `ai` không phụ thuộc Flutter → test nhanh, và có thể chạy trong Isolate.

### 3.2 Mô hình dữ liệu trong app

- `Mark { x, o }`, `Cell = (int x, int y)` (Dart record).
- `BoardType { classic3x3, infinite }` — tham số `k` (số quân để thắng) = 3 hoặc 5.
- `GameState { board, nextTurn, moves (List<Cell>), result (playing | won(mark, line) | draw) }` — bất biến (immutable), mỗi nước đi tạo state mới.
- `checkWin(lastMove)`: chỉ xét 4 hướng đi qua nước cuối, đếm quân liên tiếp hai phía ≥ k → O(k), dùng chung cho 3×3 và vô hạn.

### 3.3 Bàn vô hạn (UI)
- Lưu quân bằng `Map<(int,int), Mark>` (thưa), không cấp phát lưới.
- Widget: `GestureDetector` + `TransformationController` (pan/zoom), `CustomPainter` chỉ vẽ các ô nằm trong vùng nhìn thấy → mượt kể cả khi cuộn xa (NFR-005).
- Phân biệt chạm/vuốt bằng `onTapUp` (Flutter tự loại khi đã thành vuốt) → FR-003 AC6.
- Nút "Về nước cuối" và "Về giữa" (FR-003 AC7).

### 3.4 AI

**3×3 (FR-006):**
- Dễ: ngẫu nhiên. Trung bình: thắng ngay → chặn → ngẫu nhiên. Khó: minimax đầy đủ (chỉ 9! trạng thái, chạy tức thì). Test AC4 bằng cách duyệt mọi nước của người chơi và khẳng định máy không thua.

**Vô hạn (FR-007):**
- Ứng viên: chỉ xét ô trống cách quân có sẵn ≤ 2 ô (thường 20–60 ô).
- Hàm đánh giá: quét các đoạn 5 ô qua mỗi ứng viên, chấm điểm theo mẫu (năm > bốn mở > bốn bị chặn ≈ ba mở > ...), cộng điểm tấn công + phòng thủ.
- Dễ: thắng ngay nếu có; còn lại ngẫu nhiên ô sát quân; 50% chặn bốn.
- Trung bình: bắt buộc xử lý đe doạ (thắng ngay → chặn bốn → chặn ba mở), còn lại chọn ô điểm cao nhất (nhìn 1 nước).
- Khó: alpha-beta, iterative deepening, chỉ giữ ~10 ứng viên tốt nhất mỗi tầng, ngân sách thời gian 1 giây, dừng ở độ sâu tốt nhất đã xong.
- Chạy bằng `compute(...)` của Flutter (tạo Isolate trên mobile; trên web chạy tạm luồng chính) để UI không giật (AC6). Có `seed` cho Random để test lặp lại được.

### 3.5 Online (Supabase)

**Danh tính:** `supabase.auth.signInAnonymously()` lần đầu mở chế độ online; session lưu trên máy nên mở lại app vẫn là người cũ (cần cho FR-010 AC2). Tên hiển thị lưu ở `shared_preferences` và gửi kèm khi tạo/vào phòng.

**Schema (migration `0001_init.sql`):**

```sql
create table rooms (
  id          uuid primary key default gen_random_uuid(),
  code        text unique not null check (code ~ '^[A-HJ-NP-Z2-9]{6}$'),
  board_type  text not null check (board_type in ('classic3x3','infinite')),
  status      text not null default 'waiting' check (status in ('waiting','playing','finished')),
  player_x    uuid not null, player_x_name text not null,
  player_o    uuid,          player_o_name text,
  next_turn   text not null default 'X' check (next_turn in ('X','O')),
  result      text check (result in ('X','O','draw')),
  win_line    jsonb,
  rematch_x   boolean default false, rematch_o boolean default false,
  last_seen_x timestamptz default now(), last_seen_o timestamptz,   -- nhịp "còn sống" để xoá phòng trống
  game_no     int not null default 1,
  created_at  timestamptz default now(), updated_at timestamptz default now()
);
create table moves (
  id       bigserial primary key,
  room_id  uuid references rooms(id) on delete cascade,
  game_no  int not null,
  seq      int not null,
  x int not null, y int not null,
  mark     text not null check (mark in ('X','O')),
  unique (room_id, game_no, seq),
  unique (room_id, game_no, x, y)
);
```

**RLS:** bật trên cả 2 bảng. `select` chỉ cho người là `player_x` hoặc `player_o`. **Không** cho `insert/update/delete` trực tiếp: mọi thay đổi đi qua hàm `security definer`:

| Hàm RPC | Việc làm | Kiểm tra |
|---|---|---|
| `create_room(board_type, name)` | Sinh mã 6 ký tự (thử lại nếu trùng), tạo phòng, người gọi là X | đã đăng nhập, tên 1–20 ký tự |
| `join_room(code, name)` | Gán người gọi là O, `status='playing'` | mã đúng định dạng, phòng `waiting`, chưa đủ người; nếu người gọi đã ở trong phòng → trả về phòng (vào lại, FR-010 AC2) |
| `make_move(room_id, x, y)` | Thêm nước, tính thắng (k=3/5) hoặc hòa (3×3 đủ 9 ô), đổi lượt | đúng phòng, `playing`, đúng lượt, ô trống, 3×3: 0≤x,y≤2; vô hạn: \|x\|,\|y\| ≤ 10000. Khoá dòng `rooms` bằng `for update` để 2 request đồng thời không vượt qua nhau |
| `resign(room_id)` | Đối thủ thắng | là người chơi, `playing` |
| `request_rematch(room_id)` | Đặt cờ; khi đủ 2 cờ → `game_no+1`, xoá cờ, **người thua ván trước thành `player_x` (đi trước)**; nếu hòa thì người đi sau ván trước đi trước (Q11) | `finished`, đủ 2 người |
| `heartbeat(room_id)` | Cập nhật `last_seen_x/o = now()`; client gọi mỗi 30 giây khi đang ở màn phòng | là người chơi |
| `leave_room(room_id)` | Nếu đang `playing` → đối thủ thắng (FR-010 AC4); bỏ người gọi khỏi phòng; nếu phòng không còn ai → **xoá phòng ngay** (`moves` tự xoá theo `on delete cascade`) | là người chơi |

**Realtime:** client mở 1 channel cho mỗi phòng:
- Postgres Changes: `INSERT` trên `moves` (filter `room_id=eq.<id>`) và `UPDATE` trên `rooms` → cập nhật bàn và kết quả.
- Presence: mỗi máy `track({user_id})` → biết đối thủ online/offline (FR-010 AC1).
- Khi vào lại phòng: tải toàn bộ `rooms` + `moves` của `game_no` hiện tại rồi mới nghe realtime → không mất nước.

**Optimistic UI:** đặt quân ngay trên máy mình, gọi `make_move`; lỗi thì gỡ quân và báo (FR-009 AC5).

**Xoá phòng khi không còn ai (FR-010 AC5–AC6, Q5):**
- Đường chính: người chơi bấm Rời phòng / thoát màn ván → app gọi `leave_room` → người cuối cùng rời thì phòng bị xoá ngay trong cùng giao dịch.
- Đường dự phòng (tắt app, mất mạng, app bị hệ điều hành kill nên không kịp gọi `leave_room`): server không thấy được Presence của Realtime, nên dùng nhịp `heartbeat`. Một job `pg_cron` (có trong gói free) chạy mỗi phút, xoá phòng mà mọi người chơi đều có `last_seen` cũ hơn 2 phút → phòng trống bị xoá trong ≤ 3 phút.
- Khi một người mất kết nối nhưng người kia vẫn ở trong phòng thì phòng được giữ, người mất kết nối vào lại được (FR-010 AC2).

**Kiểm tra luật thắng trên server:** viết lại `checkWin` bằng PL/pgSQL (đếm 4 hướng qua nước cuối). Để 2 bản Dart và SQL không lệch nhau, dùng chung một file test vector `test/fixtures/win_cases.json`: chạy với Dart trong `flutter test` và với SQL bằng script `supabase/tests/` (chạy tay qua SQL editor hoặc Supabase CLI local nếu có Docker).

### 3.6 Âm thanh (FR-012, FR-013)
- `SoundService` bọc `audioplayers` với 4 âm thanh: `place` (đặt quân), `win` (vui vẻ), `lose` (buồn), `draw` (trung tính). Dùng `AudioPool` cho `place` vì phát liên tục, cần độ trễ thấp.
- Âm thanh lấy từ nguồn CC0/miễn phí bản quyền: tiếng đặt quân kiểu quân cờ gỗ gõ lên bàn (như các app cờ), tìm trên Kenney.nl hoặc Freesound (lọc giấy phép CC0); ghi nguồn trong `assets/sounds/CREDITS.md`. Mon nghe thử và chọn trước khi chốt (task T-205).
- Gọi ở một chỗ duy nhất: khi `GameState` đổi sang có thêm quân → `place`; khi ván kết thúc → hàm thuần `outcomeSound(result, mySide, mode)` trả về `win` / `lose` / `draw` (hòa = `draw` cho cả 2 người; 2 người cùng máy: có người thắng = `win`). Hàm này là Dart thuần nên test tự động được hết các trường hợp.
- Service tự kiểm tra công tắc âm thanh; tắt thì không phát gì.
- iOS: audio context kiểu "ambient" để tôn trọng nút im lặng (AC6). Không dùng rung.

### 3.7 Theme (FR-014)
- `MaterialApp(theme: light, darkTheme: dark, themeMode: ...)` với Material 3, `ColorScheme.fromSeed`.
- `ThemeMode.system` mặc định → Flutter tự đổi khi hệ thống đổi (AC2). Lựa chọn lưu bằng `shared_preferences`.

### 3.8 Cấu hình và secret (NFR-004)
- `env.json` (gitignore) chứa `SUPABASE_URL`, `SUPABASE_ANON_KEY`; chạy bằng `flutter run --dart-define-from-file=env.json`.
- Commit `env.example.json` với giá trị giả. Anon key về bản chất là khoá công khai (bảo vệ thật nằm ở RLS + RPC), nhưng vẫn không commit theo constitution.

## 4. Dependency xin duyệt (constitution mục 3)

| Package | Dùng cho | Ghi chú |
|---|---|---|
| `flutter_riverpod` | Quản lý state, DI | Dùng API thường, không codegen cho đơn giản |
| `shared_preferences` | Lưu cài đặt âm thanh, theme, tên | |
| `audioplayers` | Tiếng click | |
| `supabase_flutter` | Auth ẩn danh, RPC, Realtime | Chỉ dùng trong `modules/online` |
| *(dev)* `flutter_lints` | Lint | Có sẵn khi tạo project |
| *(dev)* `mocktail` | Giả lập repository online trong test | |
| *(dev)* `integration_test` | Test luồng trên emulator | Thuộc Flutter SDK |

Không dùng: router package (Navigator mặc định đủ cho ~6 màn), thư viện game engine (Flame) — không cần cho bàn cờ 2D tĩnh.

## 5. Chuẩn code (đề xuất điền vào constitution mục 4)
- Format: `dart format` (mặc định, độ dài dòng 80). Lint: `flutter_lints` + `analysis_options.yaml`; CI cục bộ = `flutter analyze && flutter test` phải xanh trước khi push.
- Đặt tên: file `snake_case.dart`, class `PascalCase`, biến/hàm `camelCase`; test `test_FR_xxx_ACy_mo_ta`.
- Lỗi: lớp `online` chuyển `PostgrestException`/lỗi mạng thành `AppError` có mã (`roomNotFound`, `notYourTurn`, `network`…) để UI hiển thị tiếng Việt.
- Log: `dart:developer log()`, không log anon key, user id đầy đủ (chỉ 6 ký tự đầu).

## 6. Chiến lược kiểm thử

| Lớp | Công cụ | Bao phủ |
|---|---|---|
| Luật chơi | Unit test Dart thuần | FR-002, FR-003 (AC2–4, AC8), FR-004 AC1 |
| AI | Unit test + test tự đấu có seed | FR-006, FR-007 |
| Settings, theme, sound | Unit + widget test (mock SoundService; giả lập đổi sáng/tối hệ thống bằng `platformBrightnessTestValue`) | FR-012 – FR-015 |
| UI chính | Widget test | FR-001, FR-003 AC5–7, FR-004, FR-005 |
| Online (client) | Unit test `OnlineGameController` với repository giả (mocktail) | FR-008 – FR-011 phía app |
| Online (server) | **Test tự động gọi server thật**: một test Dart tạo 2 `SupabaseClient` ẩn danh (giả 2 người chơi) gọi RPC + nghe Realtime trên **project Supabase thứ 2 chỉ dùng để test** (gói free cho 2 project). Chạy bằng `flutter test test_online/` | FR-008 – FR-011, FR-009 AC2–4, FR-010 AC4–6 (job xoá phòng được gọi trực tiếp trong test thay vì chờ cron) |
| Luật thắng Dart = SQL | Test vector chung `win_cases.json` chạy cho cả Dart và RPC | FR-003, FR-009 AC4 |
| Hiệu năng | `integration_test` trên emulator, đo thời gian khung hình khi cuộn bàn 300 quân | NFR-005, FR-007 AC6 |

**Mọi AC đều có test tự động (NFR-008).** Ngoại lệ duy nhất là AC phụ thuộc phần cứng thật (nút im lặng iOS — FR-012 AC6): test tự động chỉ kiểm tra được app đã cấu hình audio context "ambient"; việc nghe thật được ghi là kiểm tra tay. Danh sách test case của mỗi phase được viết thành file `test-cases/phase-N.md` để Mon duyệt trước khi viết code test.

Test viết **trước** code ở mỗi phase (bước test của quy trình), được duyệt thì **khoá** (constitution mục 6).

## 7. Môi trường làm việc 2 máy

| Việc | Windows (công ty) | MacBook (nhà) |
|---|---|---|
| Viết code Dart, unit/widget test | ✅ | ✅ |
| Chạy Android Emulator | ✅ (Android Studio, bật Hyper-V/WHPX) | ✅ |
| Chạy iOS Simulator, build iOS | ❌ (Apple chỉ cho phép trên macOS) | ✅ (Xcode + CocoaPods) |
| Supabase (dashboard, SQL, `npx supabase`) | ✅ | ✅ |
| Test online 2 người | 2 Android Emulator, hoặc 1 emulator + Chrome (`flutter run -d chrome`, chỉ để thử nhanh) | iOS Simulator + Android Emulator cùng lúc ✅ (cách test tốt nhất) |

**Nguyên tắc chia việc:** ban ngày trên Windows làm phần lõi (luật, AI, UI, online) và kiểm tra trên Android. Buổi tối trên Mac: `git pull`, chạy iOS Simulator để kiểm tra phần làm ban ngày, xử lý phần riêng iOS (âm thanh, cấu hình `Info.plist`), test online iOS ↔ Android.

**Đồng bộ (ADR-005):**
1. Repo **private trên GitHub** (miễn phí). Nhánh `main` luôn chạy được; mỗi phase một nhánh `phase-N-...`.
2. Cuối ngày ở công ty: `git add -A && git commit -m "WIP: ..." && git push`. Về nhà: `git pull`. Sáng hôm sau ngược lại. Không để code chỉ nằm ở 1 máy.
3. **Cùng phiên bản Flutter:** dùng FVM (miễn phí) với file `.fvmrc` trong repo, hoặc tối thiểu ghi phiên bản vào README và kiểm tra `flutter --version` trên cả 2 máy.
4. `.gitattributes`: `* text=auto eol=lf` để Windows (CRLF) và Mac (LF) không làm diff loạn.
5. Commit cả `pubspec.lock` và `ios/Podfile.lock`. Không commit `build/`, `.dart_tool/`, `env.json`.
6. `env.json` tạo tay trên mỗi máy từ dashboard Supabase (chỉ 2 dòng), không gửi qua git.
7. Máy công ty: đã xác nhận cài được Android Studio và chạy máy ảo (Q3).

## 8. Rủi ro

| Rủi ro | Ảnh hưởng | Giảm thiểu |
|---|---|---|
| Lịch 7 ngày cho đủ phạm vi khá sát với người mới học Dart (ước lượng ban đầu 8–9 ngày) | Trễ phase 5 | Đã chọn phương án A (Q2): v0.1 offline 3×3 sau 3 ngày là mốc an toàn; AI vô hạn mức Khó và test hiệu năng là phần cắt bớt đầu tiên nếu trễ |
| AI vô hạn mức Khó tốn thời gian tinh chỉnh | Trễ phase 4 | Giới hạn thời gian cố định, chấp nhận mức "đủ khó" theo AC5 |
| Máy công ty không chạy được emulator (thiếu quyền/ảo hoá) | Không test được ban ngày | Dùng điện thoại Android thật qua USB, hoặc `flutter run -d chrome` để xem UI |
| Supabase project bị tạm dừng sau 7 ngày không dùng | Online lỗi khi quay lại | Restore trong dashboard (ghi vào README) |
| Lệch luật thắng giữa Dart và SQL | 2 máy hiển thị khác nhau | Test vector chung (mục 3.5) |
