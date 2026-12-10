---
feature: 001-tic-tac-toe
spec_version: spec.md v1.3 (approved bởi Mon (PO), 2026-12-09; v1.3 chỉ đổi NFR-001 iOS 13 → 15)
status: approved         # draft | approved
approved_by: Mon (Tech lead)
date: 2026-12-08
previous: archive/plan-v1.1/ (plan theo spec v1.1, Mon (Tech lead) approved 2026-12-08); archive/plan-v1.0/ (theo spec v1.0)
---

# Plan: App Tic-tac-toe (iOS + Android)

> Bước 3 của quy trình SDD, **chạy lần 3 (đồng bộ nhẹ)** với spec v1.2. Spec v1.2 chỉ chốt lại các đề xuất mà plan v1.1 đã dùng (D1–D8, E1–E5), nên **không đổi thiết kế, không thêm dependency, không thêm ADR**. Input: `constitution.md` v0.1, `spec.md` v1.2, ADR-0001 → 0007, `plan-template.md`, `adr-template.md`.
> Bản plan theo spec v1.1 (đã duyệt) cùng `data-model.md`, `contracts/` lưu ở `archive/plan-v1.1/`; bản theo spec v1.0 ở `archive/plan-v1.0/`. Những gì đổi: xem mục 11.
> Trong repo, file này nằm ở `specs/001-tic-tac-toe/plan.md`; ADR nằm ở `docs/adr/`. Thư mục `sdd-plan/adr/` là bản chờ duyệt của các ADR đó.
> Bản nháp sớm trước khi có quy trình 9 bước được lưu ở `archive/plan-draft-v0.2.md` (chỉ để tham khảo, không còn hiệu lực).

Các file đi kèm:

| File | Nội dung |
|---|---|
| [data-model.md](data-model.md) | Mô hình dữ liệu trong app (Dart) và trên server (PostgreSQL), quy tắc hợp lệ, trạng thái phòng |
| [contracts/game-core-api.md](contracts/game-core-api.md) | API công khai của các module Dart: luật chơi, AI, cài đặt, âm thanh, kiểm tra input |
| [contracts/online-rpc.md](contracts/online-rpc.md) | Hợp đồng 7 hàm RPC trên Supabase: input, output, mã lỗi, quy tắc |
| [contracts/realtime.md](contracts/realtime.md) | Kênh realtime, heartbeat, phát hiện mất kết nối, dọn phòng, bảng thời gian bảo đảm |
| [contracts/test-fixtures.md](contracts/test-fixtures.md) | Định dạng bộ test vector dùng chung cho Dart và server (luật thắng, tên/mã phòng, cấu hình test AI) |
| [adr/](adr/) | ADR-0001 → ADR-0006 (accepted; 0003, 0004 sửa nhẹ), **ADR-0007 mới** (accepted): phát hiện mất kết nối |

## 1. Tóm tắt cách làm

Một app **Flutter** duy nhất cho iOS và Android, chỉ màn dọc, chia module theo nghiệp vụ (modular monolith). Luật chơi và AI là **Dart thuần**, không phụ thuộc Flutter, nên test được độc lập và chạy AI trong Isolate để UI không giật. Hai chế độ offline (đấu máy, 2 người cùng máy) không cần mạng, không khởi tạo backend và không lưu ván. Chế độ online dùng **Supabase Free** mà không có server riêng: mọi thay đổi ván online đi qua **hàm PostgreSQL (RPC)**, server kiểm tra lượt, ô, kết quả; client chỉ được đọc (RLS) và nhận cập nhật bằng Realtime trên **một dòng `rooms`**. Spec v1.1 biến mất kết nối thành luật chơi (quá 60 s = rời phòng = thua, không có vào lại phòng), nên app gửi **heartbeat 4 s** khi đang ở foreground và **server** tự tính "đang offline" (9 s) và "đã rời" (64 s) ngay trong mỗi RPC, có `pg_cron` mỗi phút làm lưới an toàn (ADR-0007).

## 2. Phương án đã cân nhắc

Phần offline (luật, AI, UI, cài đặt) gần như không có lựa chọn thật: Flutter + Dart thuần là cách đơn giản nhất (ADR-0001, ADR-0002). Quyết định khó là **ai làm trọng tài cho ván online** (FR-009 AC2–AC4 bắt buộc server quyết định), nên các phương án khác nhau ở phần đó.

### 2.1 Trọng tài ván online (giữ nguyên từ bản spec v1.0)

| Phương án | Ưu điểm | Nhược điểm | Độ phức tạp |
|---|---|---|---|
| **A. Supabase "server mỏng trong Postgres"**: bảng `rooms`/`moves`, RLS chỉ cho đọc, 7 hàm RPC PL/pgSQL `security definer` làm trọng tài, Realtime Postgres Changes trên dòng `rooms`, heartbeat + `pg_cron` cho mất kết nối và dọn phòng (§2.2) | Không phải viết, deploy hay giữ server nào; miễn phí; đúng PostgreSQL trong constitution; migration + rollback bằng file SQL; mọi kiểm tra nằm trong 1 transaction có khoá dòng nên không có tranh chấp; ít thành phần nhất | **Luật thắng phải viết 2 lần** (Dart cho offline, PL/pgSQL cho online) và có thể lệch nhau; Mon phải học thêm PL/pgSQL; khó debug hơn Dart (chỉ có log trên dashboard); test server cần project Supabase thật trên mạng (không có Docker thì không chạy local được); project free tự tạm dừng sau 7 ngày không dùng | **Thấp** |
| B. Supabase + **Edge Functions** (TypeScript/Deno) làm trọng tài, client nhận cập nhật qua Realtime Broadcast | Viết logic bằng TypeScript, Mon đã quen JS; log và debug dễ hơn PL/pgSQL; vẫn miễn phí (500k lượt gọi/tháng) | Luật thắng thành **bản thứ 3** ở ngôn ngữ thứ 3, và vẫn cần DB để lưu trạng thái phòng và heartbeat; thêm toolchain Deno + deploy function; cold start vài trăm ms mỗi nước làm sát giới hạn ≤ 1 s (FR-009 AC1); chống ghi đồng thời phải tự làm; nhiều thành phần hơn A | Trung bình |
| C. **Server Dart tự viết** (`shelf` + WebSocket) dùng chung package `game_core` với app, host trên gói free (Render/Fly/Cloud Run) | **Một bản luật duy nhất** cho offline và online; toàn bộ là Dart; trạng thái ván trong bộ nhớ, rất nhanh | Render free ngủ sau 15 phút, khởi động lại 30–60 s → vỡ FR-008 AC2 (≤ 2 s); Cloud Run/Fly đòi thẻ thanh toán (rủi ro NFR-003); phải tự làm danh tính, phát hiện mất kết nối, dọn phòng, lưu trạng thái khi server khởi động lại; thêm 4–6 dependency chưa được duyệt; vượt xa 7 ngày với người mới học Dart | Cao |
| D. (Loại) Client tự quyết: Realtime Broadcast thuần, hoặc Firebase Spark chỉ dùng Security Rules | Đơn giản và nhanh nhất | **Không đạt spec**: client sửa được kết quả, không có server xác định thắng thua (FR-009 AC2, AC4). Firebase Spark không có Cloud Functions; viết luật 5 quân liên tiếp bằng Security Rules là không khả thi | — |

**Chọn: A.** **Lý do:** phương án đơn giản nhất vẫn đáp ứng FR-009 (server quyết định); chi phí 0đ (NFR-003); dùng PostgreSQL và migration/rollback đúng constitution mục 2 và 5; không thêm dependency ngoài các package đã duyệt. Nhược điểm lớn nhất (luật thắng 2 bản) được khoá bằng bộ test vector chung chạy cho cả Dart và server (`contracts/test-fixtures.md`).

**Dấu hiệu cần chuyển sang phương án phức tạp hơn:**
- Có thêm **luật thứ 2 phải chạy trên server** (ví dụ "chặn 2 đầu" trong mục Ngoài phạm vi), hoặc lần thứ 2 phát hiện Dart và SQL lệch nhau → cân nhắc C (một bản luật) hoặc B.
- Cần **hẹn giờ mỗi nước** hay logic chạy theo thời gian trên server (hiện ngoài phạm vi) → Postgres không hợp, chuyển B hoặc C.
- **> 100 phòng chơi cùng lúc** (≈ 200 kết nối Realtime, giới hạn gói Free) hoặc p95 thời gian nhận nước > 1 s → đổi Postgres Changes sang Broadcast phát từ trigger DB, sau đó mới tính tới gói trả phí.
- Hạn mức Realtime gói Free (tin nhắn/tháng, 100 tin/giây) dùng > 70% → kiểm tra lại số sự kiện mỗi nước trước khi đổi kiến trúc.

### 2.2 Phát hiện mất kết nối và rời phòng (mới ở v1.1)

Spec v1.1 (FR-010 AC1, AC6–AC8) cần: hiện "Đối thủ đang offline" ≤ 15 s; mất kết nối (mất mạng, tắt app, app ở nền) **> 60 s** = rời phòng = thua, đối thủ thấy trong ≤ 75 s; **< 60 s** thì vẫn ở trong ván. Vì kết quả này quyết định thắng thua, nó phải do server quyết định (FR-009 AC4).

| Phương án | Ưu điểm | Nhược điểm | Độ phức tạp |
|---|---|---|---|
| **A. Heartbeat RPC mỗi 4 s vào bảng `player_presence`; mọi RPC tự gỡ người im > 64 s (đánh giá lười); `pg_cron` mỗi phút** | Server là nguồn sự thật, một đồng hồ duy nhất; không thêm thành phần nào; người còn kết nối tự kéo việc phát hiện nên đạt ≤ 13 s và ≤ 68 s chỉ bằng tính toán; heartbeat không sửa `rooms` nên không sinh sự kiện realtime; test được bằng cách lùi `last_seen_at` | Mỗi máy 15 RPC/phút suốt ván (pin, mạng); khi không ai gọi RPC, phòng trống sống thêm ≤ 60 s; sai số 1 chu kỳ (vùng xám 60–64 s); thêm 1 bảng | **Thấp** |
| B. Realtime Presence (như plan v1.0) + client báo "đối thủ rời" sau 60 s | Có sẵn trong `supabase_flutter`, ít RPC | Server không kiểm chứng được lời báo, client sửa code tự xử thắng (vỡ FR-009 AC4); mất mạng thật có thể 30–60 s mới rớt khỏi Presence → khó đạt ≤ 15 s; cả 2 cùng mất mạng thì không ai báo; kênh Presence giả được | Thấp nhưng **không đạt spec** |
| C. Heartbeat + `pg_cron` mỗi 5 s ghi cờ online vào `rooms`, đẩy qua realtime | Mô hình đẩy, không phụ thuộc người kia còn gọi | ≈ 17 000 lần chạy cron/ngày, bảng log cron phình; mỗi lần đổi cờ thêm sự kiện realtime; vẫn cần heartbeat → nhiều thành phần hơn A mà không thêm gì spec cần | Trung bình |
| D. Edge Function / server riêng giữ WebSocket | Biết ngay khi socket đóng | Loại theo ADR-0003, ADR-0004 (thêm thành phần, cold start, rủi ro chi phí) | Cao |

**Chọn: A** (ADR-0007). **Lý do:** cách đơn giản nhất mà server vẫn quyết định; đạt mọi ngưỡng FR-010 (bảng `contracts/realtime.md` §3.4); không thêm dependency hay dịch vụ.

**Dấu hiệu cần chuyển sang thiết kế phức tạp hơn:** > 50 phòng cùng lúc (≈ 25 RPC/s chỉ cho heartbeat) → chuyển heartbeat sang Realtime Broadcast + kiểm tra phía server theo lô; spec đòi sai số < 2 s; cần thông báo khi app ở nền (push).

## 3. Thiết kế

### 3.1 Module

Mỗi module chỉ gọi module khác qua API công khai (file `<module>.dart` export); không đọc thẳng dữ liệu của module khác (constitution mục 2).

| Module | Nội dung | Được phụ thuộc vào | Flutter? |
|---|---|---|---|
| `game_core` | `Mark`, `Cell`, `BoardType`, `GameMode`, `GameState`, luật 3×3 và vô hạn, kiểm tra thắng/hòa, giới hạn toạ độ | — | **Không** (Dart thuần) |
| `ai` | AI 3×3 (Dễ / Trung bình / Khó minimax), AI vô hạn (heuristic + alpha-beta có giới hạn thời gian) | `game_core` | **Không** |
| `settings` | `AppSettings`, lưu/đọc bằng `shared_preferences`, kiểm tra tên hiển thị | — | Có |
| `sound` | `SoundService` bọc `audioplayers`; hàm thuần `outcomeSound(...)` | `settings`, `game_core` | Có |
| `board_ui` | Widget bàn 3×3, bàn vô hạn (pan/zoom, vẽ vùng nhìn thấy), tô đường thắng | `game_core` | Có |
| `local_play` | Màn chính, chọn chế độ/bàn/mức, controller đấu máy và 2 người cùng máy | `game_core`, `ai`, `board_ui`, `sound` | Có |
| `online` | `OnlineRepository` (interface) + `SupabaseOnlineRepository`, `OnlineGameController` (gồm heartbeat và theo dõi vòng đời app), màn tạo/vào phòng/ván online | `game_core`, `board_ui`, `sound`, `settings` | Có; **chỉ module này import `supabase_flutter`** |
| `app` | `main.dart`, khoá màn dọc, theme sáng/tối, điều hướng (Navigator mặc định), `ProviderScope` | tất cả | Có |

API chi tiết: `contracts/game-core-api.md`.

### 3.2 Cấu trúc repo

```
tic_tac_toe/
├─ .specify/               constitution, templates, prompts (bộ sdd-workspace)
├─ .github/                CODEOWNERS, workflows/lock-tests.yml, workflows/ci.yml
├─ docs/adr/               ADR-0001 … ADR-0007
├─ specs/001-tic-tac-toe/  spec, plan, data-model, contracts/, checklist, tasks, analysis, converge-report
├─ lib/                    (= src/ của quy trình, ADR-0006)
│  ├─ main.dart
│  ├─ app/
│  └─ modules/{game_core,ai,settings,sound,board_ui,local_play,online}/
├─ test/                   unit + widget test (khoá ở bước 7)
│  ├─ fixtures/            win_cases.json, infinite_puzzles.json, input_cases.json, ai_config.json
│  └─ server/              test gọi Supabase project test thật (tag `server`)
├─ integration_test/       luồng chính + hiệu năng trên emulator (khoá ở bước 7)
├─ supabase/
│  ├─ migrations/          0001_init.sql, 0002_cron.sql
│  └─ rollback/            0001_init_down.sql, 0002_cron_down.sql
├─ assets/sounds/          place.wav, win.wav, lose.wav, draw.wav + CREDITS.md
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
      C->>C: khoá bàn (T0 = tới lượt máy)
      par gọi AI ngay
        C->>AI: compute(chooseMove, state)
        AI-->>C: cell (quá T0 + 1,5 s hoặc lỗi → nước dự phòng)
      and độ trễ
        C->>C: chờ 0,3–0,8 s từ T0
      end
      C->>C: hộp xác nhận đang mở thì giữ nước tới khi hộp đóng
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
- **Một sự kiện realtime duy nhất:** client chỉ nghe `UPDATE` trên dòng `rooms` của mình. Dòng này chứa `move_count` và `last_move`; nếu `move_count` nhảy quá 1 (lỡ sự kiện) thì client tải lại `moves`.
- **Ghi chỉ qua RPC:** RLS chỉ có policy `select` cho người chơi trong phòng; không có policy `insert/update/delete`, nên client bị sửa code cũng không ghi thẳng được.
- **Chống ghi trùng/đồng thời:** mọi RPC khoá dòng `rooms` (`for update`); `make_move` nhận `expected_seq`. 2 người vào cùng lúc → đúng 1 người vào (FR-008 AC10). Mỗi người 1 phòng nhờ khoá chính `player_presence.user_id` (FR-008 AC9).
- **Gửi nước thất bại (FR-009 AC5):** gỡ quân, báo "Gửi thất bại, thử lại", **không tự gửi lại**. Nếu server thật ra đã nhận (mất phản hồi), sự kiện realtime sẽ vẽ lại quân theo server.
- **Không có vào lại phòng (spec v1.1):** `join_room` không còn nhánh vào lại; app không lưu `room_id`; mở lại app luôn ở màn chính.

### 3.3a Mất kết nối, nền/foreground, rời phòng (FR-010, FR-011 AC4)

```mermaid
sequenceDiagram
  participant A as Máy A
  participant DB as Supabase (RPC)
  participant B as Máy B
  loop mỗi 4 s khi foreground
    A->>DB: heartbeat(room) → cập nhật last_seen_at(A), gỡ ai im > 64 s
    DB-->>A: presence_state (opponent_online)
    B->>DB: heartbeat(room)
    DB-->>B: presence_state
  end
  Note over B: B mất mạng / xuống nền / bị tắt tại thời điểm d
  A->>DB: heartbeat (d+9..13 s)
  DB-->>A: opponent_online = false → "Đối thủ đang offline"
  alt B quay lại trước d+60 s
    B->>DB: heartbeat → OK, tải lại phòng + nước đi, chơi tiếp (AC7)
    A->>DB: heartbeat → opponent_online = true → ẩn trạng thái (AC1)
  else B im > 64 s kể từ lần liên lạc cuối
    A->>DB: heartbeat (≤ d+68 s)
    DB->>DB: remove_player(B): A thắng, end_reason = leave
    DB-->>A: UPDATE rooms (realtime) → "Bạn thắng", "Đối thủ đã rời phòng" (AC6)
    B->>DB: heartbeat (khi quay lại) → NOT_A_PLAYER / ROOM_NOT_FOUND
    B->>B: "Bạn đã rời phòng do mất kết nối quá 60 giây" → màn chính (AC8)
  end
```

- **Ai tính:** server, theo đồng hồ server, đo từ lần liên lạc thành công cuối (mọi RPC của người đó). Tham số H = 4 s, T_off = 9 s, T_leave = 64 s; bảng chứng minh đạt ngưỡng ở `contracts/realtime.md` §3.4.
- **Nền:** `OnlineGameController` theo dõi `AppLifecycleState`; `hidden`/`paused` → dừng heartbeat, đóng kênh, không gọi `leave_room`. `resumed` → heartbeat ngay → tải lại `rooms` + `moves` → mở lại kênh. Mở Cài đặt từ màn ván là `Navigator.push`, không đổi vòng đời app, heartbeat vẫn chạy (FR-015 AC2).
- **Tắt app:** không có gì chạy; server gỡ người đó sau 64 s như mất mạng. Mở lại app trong khoảng đó vẫn vào màn chính (spec mục 8, điểm suy ra 4). Nếu người đó tạo/vào phòng mới khi server chưa gỡ → `ALREADY_IN_ROOM`, app hiện "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút."; không tự rời phòng cũ sớm (FR-008 AC9).
- **Rời chủ động** (nút "Rời phòng", nút quay lại có xác nhận ở màn chờ hoặc màn ván): `leave_room` → nếu đang chơi thì thua ngay (FR-001 AC3, FR-010 AC4). **Đầu hàng:** `resign` sau hộp xác nhận; huỷ thì không gọi gì (FR-010 AC3).
- **Phòng trống bị xoá ngay** khi người cuối rời (FR-010 AC5); chủ phòng rời lúc đang chờ cũng xoá ngay. Khi không ai gọi RPC (cả 2 mất kết nối), cron mỗi phút xoá; `join_room` cũng tự gỡ người hết hạn trước khi tìm phòng, nên mã phòng đã "chết" luôn trả "Không tìm thấy phòng".
- **Chơi lại khi đối thủ đã rời (FR-011 AC4):** dòng `rooms` có `host_id`/`guest_id` của đối thủ = null → UI ẩn "Chơi lại", hiện "Đối thủ đã rời phòng", chỉ còn "Rời phòng"; nếu mình đang chờ đối thủ đồng ý thì chuyển ngay sang trạng thái này. Server cũng chặn bằng `OPPONENT_LEFT`.

### 3.4 Bàn vô hạn (FR-003, NFR-005)
- Quân lưu thưa `Map<Cell, Mark>`; không cấp phát lưới.
- Widget dùng `InteractiveViewer.builder` (có sẵn trong Flutter SDK) + `CustomPainter` chỉ vẽ các ô trong vùng nhìn thấy. Ô gốc 40 px, `minScale` 0.5, `maxScale` 2.0 → ô hiển thị 20–80 px (AC5).
- Đặt quân bằng `onTapUp`, đổi toạ độ màn hình sang toạ độ ô bằng ma trận nghịch đảo; Flutter tự huỷ tap khi cử chỉ đã thành vuốt (AC6).
- Mở ván căn giữa ô (0,0) (AC1). Nút "Về nước cuối" animate tới nước cuối (AC7); **ẩn/làm mờ và không có tác dụng khi `lastMove == null`** (AC9).
- **Biên ±10 000 (AC8):** `game_core` từ chối ô ngoài khoảng (biên −10 000 và 10 000 đặt được). Vùng cuộn được giới hạn: kích thước nội dung của `InteractiveViewer` = 20 001 × 20 001 ô, `boundaryMargin` = 0, nên không cuộn ra ngoài vùng này. Test: kéo mạnh về một phía rồi đọc `TransformationController` để kiểm tra không vượt biên.

### 3.5 AI (FR-006, FR-007)
- **3×3:** Dễ = ngẫu nhiên ô trống. Trung bình = thắng ngay → chặn → ngẫu nhiên. Khó = minimax đầy đủ có ghi nhớ (≤ 9! nút, tức thì); test duyệt toàn bộ cây ván để chứng minh không thua (FR-006 AC4).
- **Vô hạn:** ứng viên = ô trống cách quân có sẵn ≤ 2 ô. **Bàn trống → (0,0) ở mọi mức** (FR-007 AC8). Hàm đánh giá chấm mẫu trên các đoạn 5 ô đi qua ứng viên (năm > bốn mở > bốn bị chặn ≈ ba thoáng > …), cộng điểm tấn công + phòng thủ. Mọi mức: có nước thắng ngay thì đi luôn (AC2).
  - **Dễ (AC3):** ngẫu nhiên trong các ô trống cách quân gần nhất ≤ 1 ô; khi người chơi có 4 quân liền, chặn nếu `random.nextBool()`. Test: 200 lần với seed cố định, tỉ lệ chặn trong 35–65%.
  - **Trung bình (AC4):** luôn chặn khi người chơi có 4 quân liền hoặc "ba thoáng" (3 quân liền nhau, không tính ba gãy X·XX, 2 đầu trống); còn lại chọn nước điểm cao nhất (nhìn 1 nước).
  - **Khó (AC5, AC6):** alpha-beta + iterative deepening, giữ 10 ứng viên tốt nhất mỗi tầng, ngân sách **1,0 s** (dư 0,5 s cho ≤ 1,5 s). Test tỉ lệ (≥ 90% thế cờ, ≥ 80% thắng Trung bình trong 50 ván) chạy với **độ sâu cố định** `AiLimits.depth(n)`; test thời gian chạy riêng với `AiLimits.time` trên máy ảo chuẩn. Thế "phải chặn" đúng nếu nước máy thuộc tập ô chặn được.
- AI là hàm thuần `chooseMove(GameState) → Cell`, nhận `Random` có seed và `AiLimits` để test lặp lại được. Controller gọi qua Isolate để UI vẫn cuộn/chạm được (AC6).
- Độ trễ 0,3–0,8 s (FR-006 AC5) do controller thêm, lấy từ `Random` tiêm vào; test dùng đồng hồ giả của `flutter_test`. AI được gọi ngay khi tới lượt máy, song song với độ trễ; máy đặt quân lúc max(hết trễ, có nước), hộp xác nhận Ván mới/rời ván đang mở thì máy chờ (spec v1.5, `contracts/game-core-api.md` §3).
- **Huỷ nước máy (FR-004 AC5):** mỗi ván có `gameToken`; "Ván mới" hoặc rời ván đổi token; kết quả AI hay hẹn giờ trễ về với token cũ thì bỏ (không đặt quân, không âm thanh).

### 3.6 Âm thanh (FR-012, FR-013)
- `SoundService` có 4 hiệu ứng `place`, `win`, `lose`, `draw`. `place` dùng `AudioPool` của `audioplayers` để trễ thấp (≤ 100 ms, AC1); nạp sẵn khi mở app.
- Một chỗ gọi duy nhất trong mỗi controller: quân được **chấp nhận** → `place`; nước làm ván kết thúc → `playSequence([place, outcomeSound(result, mode, mySide)])`: âm kết quả bắt đầu khi `place` phát xong, không chồng (AC9). Online: thua do đầu hàng hoặc tự rời (nút "Rời phòng"/quay lại khi đang chơi) → `lose` rồi mới về màn chính (AC4); **bị tính rời do mất kết nối** (`exitedByTimeout`) → **không phát âm**, chỉ hiện thông báo FR-010 AC8 (AC4); thắng vì đối thủ đầu hàng/rời (kể cả mất kết nối) → `win` như thường (AC3).
- Công tắc tắt → service không phát gì (FR-013), đọc công tắc mỗi lần phát nên có hiệu lực ngay. iOS dùng audio context `ambient` để tôn trọng nút im lặng (AC6); Android theo âm lượng media. Không rung (AC7).
- File **WAV** (iOS không phát được OGG; WAV đọc được độ dài từ header nên test tự động kiểm tra thắng/thua 1–2 s, hòa 0,8–1,2 s). Nguồn CC0 (Kenney.nl hoặc Freesound lọc CC0), ghi nguồn và giấy phép ở `assets/sounds/CREDITS.md` (AC8). Mon nghe thử và chọn.
- **Kiểm tra tay (NFR-008):** cảm nhận AC1, AC3–AC5, trễ ≤ 100 ms của AC1, nút im lặng iOS của AC6. Mon nghe 1 lần trên máy thật, ghi vào báo cáo Converge. Phần đo được (âm nào được gọi, thứ tự, độ dài file, công tắc, audio context) có test tự động.

### 3.7 Giao diện và cài đặt (FR-001, FR-004, FR-014, FR-015, NFR-009)
- **Luồng màn hình (FR-001):** Màn chính (3 chế độ + Cài đặt) → Đấu với máy: chọn bàn, mức, đi trước/sau → ván. 2 người cùng máy: chọn bàn → ván. Chơi online: **Tạo phòng** → chọn bàn → màn chờ (mã, nút sao chép, "Đang chờ đối thủ"); **Vào phòng** → nhập mã, **không chọn bàn** → màn ván. Màn ván online luôn ghi loại bàn của phòng ("Bàn 3×3" / "Bàn vô hạn") lấy từ `room_state.board_type` (AC2).
- **Quay lại khi đang trong ván (AC3):** `PopScope` chặn nút quay lại (cả cử chỉ vuốt iOS và nút back Android), hiện hộp xác nhận; huỷ → không đổi gì; đồng ý → offline: về màn chính, huỷ nước máy; online: hộp ghi rõ "rời ván đang chơi là thua", đồng ý → `leave_room`.
- **Thông báo kết quả (FR-004 AC1):** 2 người cùng máy "X thắng"/"O thắng"/"Hòa"; đấu máy "Bạn thắng"/"Máy thắng"/"Hòa"; online "Bạn thắng"/"Bạn thua"/"Hòa". "Ván mới" giữ chế độ, bàn, mức khó và bên đi trước (AC2).
- **Không lưu ván (FR-004 AC6):** state ván chỉ trong bộ nhớ; mở lại app luôn vào màn chính.
- Material 3, `ColorScheme.fromSeed` sáng/tối; `MaterialApp.themeMode` theo `AppSettings.themePreference` (mặc định `system`; Flutter tự đổi khi hệ thống đổi). Màu chữ, quân X/O chọn để tương phản ≥ 4.5:1 ở cả 2 chế độ; widget test tính tỉ lệ tương phản từ `ColorScheme` (FR-014 AC4).
- Cài đặt mở bằng `Navigator.push` đè lên màn ván nên ván không mất (FR-015 AC2). Đổi tên khi đang ở phòng chỉ áp dụng cho phòng sau (FR-015 AC3), vì tên được gửi lên server một lần lúc tạo/vào phòng.
- Tên hiển thị: cắt khoảng trắng 2 đầu, đếm theo ký tự người đọc thấy bằng `String.characters`; rỗng hoặc > 20 → lỗi tại ô nhập (FR-008 AC8). Mã phòng: tự in hoa, bỏ dấu cách và `-`, sai → "Mã phòng không hợp lệ" (FR-008 AC6).
- **Chỉ màn dọc (NFR-009):** `SystemChrome.setPreferredOrientations([portraitUp])` trong `main()`, `android:screenOrientation="portrait"`, `Info.plist` chỉ khai báo portrait (cả iPhone và iPad) + `UIRequiresFullScreen`. Máy tính bảng dùng cùng bố cục.
- Điều hướng bằng Navigator mặc định (≈ 9 màn), không thêm package router.

### 3.8 Cấu hình và secret (NFR-004)
- `env.json` (gitignore) chứa `SUPABASE_URL`, `SUPABASE_ANON_KEY`; chạy `flutter run --dart-define-from-file=env.json`. `env.test.json` cho project test, có thêm `SUPABASE_SERVICE_ROLE_KEY` của **riêng project test** để test gọi `cleanup_stale_rooms` và lùi `player_presence.last_seen_at` (khoá này là secret thật, chỉ nằm trên máy, không bao giờ dùng trong app). Commit `env.example.json` giá trị giả.
- Supabase chỉ khởi tạo khi người chơi vào chế độ online lần đầu, nên thiếu `env.json` hoặc mất mạng không ảnh hưởng chế độ offline (NFR-002).

### 3.9 Mô hình dữ liệu và hợp đồng
- **Mô hình dữ liệu:** xem `data-model.md`.
- **API / hợp đồng:** xem `contracts/`.

> Lưu ý cho bước 7: bước Test chỉ đọc `spec.md`, `data-model.md`, `contracts/` (không đọc plan). Vì vậy mọi tên hàm, enum, mã lỗi, khoá lưu trữ và điểm tiêm phụ thuộc mà test cần đều được ghi trong `data-model.md` và `contracts/`.

### 3.10 Chiến lược kiểm thử

| Lớp | Cách test | Yêu cầu |
|---|---|---|
| Luật chơi | Unit test Dart thuần, `win_cases.json` | FR-002, FR-003 AC2–4, AC8, FR-004 |
| AI | Unit test có seed (`ai_config.json`); Khó 3×3 duyệt toàn bộ cây; vô hạn: 200 lần Dễ, thế cờ `infinite_puzzles.json` + 50 ván tự đấu ở độ sâu cố định; (0,0) khi bàn trống | FR-006, FR-007 |
| Cài đặt, theme, âm thanh | Unit + widget test, `SharedPreferences.setMockInitialValues`, `SoundPlayer` giả (mocktail) ghi thứ tự/thời điểm, đọc độ dài WAV, `platformDispatcher.platformBrightnessTestValue` | FR-012 – FR-015 |
| UI | Widget test (gồm `PopScope` quay lại, huỷ nước máy, nút "Về nước cuối" khi bàn trống, biên cuộn) | FR-001, FR-003 AC1, AC5–9, FR-004, FR-005, FR-006 AC1, AC5 |
| Màn dọc | Widget test bắt lời gọi `SystemChrome.setPreferredOrientations`; unit test đọc `AndroidManifest.xml`, `Info.plist` | NFR-009 |
| Online phía app | Unit test `OnlineGameController` với `OnlineRepository` giả (mocktail) + đồng hồ giả: heartbeat 4 s, nền/foreground (`handleAppLifecycleStateChanged`), `leftByTimeout`, đối thủ rời khi chờ chơi lại, gửi lỗi không tự gửi lại, tên không đổi khi đang ở phòng | FR-008 – FR-011 phía client, FR-015 AC3 |
| Online phía server | Test Dart tạo 2 client Supabase ẩn danh gọi RPC thật trên project **ttt-test**; mất kết nối mô phỏng bằng `service_role` lùi `last_seen_at` (10 s, 50 s, 65 s) rồi gọi `heartbeat` / `cleanup_stale_rooms` | FR-008 – FR-011, FR-009 AC2–4, FR-010 AC1, AC3–AC8 |
| Dart = SQL | `win_cases.json` qua `game_core` và `make_move`; `input_cases.json` qua hàm Dart và `create_room`/`join_room` | FR-003, FR-008 AC6, AC8, FR-009 AC4 |
| Thời gian online | 2 client thật, mỗi mốc 20 lần, đạt nếu ≥ 19/20 trong ngưỡng (mạng chuẩn) | FR-008 AC2, FR-009 AC1 |
| Hiệu năng | `integration_test` trên **máy ảo chuẩn** (Pixel 6, API 34, 4 GB, tăng tốc phần cứng, trên Mac): cuộn bàn 300 quân, đo khung hình; AI Khó ≤ 1,5 s | NFR-005, FR-007 AC6 |

- Tên test: `test('test_FR_002_AC3_<mo_ta>', ...)` (constitution mục 6).
- `dart_test.yaml` khai báo tag `server` và `perf`; CI chạy `flutter test --exclude-tags server,perf`; test server và hiệu năng chạy tay trên Mac (máy ảo chuẩn) với `env.test.json`.
- **Ngoại lệ kiểm tra tay (NFR-008):** chỉ các phần ghi "kiểm tra tay" ở FR-012 (xem 3.6). Không có ngoại lệ nào khác.

### 3.11 Làm việc trên 2 máy (ADR-0005)
- Windows (ban ngày): code Dart, unit/widget test, Android Emulator, Supabase. Mac (buổi tối): iOS Simulator, phần riêng iOS, test online iOS ↔ Android.
- GitHub **public** (Mon đổi 2026-12-09 để bật được branch protection miễn phí), push cuối mỗi buổi; FVM `.fvmrc` cùng phiên bản Flutter; `.gitattributes` ép LF; commit `pubspec.lock` và `ios/Podfile.lock`; `env*.json` tạo tay trên mỗi máy.

### 3.12 Thứ tự phase (để bước 5 chia task)

| Phase | Nội dung | FR | Mốc |
|---|---|---|---|
| 0 | Môi trường 2 máy, repo, khung module, CI, khoá màn dọc | NFR-009 | Ngày 1 |
| 1 | `game_core` 3×3, màn chính, 2 người cùng máy 3×3 | FR-001, 002, 004, 005 | Ngày 2 |
| 2 | Cài đặt, theme, âm thanh | FR-012 – 015 | Ngày 3 |
| 3 | AI 3×3 | FR-006 | Ngày 3 → **v0.1 offline 3×3** |
| 4 | Bàn vô hạn + AI vô hạn | FR-003, 007, NFR-005 | Ngày 4–5 |
| 5 | Online (gồm heartbeat, nền/foreground, rời do mất kết nối) | FR-008 – 011 | Ngày 6–7 |

## 4. Dependency mới

Mon đã duyệt 4 package app + 1 dev ở bước Clarify (Q10), thêm `material_ui` ngày 2026-12-09. Phiên bản dưới đây là ràng buộc tối thiểu (kiểm tra trên pub.dev ngày 2026-12-08); phiên bản thật chốt bằng `pubspec.lock` ở task tạo repo.

| Thư viện | Phiên bản | Lý do | Đã duyệt |
|---|---|---|---|
| `flutter_riverpod` | ^3.4 | State + tiêm phụ thuộc (thay repository/service bằng bản giả khi test). Không dùng codegen | [x] Q10 |
| `shared_preferences` | ^2.5 | Lưu âm thanh, theme, tên hiển thị (FR-013 AC3, FR-014 AC3, FR-008 AC5) | [x] Q10 |
| `audioplayers` | ^6.8 | Phát 4 âm thanh, `AudioPool`, audio context iOS `ambient` | [x] Q10 |
| `supabase_flutter` | ^2.18 (dòng 2.x) | Auth ẩn danh, RPC, Realtime (không còn dùng Presence từ v1.1). **Chưa lên 3.0**: bản 3.0 mới ra tháng 11/2026 với nhiều thay đổi breaking (Realtime đổi sang Stream, `anonKey` → `publishableKey`), tài liệu và ví dụ còn ít. Xem lại khi có lý do | [x] Q10 |
| `material_ui` | ^1.1 | Widget Material (`MaterialApp`, `Scaffold`, `Switch`, hộp thoại…). Package chính thức của nhóm Flutter, tách khỏi SDK; từ Flutter 3.50 `package:flutter/material.dart` bị deprecated ([hướng dẫn](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui)). Import `package:material_ui/material_ui.dart`. `cupertino_ui` chỉ có mặt như phụ thuộc gián tiếp, app không import | [x] Mon duyệt 2026-12-09 (tasks.md Đề xuất 2) |
| `mocktail` (dev) | ^1.0 | Giả `OnlineRepository`, `SoundService` trong test | [x] Q10 |
| `flutter_lints` (dev) | theo SDK | Lint; có sẵn khi `flutter create` | [x] Mon duyệt 2026-12-08 |
| `flutter_test`, `integration_test` (dev) | theo SDK | Thuộc Flutter SDK, không phải package ngoài | [x] Mon duyệt 2026-12-08 |

Công cụ (không phải package của app, đều miễn phí): FVM (khoá phiên bản Flutter), Supabase CLI qua `npx` (tuỳ chọn, có thể thay bằng SQL Editor trên dashboard), GitHub Actions cho CI.

**So với bản plan trước chỉ thêm `material_ui`** (Mon duyệt 2026-12-09, bước 6 Analyze). Đếm ký tự tên theo grapheme dùng `String.characters` từ `package:characters`, được `package:flutter/widgets.dart` export sẵn (đã kiểm tra mã nguồn Flutter ngày 2026-12-08); đọc độ dài WAV bằng Dart thuần; khoá màn dọc bằng `SystemChrome` của SDK; vòng đời app bằng `AppLifecycleListener` của SDK.

**Không dùng:** `cupertino_icons` (`flutter create` tự thêm, app không dùng; bỏ ở T-010), package router, `connectivity_plus` (kiểm tra mạng bằng lời gọi thử tới Supabase có timeout), Flame/game engine, `fake_async` riêng (dùng đồng hồ giả của `flutter_test`), pgTAP (test server viết bằng Dart).

## 5. Rủi ro và cách xử lý

| Rủi ro | Ảnh hưởng | Cách xử lý |
|---|---|---|
| Luật thắng Dart và PL/pgSQL lệch nhau | Kết quả online khác bản offline | `win_cases.json` chạy qua cả 2; với online, server là nguồn sự thật |
| Mon mới học Dart, Riverpod, PL/pgSQL trong 7 ngày | Trễ phase 4–5 | v0.1 sau 3 ngày là mốc an toàn; cắt trước tiên: tinh chỉnh AI vô hạn Khó và test hiệu năng |
| AI vô hạn Khó khó đạt 90% thế cờ + 80% thắng | Phase 4 kéo dài | Bộ thế cờ cố định từ đầu; tinh chỉnh hàm đánh giá có giới hạn thời gian |
| Project Supabase Free tự tạm dừng sau 7 ngày không dùng | Online và test server lỗi khi quay lại | Ghi cách Restore trong README; test server báo rõ khi không kết nối được project |
| Máy công ty không có Docker | Không chạy Supabase local | Dùng project cloud `ttt-test` riêng cho test |
| Emulator trên Windows chậm (không có tăng tốc phần cứng) | Test hiệu năng fail giả | Spec v1.1 đã chốt **máy ảo chuẩn chạy trên Mac**; test `perf` chỉ tính kết quả trên Mac |
| Hành vi nền khác nhau giữa iOS và Android (Android có thể vẫn chạy timer ở nền) | Android vẫn gửi heartbeat khi ở nền → không bị tính mất kết nối, sai FR-010 AC6 | Controller **tự dừng** heartbeat ở `hidden`/`paused`, không dựa vào hệ điều hành; test bằng `handleAppLifecycleStateChanged` |
| Vùng xám 60–64 s | Test tự động ở đúng 60–64 s lúc xanh lúc đỏ | Test dùng biên an toàn: ≤ 50 s (AC7) và ≥ 65 s (AC6); đúng spec v1.2: < 60 s không bao giờ bị tính rời, > 64 s chắc chắn bị tính rời (FR-010 AC6, AC7) |
| Heartbeat 4 s làm tăng số RPC | Với gói Free hiện tại không có giới hạn số request API, chỉ giới hạn băng thông (5 GB/tháng); 1 phòng ≈ 2 MB/giờ | Theo dõi trên dashboard; dấu hiệu ở §2.2 |
| Lỗi chỉ có trên iOS phát hiện chậm 1 buổi | Sửa trễ | Phần riêng iOS (âm thanh, safe area) kiểm tra ngay buổi tối cùng ngày |

## 6. Migration và rollback

**Có thay đổi schema** (chỉ phần online, phase 5). Chưa có repo và chưa có migration nào được áp dụng, nên thay đổi v1.1 được viết thẳng vào `0001_init.sql`, không cần migration chuyển tiếp.

- `supabase/migrations/0001_init.sql`: bảng `rooms`, `moves`, **`player_presence`**, index, RLS, 7 hàm RPC + các hàm nội bộ (`expire_stale_players`, `remove_player`, `normalize_room_code`, `display_name_length`), quyền `execute` chỉ cho role `authenticated` (riêng hàm nội bộ không cấp), thêm `rooms` vào publication `supabase_realtime`.
- `supabase/migrations/0002_cron.sql`: bật extension `pg_cron`, hàm `cleanup_stale_rooms()`, job chạy mỗi phút, job dọn `cron.job_run_details` cũ hơn 1 ngày chạy mỗi ngày.
- Mỗi file có file ngược trong `supabase/rollback/` (`0002_cron_down.sql`: huỷ 2 job, xoá hàm; `0001_init_down.sql`: bỏ khỏi publication, xoá hàm, xoá bảng `player_presence`, `moves`, `rooms`). Rollback theo thứ tự ngược.
- Áp dụng trên `ttt-test` trước, test server xanh rồi mới áp dụng trên `ttt-dev`. Cách chạy: SQL Editor hoặc `npx supabase db push`.
- Dữ liệu chỉ là phòng đang chơi (không có lịch sử, FR-004 AC4), nên rollback làm mất phòng đang mở là chấp nhận được; ghi rõ trong file down.
- Sửa hàm sau này: migration mới dùng `create or replace function`, file down chứa bản hàm cũ. Đổi ngưỡng T_off/T_leave = migration thay hàm hằng số.

**Rollback app:** mỗi phase merge vào `main` có tag (`v0.1`, `v0.2`…); rollback bằng `git revert` hoặc build lại từ tag. App không lên store nên không có bản cũ trên máy người dùng, nhưng trong cùng phase, hàm RPC mới phải tương thích với client cũ (chỉ thêm tham số có mặc định).

**Rollback tài liệu:** plan theo spec v1.0 lưu nguyên ở `archive/plan-v1.0/`, theo spec v1.1 ở `archive/plan-v1.1/`.

## 7. Phản biện

> Đóng vai reviewer khó tính. Điểm 1, 2, 6, 8 (cũ 9), 9 (cũ 10) giữ từ bản trước; điểm 3, 4, 5, 7 viết lại hoặc mới cho v1.1. Điểm cũ về "kênh Presence giả được" và "mất quyền vào lại phòng khi gỡ app" không còn vì đã bỏ Presence và bỏ vào lại phòng.

1. **Luật thắng có 2 bản** (Dart và PL/pgSQL), nay thêm **quy tắc tên/mã có 2 bản**. Test vector chung chỉ bắt được trường hợp có trong file; một lỗi biên vẫn có thể lọt. Đây là cái giá trực tiếp của việc chọn A thay vì C.
2. **Test server phụ thuộc Internet và một project cloud.** Chậm, có thể đỏ vì mạng, hỏng khi project bị tạm dừng. Không chạy trong CI vì cần secret, nên CI không bảo vệ phần server; chỉ dựa vào Mon chạy tay. Spec v1.1 còn thêm nhiều luật thời gian chỉ test được ở đây.
3. **Luật 60 s khắc nghiệt với chủ phòng đang chờ.** Luồng tự nhiên là tạo phòng → sao chép mã → mở Zalo/Messenger gửi cho bạn. Nếu việc đó quá 60 s, app ở nền nên phòng bị xoá, quay lại thì thấy "Bạn đã rời phòng do mất kết nối quá 60 giây". Đúng spec, nhưng người dùng sẽ ngạc nhiên. Tương tự: nhận cuộc gọi giữa ván > 60 s là thua. Spec v1.2 đã xác nhận đây là ý muốn (thuật ngữ "Mất kết nối", FR-010 AC6); điểm yếu về trải nghiệm vẫn còn.
4. **Heartbeat 4 s tốn hơn hẳn bản cũ (20 s).** Mỗi máy 15 RPC/phút suốt thời gian ở phòng: tốn pin và dữ liệu di động hơn, và mỗi lần là một kết nối HTTPS ngắn. Chấp nhận được ở quy mô 1–2 người, nhưng là thứ đầu tiên phải đổi nếu có nhiều người chơi.
5. **Vùng xám 60–64 s và phụ thuộc "người còn lại".** Server đo từ lần liên lạc cuối nên chỉ bảo đảm "< 60 s không bị tính rời" và "> 64 s chắc chắn bị tính rời". Việc phát hiện kịp ≤ 75 s dựa vào việc đối thủ còn gửi heartbeat; nếu đối thủ cũng vừa mất mạng thì chỉ cron mỗi phút xử lý. Đúng với spec (không ai nhìn thấy thì không có ngưỡng hiển thị) nhưng khó giải thích khi debug.
6. **Logic nghiệp vụ nằm trong PL/pgSQL**: không có breakpoint, lỗi hiện dưới dạng chuỗi exception. v1.1 thêm `expire_stale_players` chạy trong **mọi** RPC: lỗi ở hàm này làm hỏng toàn bộ chế độ online chứ không chỉ việc dọn phòng.
7. **Không có thông báo khi chính mình mất mạng lúc đang ở foreground.** Spec không nói; plan để heartbeat lỗi thì im lặng thử lại. Người chơi có thể đặt quân, nhận "Gửi thất bại, thử lại", mà không biết đồng hồ 60 s của mình đang chạy. Spec v1.2 chốt không thông báo (mục 6 Ngoài phạm vi); điểm yếu về trải nghiệm vẫn còn.
8. **Test AI vô hạn tốn thời gian.** 50 ván tự đấu chạy ở độ sâu cố định để nhanh và lặp lại được (spec v1.1 cho phép), nhưng khi đó test tỉ lệ không đo đúng cấu hình chạy thật (giới hạn 1 s); máy thật có thể yếu hơn ở độ sâu đạt được trong 1 s.
9. **Riverpod 3 cho người mới** thêm một lớp khái niệm giữa lúc đang học Dart. `setState` đủ cho offline; Riverpod chỉ thật sự có lợi ở online và khi test (ADR-0002).
10. **Lịch 7 ngày không có dự phòng, và phase 5 vừa nặng thêm.** Spec v1.1 thêm vòng đời app, heartbeat, 3 trạng thái rời phòng, ALREADY_IN_ROOM và nhiều test server dùng `service_role`. Phase 5 nằm cuối, rủi ro nhất và giờ lớn hơn ≈ 30%.

## 8. Kịch bản

### 8.1 Tải tăng 10 lần
Tải dự kiến 1–2 người thử (1 phòng). Gấp 10 lần ≈ 10 phòng, 20 máy:
- Heartbeat: 20 máy × 15 lần/phút = 300 RPC/phút ≈ 5 RPC/s, mỗi lần 1 transaction nhỏ khoá 1 dòng; băng thông ≈ 20 MB/giờ. Gói Free không giới hạn số request API; 5 GB băng thông/tháng ≈ 250 giờ chơi ở mức này.
- Realtime: 20 kết nối / 200 cho phép. Heartbeat không sinh sự kiện realtime; mỗi nước 1 UPDATE tới 2 máy.
- Database: các phòng không tranh chấp nhau; `cleanup_stale_rooms` mỗi phút quét index `last_seen_at`.
- Kết luận: **không cần đổi gì**. Điểm nghẽn đầu tiên khi tăng tiếp là số RPC heartbeat (≈ 50 phòng) rồi tới số kết nối Realtime (≈ 100 phòng), xem dấu hiệu ở mục 2.

### 8.2 Một thành phần phụ thuộc bị lỗi

| Thành phần lỗi | Hệ quả | Cách xử lý trong thiết kế |
|---|---|---|
| Supabase sập / bị tạm dừng / mất mạng | Chỉ chế độ online không dùng được; người đang chơi sẽ bị tính mất kết nối nếu quá 60 s | Supabase khởi tạo lười, chỉ trong `online`; báo "Không có kết nối mạng" hoặc "Máy chủ không phản hồi" (FR-008 AC7); 2 chế độ offline không bị ảnh hưởng (NFR-002). Server sập thì không ai gửi được heartbeat; khi server sống lại, người quay lại trước sẽ thấy đối thủ hết hạn — chấp nhận ở dự án học |
| Realtime rớt giữa ván | Không thấy nước đối thủ | Heartbeat 4 s trả `move_count`/`game_no`; lệch thì tải lại. Kênh tự kết nối lại; khi `subscribed` thì tải lại `rooms` + `moves` |
| RPC lỗi khi đặt quân | Quân hiện trên máy mình nhưng server chưa nhận | Gỡ quân, báo "Gửi thất bại, thử lại" (FR-009 AC5); không tự gửi lại; nếu người chơi chạm lại, `expected_seq` làm việc này an toàn |
| `pg_cron` không chạy | Phòng mà không ai còn gọi RPC không bị xoá | Không ảnh hưởng ván đang chơi vì mọi RPC tự gỡ người hết hạn; `join_room` cũng tự gỡ nên mã phòng chết vẫn báo "Không tìm thấy phòng"; test server gọi `cleanup_stale_rooms()` trực tiếp |
| `expire_stale_players` lỗi | Mọi RPC online lỗi | Hàm nhỏ, có test server riêng cho từng nhánh; rollback bằng migration thay hàm |
| `audioplayers` lỗi | Không có tiếng | `SoundService` bắt lỗi, ghi log, game vẫn chạy |
| `shared_preferences` lỗi hoặc dữ liệu hỏng | Mất cài đặt | Đọc lỗi → dùng mặc định (âm thanh bật, theme hệ thống, tên rỗng) |
| AI Isolate lỗi hoặc quá giờ | Máy không đi | Lỗi, hoặc hết 1,5 s tính từ lúc tới lượt máy → controller tính nước dự phòng trên isolate chính: bàn 3×3 dùng đúng mức đã chọn (tính tức thì, Khó vẫn không thua), bàn vô hạn dùng mức Trung bình |

### 8.3 Rollback
Xem mục 6: mỗi migration có file down; app rollback bằng tag git; tài liệu plan cũ ở `archive/plan-v1.0/` và `archive/plan-v1.1/`. Không có dữ liệu lâu dài cần giữ.

## 9. Đề xuất cho constitution (Mon là Tech lead nên Mon sửa)

Constitution v0.1 còn trống mục 3 và 4. Đề xuất (ngoài phạm vi plan, chỉ ghi lại):
- Mục 1: Quy mô năm đầu = 1–2 người dùng thử; Đặc thù = realtime (chế độ online).
- Mục 3: Dart / Flutter stable (khoá bằng FVM); thư viện được phép = bảng mục 4 của plan.
- Mục 4: `dart format` + `flutter_lints`; `flutter analyze` và `flutter test` xanh trước khi push; tên file `snake_case.dart`, class `PascalCase`, hàm/biến `camelCase`; lỗi online đổi thành `AppError` có mã (`contracts/online-rpc.md`); log bằng `dart:developer`, không log anon key, chỉ log 6 ký tự đầu của user id.
- Mục 6: đường dẫn test là `test/` và `integration_test/` (ADR-0006).

## 10. Truy vết

| Yêu cầu | Phần thiết kế đáp ứng |
|---|---|
| FR-001 | 3.7 luồng màn hình; AC2: Vào phòng không chọn bàn, màn ván hiện `board_type`; AC3: `PopScope` + hộp xác nhận, online gọi `leave_room`; chủ phòng quay lại ở màn chờ cũng hỏi xác nhận, phòng bị xoá, không tính thắng thua (3.3a) |
| FR-002 | `game_core`; `contracts/game-core-api.md` (`GameState.play`, `MoveRejection`); không có API undo (AC6) |
| FR-003 | 3.4 bàn vô hạn; `game_core` k = 5, giới hạn ±10 000 tính cả biên (AC8), vùng cuộn 20 001 ô (AC8), nút "Về nước cuối" ẩn khi bàn trống (AC9); `data-model.md` §1 |
| FR-004 | `GameResult` + `winLine`; chữ kết quả theo chế độ (AC1, 3.7); "Ván mới" giữ cấu hình (AC2), xác nhận giữa chừng (AC3); không lưu lịch sử (AC4); `gameToken` huỷ nước máy (AC5); không lưu ván (AC6) |
| FR-005 | `LocalGameController` chế độ `localTwoPlayer`; không khởi tạo Supabase (3.8) |
| FR-006 | 3.5 AI 3×3; độ trễ 0,3–0,8 s và khoá bàn trong controller |
| FR-007 | 3.5 AI vô hạn: (0,0) khi bàn trống (AC8), Dễ 200 lần seed 35–65% (AC3), ba thoáng (AC4), độ sâu cố định cho tỉ lệ (AC5), Isolate + 1,0 s cho thời gian (AC6); `infinite_puzzles.json`, `ai_config.json` |
| FR-008 | `create_room`, `join_room` (`contracts/online-rpc.md`); auth ẩn danh; `validateDisplayName` theo grapheme (AC8), `normalizeRoomCode` bỏ dấu cách/`-` (AC6) ở client + server; chữ lỗi theo spec (AC3); `hasNetwork` (AC7); `ALREADY_IN_ROOM` + khoá chính `player_presence` (AC9); khoá dòng (AC10) |
| FR-009 | `make_move` khoá dòng + `expected_seq`; RLS chỉ đọc; realtime dòng `rooms`; lạc quan + gỡ quân khi lỗi, không tự gửi lại (AC5); nước tới server nhưng mất phản hồi: vẫn báo lỗi, bàn vẽ lại theo server qua realtime/heartbeat `move_count` (AC5, `contracts/realtime.md` §2); đo 20 lần (AC1) |
| FR-010 | 3.3a; heartbeat + `presence_state.opponent_online` ≤ 13 s, tự ẩn ở heartbeat kế tiếp khi đối thủ quay lại (≤ 15 s), vẫn đặt quân được khi đối thủ offline, vẫn hiện khi ván đã kết thúc (AC1); AC2 bỏ ở v1.1, `join_room` không có nhánh vào lại; `resign` (AC3); `leave_room` (AC4–5); `expire_stale_players` 64 s (< 60 s không bao giờ tính rời, > 64 s chắc chắn), áp dụng cả màn chờ và lúc nghe điện thoại, đối thủ thấy ≤ 68 s, cả 2 hết hạn thì xoá phòng (AC6); dừng heartbeat ở nền, resumed → tải lại (AC7); `leftByTimeout` (AC8); ADR-0007 |
| FR-011 | `request_rematch`: cờ 2 bên, quy tắc ai đi trước (`data-model.md` §2.5) (AC1–AC3); đối thủ rời → ẩn "Chơi lại", `OPPONENT_LEFT` (AC4) |
| FR-012 | 3.6 `SoundService`, `AudioPool`, `outcomeSound`, `playSequence` (AC9), WAV đo độ dài, hòa 0,8–1,2 s (AC3–AC5), âm khi đầu hàng/rời/bị tính rời do mất kết nối (AC3–AC4), audio context `ambient` (AC6), không rung (AC7), CREDITS.md (AC8); phần kiểm tra tay theo NFR-008 |
| FR-013 | `AppSettings.soundOn` + `shared_preferences`; service đọc công tắc mỗi lần phát |
| FR-014 | 3.7 `themeMode` + `ThemePreference`; kiểm tra tương phản |
| FR-015 | Màn Cài đặt 3 mục, mở bằng `push` từ màn chính và màn ván, không dừng heartbeat (AC2); tên chỉ gửi lúc tạo/vào phòng (AC3) |
| NFR-001 | Flutter iOS + Android; Android `minSdk` 26, iOS deployment target 15 (spec v1.3) |
| NFR-002 | Offline không phụ thuộc module `online`; Supabase khởi tạo lười |
| NFR-003 | Supabase Free (không thêm dịch vụ cho heartbeat), GitHub public + Actions free, âm thanh CC0, FVM |
| NFR-004 | `env.json` trong `.gitignore`, `--dart-define-from-file`; `service_role` chỉ của project test, chỉ trong `env.test.json` |
| NFR-005 | 3.4 vẽ vùng nhìn thấy; `integration_test` tag `perf` trên máy ảo chuẩn (Mac) |
| NFR-006 | `game_core`, `ai` là Dart thuần; unit test không cần chạy app |
| NFR-007 | Kiểm tra ở client (`validateDisplayName`, `normalizeRoomCode`, giới hạn toạ độ) và ở server (mọi RPC, `data-model.md` §2.4); `input_cases.json` giữ 2 bên khớp nhau |
| NFR-008 | 3.10 chiến lược test; tên `test_FR_xxx_ACy_...`; ngoại lệ kiểm tra tay chỉ ở FR-012 (3.6); khoá `test/` + `integration_test/` (ADR-0006) |
| NFR-009 | 3.7: `SystemChrome` + AndroidManifest + Info.plist chỉ màn dọc; tablet cùng bố cục; test ở 3.10 |

## 11. Lịch sử thay đổi

| Ngày | Phiên bản spec | Thay đổi | Duyệt |
|---|---|---|---|
| 2026-12-08 | v1.0 | Bản đầu bước 3: phương án A (Supabase + RPC Postgres), ADR-0001 → 0006 | Mon (Tech lead), approved. Lưu ở `archive/plan-v1.0/` |
| 2026-12-08 | v1.1 | Đồng bộ spec v1.1. **Online:** bỏ Realtime Presence và vào lại phòng; thêm heartbeat 4 s + bảng `player_presence`, server gỡ người im > 64 s trong mọi RPC + cron mỗi phút (mới §2.2, §3.3a, ADR-0007); `ALREADY_IN_ROOM` (FR-008 AC9); chuẩn hoá mã và đếm tên theo spec (FR-008 AC6, AC8); chữ lỗi theo spec; FR-011 AC4. **Offline/UI:** huỷ nước máy (FR-004 AC5), không lưu ván (AC6), chữ kết quả (AC1), Vào phòng không chọn bàn (FR-001 AC2), `PopScope` (AC3), biên cuộn + nút Về nước cuối (FR-003 AC8–AC9), AI vô hạn theo cách đo mới (FR-007 AC3–AC6, AC8), âm thanh nối tiếp + WAV (FR-012 AC9, AC3–AC5), tên không đổi trong phòng (FR-015 AC3), khoá màn dọc (NFR-009). Kiểm thử, rủi ro, migration, Phản biện, kịch bản, §9 (6 điểm mới), truy vết viết lại. ADR-0003, 0004 sửa nhẹ. Không thêm dependency | **Mon (Tech lead) approved 2026-12-08**; ADR-0007 accepted. 6 điểm §9 chuyển cho bước 4 |
| 2026-12-08 | v1.2 | Đồng bộ nhẹ spec v1.2, **không đổi thiết kế, không thêm dependency/ADR**. Bỏ mục 9 "Điểm spec chưa nói rõ" (6 điểm đã được spec v1.2 chốt đúng theo đề xuất: D1 → FR-008 AC9, D2 → FR-010 AC6–AC7, D3 → FR-008 AC8, D4 → FR-012 AC5, D5 → FR-010 AC6, D6 → mục 6); đánh số lại mục 10–12 thành 9–11. Sửa chỗ tham chiếu §9 trong 3.3a, Rủi ro, Phản biện 3 và 7. 3.6 ghi rõ âm thanh khi rời phòng (D8, E4: FR-012 AC3–AC4) và hòa 0,8–1,2 s. Truy vết bổ sung FR-001 AC3 (E1), FR-009 AC5 (E5), FR-010 AC1 (D7, E2, E3), AC6, FR-012. Bản v1.1 lưu ở `archive/plan-v1.1/` | **Mon (Tech lead) approved 2026-12-08** |
| 2026-12-09 | v1.2 | Sửa chữ, không đổi thiết kế: G1–G3 của checklist lần 3 (cây thư mục ADR-0001 … 0007, nhắc thêm `archive/plan-v1.1/`, ADR-0007 ghi spec v1.2) và repo GitHub đổi sang **public** (Mon chọn 2026-12-09, xem ADR-0005, tasks.md Đề xuất 1) | Mon (Tech lead) quyết định đổi public; sửa chữ đi cùng PR tạo repo |
| 2026-12-09 | v1.2 | §4 thêm `material_ui` (Flutter 3.50 deprecate `package:flutter/material.dart`) và ghi rõ không dùng `cupertino_icons`. Không đổi thiết kế. Các điểm plan khác do bước 6 phát hiện để ở `analysis.md`, chưa sửa | Mon (Tech lead) duyệt thêm package 2026-12-09 (tasks.md Đề xuất 2) |
| 2026-12-09 | v1.3 | §10 NFR-001: iOS deployment target 13 → 15 theo spec v1.3 (Q1 của `analysis.md`). Không đổi thiết kế | Mon (PO, Tech lead) chọn 2026-12-09 |
| 2026-12-10 | v1.5 | Đồng bộ sau Converge phase 4: sơ đồ §3 và §3.5 gọi AI ngay khi tới lượt máy, song song với độ trễ, máy chờ khi hộp xác nhận mở; §8.2 dự phòng 3×3 dùng đúng mức đã chọn, mốc 1,5 s tính từ lúc tới lượt máy. Khớp quyết định của Mon ở `P4-B7` (contracts §3), không đổi thiết kế khác | Mon (PO, Tech lead) chốt 2026-12-10 |
