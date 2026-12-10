---
feature: 001-tic-tac-toe
plan_version: plan.md approved bởi Mon (Tech lead) 2026-12-08 (đồng bộ spec v1.2), kèm data-model.md, contracts/ cùng ngày
spec_version: spec.md v1.3 (approved 2026-12-09; chỉ đổi NFR-001 iOS → 15)
status: đã rà ở bước 6 Analyze (xem analysis.md), chờ Mon xem
updated: 2026-12-10
previous: archive/tasks-draft-v0.4.md (bản nháp sớm, không còn hiệu lực)
---

# Tasks: App Tic-tac-toe (iOS + Android)

> Mỗi task nhỏ đủ để làm xong trong một phiên AI (< 1 giờ làm việc của người).
> Bước 8 tick `[x]` khi task xong và test liên quan xanh.
> Trong repo, file này nằm ở `specs/001-tic-tac-toe/tasks.md`.

## Cách đọc

**Cột Máy:** 🪟 = máy Windows ở công ty (ban ngày, Android Emulator) · 🍎 = MacBook ở nhà (buổi tối, iOS Simulator, máy ảo chuẩn) · 🪟🍎 = máy nào cũng được. Phần lớn code Dart thuần làm trên 🪟; việc chỉ làm được trên Mac (iOS, đo hiệu năng trên máy ảo chuẩn) dồn vào buổi tối. Cuối mỗi buổi push lên GitHub (ADR-0005).

**Vòng lặp mỗi phase (Mon chọn 2026-12-08):** bước 1–6 làm 1 lần cho cả app; bước 7–9 lặp theo phase 1–5:

1. `Pn-B7` **Test:** thread mới viết test cho đúng các AC của phase (bảng "AC theo phase" bên dưới), test phải **fail**; Mon (QA) duyệt, merge nhánh `test/001-tic-tac-toe-pN` → test **khoá**.
2. Các task `T-n..` của phase: **bước 8 Implement** trên nhánh `impl/001-tic-tac-toe-pN`, không sửa `test/`, `integration_test/`.
3. `Pn-B9` **Converge:** đối chiếu các FR của phase; thiếu thì quay lại bước 8 với `converge-report.md`.

Phase 0 không có FR nên không có bước 7–9; test cho phần của phase 0 (NFR-009, NFR-001) viết ở `P1-B7`.

**Hàng `Pn-B7` / `Pn-B9`** là mốc quy trình, không phải việc của bước 8; để trong bảng để thấy rõ phụ thuộc.

**Song song:** task ghi `∥` có thể làm cùng lúc với task được nêu (không phụ thuộc nhau). Với 1 người, "song song" nghĩa là làm theo thứ tự nào cũng được, hoặc giao cho 2 phiên AI khác nhau.

## Lịch 7 ngày

| Ngày | Ban ngày 🪟 | Buổi tối 🍎 | Mốc |
|---|---|---|---|
| 1 | Phase 0: môi trường Windows, repo, CI, khung module; bước 6 Analyze; `P1-B7` | Phase 0: môi trường Mac, iOS, máy ảo chuẩn | Repo + test phase 1 đã khoá |
| 2 | Phase 1: `game_core` 3×3, màn chính, 2 người cùng máy | Kiểm tra iOS phase 1; `P2-B7` | |
| 3 | Phase 2 (cài đặt, theme, âm thanh) sáng; `P3-B7` + phase 3 (AI 3×3) chiều | Kiểm tra iOS, âm thanh; `P2-B9`, `P3-B9`; tag | **v0.1 offline 3×3** |
| 4 | `P4-B7`; luật + bàn vô hạn | Kiểm tra cử chỉ iOS | |
| 5 | AI vô hạn | Đo hiệu năng trên máy ảo chuẩn; `P4-B9`; tag | v0.2 |
| 6 | `P5-B7` (tạo project Supabase trước); SQL + RPC; test server | Repository + controller online | |
| 7 | Màn online, âm thanh online | Thử 2 máy iOS ↔ Android; `P5-B9`; Converge toàn app; tag | **Đủ phạm vi** |

Nếu trễ: theo plan §5, cắt trước tiên phần tinh chỉnh AI vô hạn Khó (T-413) và tối ưu hiệu năng (T-415); không cắt test.

## AC theo phase (đầu vào cho từng lần `Pn-B7`)

Bước 7 không đọc file này, nên khi mở thread bước 7 của phase N, prompt sẽ chép đúng dòng tương ứng dưới đây.

| Phase | Viết test cho | Fixtures |
|---|---|---|
| 1 | FR-001 AC1, AC2 (phần đấu máy và 2 người: có đủ 2 lựa chọn 3×3 / Vô hạn và vào được ván **3×3**; vào ván Vô hạn test ở phase 4), AC3 (phần offline); FR-002 AC1–AC6; FR-004 AC1 (2 người cùng máy), AC2–AC4, AC6; FR-005 AC1–AC2; NFR-006; NFR-009; NFR-001 (minSdk 26, iOS 15) | `win_cases.json` phần 3×3 |
| 2 | FR-012 AC1–AC9 (phần chung và 2 người cùng máy; `outcomeSound` thuần cho mọi chế độ); FR-013 AC1–AC3; FR-014 AC1–AC4; FR-015 AC1, AC2 (từ màn chính và ván offline); phần mới của spec v1.4: FR-001 AC3 (quay lại khi bàn trống hoặc ván đã kết thúc → về màn chính, không hỏi), FR-004 AC3 (Ván mới khi bàn trống → không hỏi) | — |
| 3 | FR-006 AC1–AC6; FR-004 AC1 (đấu máy), AC2 (giữ mức và bên đi trước), AC5; FR-012 AC1 (quân của máy), AC3–AC5 (đấu máy), AC9 (nước cuối của máy); NFR-002 | — |
| 4 | FR-003 AC1–AC9; FR-007 AC1–AC8; NFR-005; FR-001 AC2 (chọn Vô hạn → vào ván vô hạn); FR-004 AC1 (tô đường thắng trên bàn vô hạn), AC2 trên bàn vô hạn; FR-005 AC1 trên bàn vô hạn | `win_cases.json` phần vô hạn, `infinite_puzzles.json`, `ai_config.json` |
| 5 | FR-008 AC1–AC10; FR-009 AC1–AC5; FR-010 AC1, AC3–AC8; FR-011 AC1–AC4; FR-001 AC2–AC3 (phần online); FR-004 AC1 (online); FR-012 AC1–AC5, AC9 (online). Cách hiểu đã chốt ở checklist, chép vào prompt bước 7: **F1** rời bằng nút khi đang chơi thì bắt đầu phát `lose` rồi chuyển màn ngay, test chỉ kiểm tra `lose` được gọi trước khi điều hướng; **F2** đang mở Cài đặt từ ván online vẫn phát âm như ở màn ván; **F3** bị tính rời do mất kết nối khi ván đã kết thúc vẫn hiện "Bạn đã rời phòng do mất kết nối quá 60 giây" rồi về màn chính; FR-015 AC2 (online), AC3; NFR-004; NFR-007 | `input_cases.json`; chạy lại `win_cases.json` qua `make_move` |

## Phase 0 — Môi trường, repo, khung (ngày 1)

| ID | Mô tả | Yêu cầu | Phụ thuộc | Máy | Trạng thái |
|---|---|---|---|---|---|
| T-001 | Cài FVM, Flutter stable qua FVM, Android Studio; tạo Android Emulator API 34; `flutter doctor` phần Android xanh | NFR-001, NFR-003 | — | 🪟 | [x] |
| T-002 | Tạo repo GitHub **public** (Mon chọn 2026-12-09, Đề xuất 1); `flutter create` (chỉ iOS, Android); `.fvmrc`, `.gitattributes` ép LF, `.gitignore` có `env*.json` (trừ `env.example.json`); commit `pubspec.lock` | NFR-004, ADR-0005 | T-001 | 🪟 | [x] |
| T-003 | Thêm đúng các package ở plan §4 (`flutter_riverpod`, `shared_preferences`, `audioplayers`, `supabase_flutter` 2.x, `mocktail` dev); `analysis_options.yaml` dùng `flutter_lints`; `dart_test.yaml` khai báo tag `server`, `perf` | NFR-008 | T-002 | 🪟 | [x] |
| T-004 | Đưa tài liệu đã duyệt vào repo: `.specify/` (constitution, templates, prompts), `specs/001-tic-tac-toe/` (spec, plan, data-model, contracts, checklist, tasks), `docs/adr/` ADR-0001 → 0007; sửa 3 chỗ chữ cũ G1–G3 của checklist và chữ "private" ở plan §3.11, ADR-0005 (Đề xuất 1); bỏ thư mục mẫu `specs/001-dang-ky-tai-khoan`, `src/`, `tests/` của workspace; commit làm mốc đầu tiên | NFR-008 (truy vết) | T-002 | 🪟 | [x] |
| T-005 | CI: sửa `lock-tests.yml` chặn nhánh `impl/*` sửa `test/` và `integration_test/`; CODEOWNERS đúng đường dẫn thật và tài khoản GitHub của Mon; thêm `ci.yml` chạy `flutter analyze` + `flutter test --exclude-tags server,perf`; bật branch protection cho `main`: bắt buộc PR, bắt buộc check `check-locked-tests` (workflow `lock-tests`) và `analyze-and-test` (workflow `ci`) xanh (Đề xuất 1) | NFR-008, ADR-0006 | T-003, T-004 | 🪟 | [x] |
| T-006 | Khung thư mục: `lib/app/`, `lib/modules/{game_core,ai,settings,sound,board_ui,local_play,online}/` mỗi module 1 file export; `main.dart` có `ProviderScope`; `test/fixtures/`, `test/server/`, `integration_test/`, `assets/sounds/`, `supabase/migrations/`, `supabase/rollback/`, `env.example.json` giá trị giả | NFR-006, NFR-004 | T-003 | 🪟 | [x] |
| T-007 | Khoá màn dọc phía Android: `SystemChrome.setPreferredOrientations([portraitUp])` trong `main()`, `android:screenOrientation="portrait"`; `minSdk` 26 | NFR-009, NFR-001 | T-006 | 🪟 | [x] |
| T-008 | Mac: cài FVM + cùng phiên bản Flutter, Xcode, CocoaPods, iOS Simulator; tạo **máy ảo chuẩn** Pixel 6, API 34, 4 GB RAM, tăng tốc phần cứng | NFR-001, NFR-005 | — (∥ T-001…T-007) | 🍎 | [ ] |
| T-009 | Clone repo trên Mac; `Info.plist` chỉ portrait (iPhone + iPad) + `UIRequiresFullScreen`; iOS deployment target **15.0** (spec v1.3 NFR-001; `flutter create` đã đặt sẵn, chỉ cần kiểm tra lại); chạy app trống trên iOS Simulator và máy ảo chuẩn; commit `ios/Podfile.lock` | NFR-009, NFR-001 | T-007, T-008 | 🍎 | [ ] |
| T-010 | Chuyển sang `material_ui` (Đề xuất 2): `import 'package:material_ui/material_ui.dart'` thay `package:flutter/material.dart` (hoặc chạy `dart fix --apply --code=migrate_design_widgets`), bỏ dòng `ignore_for_file: deprecated_member_use`; bỏ `cupertino_icons` mà `flutter create` tự thêm nhưng chưa được duyệt ở plan §4 và chưa dùng | NFR-008 (constitution §3) | T-006 | 🪟🍎 | [x] |

## Phase 1 — Luật 3×3, màn chính, 2 người cùng máy (ngày 2)

| ID | Mô tả | Yêu cầu | Phụ thuộc | Máy | Trạng thái |
|---|---|---|---|---|---|
| P1-B7 | Bước 7 phase 1: test theo bảng "AC theo phase", Mon duyệt → khoá | (bảng trên) | T-005, T-006, T-010 | 🪟 | [x] |
| T-101 | `game_core` kiểu cơ bản: `Mark`, `Cell`, `BoardType` (`winLength`), `Move`, `GameResult` (sealed), `EndReason`, `MoveRejection` (data-model §1.1) | FR-002, NFR-006 | P1-B7 | 🪟 | [x] |
| T-102 | `GameState` bất biến + `play()` trả `MoveOutcome`; thứ tự kiểm tra `gameOver` → `outOfBounds` → `occupied`; `isInBounds` cho 3×3; không có API đi lại | FR-002 AC1, AC2, AC5, AC6 | T-101 | 🪟 | [x] |
| T-103 | `findWinLine` 4 hướng, hòa 3×3, `replay()`; chạy `win_cases.json` phần 3×3 | FR-002 AC3, AC4, FR-004 AC1 | T-102 | 🪟 | [x] |
| T-104 | `local_play`: `GameMode`, `Difficulty`, `LocalGameConfig`, `LocalGameView`; `LocalGameController` (Riverpod Notifier) cho `localTwoPlayer`: `tapCell`, `newGame` | FR-005, FR-004 AC2 | T-103 | 🪟 | [x] |
| T-105 | `board_ui`: widget bàn 3×3 (chạm → callback), tô nổi bật đường thắng | FR-002, FR-004 AC1 | T-103 (∥ T-104) | 🪟 | [x] |
| T-106 | Màn hình chính: Đấu với máy, 2 người cùng máy, Chơi online, nút Cài đặt (trỏ tới màn Cài đặt tạm, làm thật ở T-203); điều hướng bằng Navigator | FR-001 AC1 | P1-B7 (∥ T-101…T-105) | 🪟 | [x] |
| T-107 | Màn chọn loại bàn 3×3 / Vô hạn, dùng lại cho đấu máy, 2 người và Tạo phòng (Vô hạn nối vào màn ván ở T-406) | FR-001 AC2 | T-106 | 🪟 | [x] |
| T-108 | Màn ván 2 người cùng máy: luôn hiện lượt X/O; "X thắng" / "O thắng" / "Hòa"; nút Ván mới, hỏi xác nhận khi ván dở, huỷ thì giữ nguyên bàn | FR-005 AC1, FR-004 AC1–AC3 | T-104, T-105, T-107 | 🪟 | [x] |
| T-109 | Quay lại khi đang trong ván: `PopScope` + hộp xác nhận; đồng ý → màn chính, huỷ → không đổi gì | FR-001 AC3 | T-108 | 🪟 | [x] |
| T-110 | Không lưu ván và không đụng mạng ở offline: state ván chỉ trong bộ nhớ, mở lại app vào màn chính; không import/khởi tạo Supabase ngoài module `online` | FR-004 AC4, AC6, FR-005 AC2, NFR-002 | T-108 | 🪟 | [x] |
| T-111 | Chạy toàn bộ test + app trên iOS Simulator; sửa lỗi riêng iOS (safe area, vuốt quay lại với `PopScope`) | FR-001 AC3, NFR-001 | T-109, T-110, T-009 | 🍎 | [ ] |
| P1-B9 | Converge phase 1 (`archive/converge-report-phase1.md` lần 1: converged, 2026-12-10; T-111 chờ Mac, đối chiếu lại sau) | FR-001, 002, 004, 005 | T-111 | 🍎 | [x] |

## Phase 2 — Cài đặt, giao diện sáng/tối, âm thanh (ngày 3, sáng)

| ID | Mô tả | Yêu cầu | Phụ thuộc | Máy | Trạng thái |
|---|---|---|---|---|---|
| P2-B7 | Bước 7 phase 2: test theo bảng "AC theo phase" (gồm G1, G2 của spec v1.4), điểm bám mới ở `test/helpers/ui_hooks_p2.dart`; Mon duyệt → khoá | (bảng trên) | P1-B9 | 🍎 | [x] |
| T-201 | `settings`: `AppSettings`, `ThemePreference`, `SettingsRepository` dùng `shared_preferences` với khoá `settings.sound_on`, `settings.theme`, `settings.display_name`; đọc lỗi/sai kiểu → mặc định | FR-013 AC1, AC3, FR-014 AC1, AC3 | P2-B7 | 🪟 || [x] |
| T-202 | Provider cài đặt; `MaterialApp.themeMode` theo `themePreference`; `ColorScheme.fromSeed` sáng/tối; màu chữ và quân X/O tương phản ≥ 4.5:1 | FR-014 AC1–AC4 | T-201 | 🪟 || [x] |
| T-203 | Màn Cài đặt: công tắc Âm thanh, chọn Giao diện (3 lựa chọn), ô Tên hiển thị (lưu); mở bằng `Navigator.push` từ màn chính và màn ván, không mất ván | FR-015 AC1, AC2, FR-013 AC2 | T-202, T-108 | 🪟 || [x] |
| T-204 | Chọn 4 file WAV CC0 (Kenney.nl hoặc Freesound lọc CC0): `place` ngắn (tiếng quân gỗ gõ bàn), `win`, `lose` dài 1–2 s, `draw` dài 0,8–1,2 s; cắt bằng công cụ miễn phí nếu cần; ghi nguồn + giấy phép vào `assets/sounds/CREDITS.md`; khai báo assets | FR-012 AC3–AC5, AC8 | P2-B7 (∥ T-201…T-203) | 🪟 || [x] |
| T-205 | `sound`: `SoundEffect`, `SoundPlayer`, `SoundService` bọc `audioplayers` (`AudioPool` cho `place`, nạp sẵn khi mở app); đọc công tắc mỗi lần phát; bắt lỗi không làm app hỏng; audio context iOS `ambient`; `playSequence` phát nối tiếp; không rung | FR-012 AC1, AC6, AC7, AC9, FR-013 AC1–AC2 | T-201, T-204 | 🪟 || [x] |
| T-206 | Hàm thuần `outcomeSound(...)` cho mọi chế độ (2 người: ai thắng cũng `win`; đấu máy/online: thắng `win`, thua `lose`; hòa `draw`) | FR-012 AC3–AC5 | P2-B7 (∥ T-205) | 🪟 || [x] |
| T-207 | Nối âm thanh vào `LocalGameController`: quân được chấp nhận → `place`; bị từ chối → không âm; nước kết thúc ván → `playSequence([place, outcome])` | FR-012 AC1, AC2, AC9 | T-205, T-206, T-104 | 🪟 || [x] |
| T-208 | iOS: kiểm tra âm thanh phát được, theme đổi theo hệ thống khi app đang mở; nghe thử 4 file và ghi nhận xét (dùng cho kiểm tra tay ở T-523) | FR-012 AC6, FR-014 AC2, NFR-008 | T-203, T-207 | 🍎 | [ ] |
| P2-B9 | Converge phase 2 (`converge-report.md` lần 1: converged, 174/174 xanh, 2026-12-10; T-208 chờ Mac; Mon nghe và chấp nhận 4 âm; báo cáo phase 1 chuyển sang `archive/converge-report-phase1.md`) | FR-012 – FR-015 (phần phase 2) | T-208 | 🍎 | [x] |

## Phase 3 — Đấu với máy 3×3 → v0.1 (ngày 3, chiều + tối)

| ID | Mô tả | Yêu cầu | Phụ thuộc | Máy | Trạng thái |
|---|---|---|---|---|---|
| P3-B7 | Bước 7 phase 3 (viết được trong lúc implement phase 2 vì không chạm cùng file), điểm bám mới ở `test/helpers/ui_hooks_p3.dart`; Mon duyệt → khoá | (bảng trên) | P1-B9 | 🪟 | [x] |
| T-301 | `ai`: `AiPlayer`, `createAi`, `AiLimits`, nhận `Random` tiêm vào; 3×3 mức Dễ (ngẫu nhiên ô trống) | FR-006 AC2 | P3-B7 | 🪟 | [x] |
| T-302 | 3×3 mức Trung bình: thắng ngay → chặn → ngẫu nhiên | FR-006 AC3 | T-301 | 🪟 | [x] |
| T-303 | 3×3 mức Khó: minimax đầy đủ có ghi nhớ | FR-006 AC4 | T-301 (∥ T-302) | 🪟 | [x] |
| T-304 | `LocalGameController` chế độ `vsAi`: `humanMark`, khoá bàn khi máy nghĩ, trễ 0,3–0,8 s lấy từ `Random`, gọi AI qua Isolate; `gameToken` huỷ nước máy khi Ván mới hoặc rời ván (không đặt quân, không âm) | FR-006 AC5, FR-004 AC5 | T-302, T-303, T-207 | 🪟 | [x] |
| T-305 | Màn thiết lập đấu máy: loại bàn (T-107), mức (mặc định Trung bình), đi trước/sau (mặc định đi trước); Ván mới giữ mức và bên đi trước | FR-006 AC1, FR-004 AC2 | T-304 | 🪟 | [x] |
| T-306 | Màn ván đấu máy: "Bạn thắng" / "Máy thắng" / "Hòa"; âm `win`/`lose`/`draw` theo bên của người chơi; quân của máy cũng phát `place`, nước cuối của máy phát `place` rồi âm kết quả | FR-004 AC1, FR-012 AC1, AC3–AC5, AC9 | T-305 | 🪟 | [x] |
| T-307 | iOS + Android ở chế độ máy bay: chơi đủ đấu máy và 2 người cùng máy trên 3×3, có âm thanh, sáng/tối | FR-006 AC6, NFR-002, NFR-001 | T-306, P2-B9 | 🍎 | [ ] |
| P3-B9 | Converge phase 3 (gồm đối chiếu lại phase 1–3) (`converge-report.md` lần 1: converged, 263/263 xanh, 2026-12-10; T-307 chờ Mac; đo tương phản màn đấu máy chuyển sang `P4-B7`; báo cáo phase 2 chuyển sang `archive/converge-report-phase2.md`) | FR-001, 002, 004, 005, 006, 012 – 015 | T-307 | 🍎 | [x] |
| T-308 | Merge `main`, tag **`v0.1`** (offline 3×3 có âm thanh và sáng/tối) (tag trên commit `189a930`, 2026-12-10; T-111, T-208, T-307 chờ Mac, ghi trong release notes) | mốc spec §1 | P3-B9 | 🍎 | [x] |

## Phase 4 — Bàn vô hạn + AI vô hạn (ngày 4–5)

| ID | Mô tả | Yêu cầu | Phụ thuộc | Máy | Trạng thái |
|---|---|---|---|---|---|
| P4-B7 | Bước 7 phase 4, điểm bám mới ở `test/helpers/ui_hooks_p4.dart` (gồm cách tính thời gian máy đi Mon chốt 2026-12-10: gọi AI ngay khi tới lượt máy, đặt quân lúc max(trễ, tính xong), quá 1,5 s từ lúc tới lượt thì dùng nước dự phòng; 3×3 dự phòng bằng đúng mức đã chọn; hộp xác nhận đang mở thì máy chờ) và đo tương phản màn đấu máy chuyển từ `P3-B9`; Mon duyệt → khoá | (bảng trên) | P3-B9 | 🪟 | [x] |
| T-401 | `game_core` bàn vô hạn: `winLength` 5, 6+ quân vẫn thắng, không hòa; `isInBounds` −10 000…10 000 tính cả biên; chạy `win_cases.json` phần vô hạn | FR-003 AC2–AC4, AC8 | P4-B7 | 🪟 || [x] |
| T-402 | `board_ui` bàn vô hạn: `InteractiveViewer.builder` + `CustomPainter` chỉ vẽ ô nhìn thấy; ô gốc 40 px, scale 0,5–2,0; mở ván căn giữa (0,0) | FR-003 AC1, AC5, NFR-005 | T-401 | 🪟 || [x] |
| T-403 | Đặt quân bằng `onTapUp`, đổi toạ độ màn hình → ô bằng ma trận nghịch đảo; vuốt không đặt quân | FR-003 AC6 | T-402 | 🪟 || [x] |
| T-404 | Giới hạn vùng cuộn: nội dung 20 001 × 20 001 ô, `boundaryMargin` 0 | FR-003 AC8 | T-402 (∥ T-403) | 🪟 || [x] |
| T-405 | Nút "Về nước cuối": cuộn tới `lastMove`; ẩn/mờ và không tác dụng khi bàn trống | FR-003 AC7, AC9 | T-403 | 🪟 || [x] |
| T-406 | Nối bàn vô hạn vào 2 người cùng máy (lựa chọn Vô hạn ở T-107); tô đường thắng; Ván mới giữ loại bàn | FR-003, FR-005, FR-004 AC1–AC2 | T-405, T-404, T-108 | 🪟 || [x] |
| T-407 | AI vô hạn nền: ứng viên = ô trống cách quân ≤ 2 ô; bàn trống → (0,0); có nước thắng ngay thì luôn đi | FR-007 AC2, AC8 | T-401, T-301 (∥ T-402…T-406) | 🪟 || [x] |
| T-408 | Hàm đánh giá: chấm mẫu trên đoạn 5 ô qua ứng viên (năm > bốn mở > bốn bị chặn ≈ ba thoáng > …), cộng tấn công + phòng thủ; nhận biết "ba thoáng" (không tính ba gãy) | FR-007 AC4 | T-407 | 🪟 || [x] |
| T-409 | Mức Dễ: ngẫu nhiên ô trống cách quân gần nhất ≤ 1 ô; khi người chơi có 4 quân liền, chặn nếu `random.nextBool()` | FR-007 AC3 | T-407 (∥ T-408) | 🪟 || [x] |
| T-410 | Mức Trung bình: luôn chặn 4 liền hoặc ba thoáng; còn lại nước điểm cao nhất (nhìn 1 nước) | FR-007 AC4 | T-408 | 🪟 || [x] |
| T-411 | Mức Khó, phần tìm kiếm: alpha-beta giữ 10 ứng viên tốt nhất mỗi tầng, chạy với `AiLimits.depth(n)` | FR-007 AC5 | T-410 | 🪟 || [x] |
| T-412 | Mức Khó, phần thời gian: iterative deepening với `AiLimits.time(1,0 s)`; quá 1,5 s **tính từ lúc tới lượt máy** thì controller dùng nước của mức Trung bình (plan §8.2; 3×3 dùng lại đúng mức đã chọn) | FR-007 AC6 | T-411 | 🪟 || [x] |
| T-413 | Tinh chỉnh hàm đánh giá tới khi đạt ≥ 90% `infinite_puzzles.json` và thắng Trung bình ≥ 80% trong 50 ván (độ sâu từ `ai_config.json`). Mỗi lượt tinh chỉnh tối đa 1 giờ; sau 2 lượt chưa đạt thì dừng, ghi "Đề xuất" | FR-007 AC5 | T-411 | 🪟 || [x] |
| T-414 | Nối AI vô hạn vào đấu máy: Isolate, độ trễ, `gameToken` (dùng lại T-304); gọi AI ngay khi tới lượt máy, đặt quân lúc max(trễ 0,3–0,8 s, tính xong), áp dụng cho cả 3×3 (`ui_hooks_p4.dart`); bàn vẫn cuộn/chạm được khi máy nghĩ | FR-007 AC1, AC6, AC7 | T-412, T-406, T-304 | 🪟 || [x] |
| T-415 | Chạy `integration_test` tag `perf` trên **máy ảo chuẩn**: cuộn/phóng bàn 300 quân ≥ 50 fps, AI Khó ≤ 1,5 s; tối ưu vẽ nếu chưa đạt | NFR-005, FR-007 AC6 | T-414 | 🍎 | [ ] |
| T-416 | iOS Simulator: kiểm tra vuốt, chụm 2 ngón, chạm không nhầm vuốt, nút "Về nước cuối" | FR-003 AC5–AC7, NFR-001 | T-406 | 🍎 | [ ] |
| P4-B9 | Converge phase 4 (`converge-report.md` lần 1: converged, 465/465 xanh, 2026-12-10; T-415, T-416 chờ Mac; spec lên v1.5 (mốc thời gian máy đi, máy chờ khi hộp xác nhận mở); plan §3, §8.2 đồng bộ; báo cáo phase 3 chuyển sang `archive/converge-report-phase3.md`) | FR-003, FR-007, NFR-005 | T-413, T-415, T-416 | 🍎 | [x] |
| T-417 | Merge `main`, tag `v0.2` (tag annotated trên commit `0300963`, 2026-12-10; T-415, T-416 chờ Mac) | — | P4-B9 | 🍎 | [x] |

## Phase 5 — Online (ngày 6–7)

| ID | Mô tả | Yêu cầu | Phụ thuộc | Máy | Trạng thái |
|---|---|---|---|---|---|
| T-501 | Tạo 2 project Supabase Free `ttt-dev`, `ttt-test`; bật Anonymous sign-ins; tạo tay `env.json`, `env.test.json` (có `service_role` của **riêng** `ttt-test`) trên cả 2 máy, không commit. Làm trước `P5-B7` vì test server cần project để chạy | NFR-003, NFR-004 | T-006 (∥ bất kỳ lúc nào trước P5-B7) | 🪟🍎 | [ ] |
| P5-B7 | Bước 7 phase 5 (gồm `test/server/` gọi `ttt-test`), điểm bám mới ở `test/helpers/ui_hooks_p5.dart`; test app chạy được không cần Supabase; test server (tag `server`) cần `env.test.json` của `ttt-test` (T-501), chạy lần đầu ở bước 8 sau T-511; Mon duyệt → khoá | (bảng trên) | P4-B9, T-501 | 🪟 | [x] |
| T-502 | `0001_init.sql` phần bảng: `rooms`, `moves`, `player_presence`, ràng buộc, index, RLS chỉ `select`, thêm `rooms` vào publication realtime; `0001_init_down.sql` | FR-008, FR-009 AC2, NFR-007 | P5-B7 | 🪟 | [x] |
| T-503 | Hàm SQL nội bộ: `normalize_room_code`, `display_name_length`, hằng số T_off 9 s / T_leave 64 s, `remove_player`, `expire_stale_players` | FR-008 AC6, AC8, FR-010 AC4–AC6 | T-502 | 🪟 | [x] |
| T-504 | RPC `create_room` (sinh mã không trùng, `INVALID_*`, `ALREADY_IN_ROOM`) và `join_room` (khoá dòng, `ROOM_NOT_FOUND` / `ROOM_FULL` / `ROOM_FINISHED`, 2 người vào cùng lúc thì đúng 1) | FR-008 AC1–AC4, AC6, AC8–AC10 | T-503 | 🪟 | [x] |
| T-505 | RPC `make_move` phần kiểm tra và ghi: khoá dòng, `expected_seq`, lượt, ô, biên, ván đã kết thúc; cập nhật `last_move`, `move_count`, `next_turn` | FR-009 AC2, AC3 | T-504 | 🪟 | [x] |
| T-506 | Luật thắng/hòa trong PL/pgSQL (3 và 5 quân, ghi `result`, `win_line`, `end_reason`); chạy `win_cases.json` qua `make_move` | FR-009 AC4, FR-003 | T-505 | 🪟 | [x] |
| T-507 | RPC `resign` và `leave_room` (= `remove_player` cho người gọi; phòng trống xoá ngay) | FR-010 AC3–AC5 | T-503 (∥ T-505, T-506) | 🪟 | [x] |
| T-508 | RPC `request_rematch`: cờ 2 bên, ai cầm X (người thua; hòa thì người đi sau), xoá nước ván cũ, `OPPONENT_LEFT` | FR-011 AC1–AC4 | T-507 | 🪟 | [x] |
| T-509 | RPC `heartbeat` trả `presence_state`; mọi RPC cập nhật `last_seen_at`; `revoke`/`grant execute` đúng data-model §2.6 | FR-010 AC1, AC6–AC7 | T-507 | 🪟 | [x] |
| T-510 | `0002_cron.sql`: `pg_cron`, `cleanup_stale_rooms()`, job mỗi phút, job dọn `cron.job_run_details` mỗi ngày; `0002_cron_down.sql` | FR-010 AC5–AC6 | T-509 | 🪟 | [x] |
| T-511 | Áp dụng migration lên `ttt-test`, chạy `flutter test --tags server` tới khi xanh; rồi áp dụng lên `ttt-dev` | FR-008 – FR-011 | T-506, T-508, T-510, T-501 | 🪟🍎 | [x] |
| T-512 | Kiểu online phía app: `RoomRole`, `RoomStatus`, `RoomSnapshot`, `PresenceState`, `OnlineGameView`, `AppError` (mã lỗi → chữ tiếng Việt theo contracts §3); dựng từ JSON `room_state` | FR-008 AC3, AC9 | P5-B7 (∥ T-502…T-511) | 🪟 | [x] |
| T-513 | `normalizeRoomCode`, `isValidRoomCode`, `validateDisplayName`, `displayNameLength` (grapheme qua `String.characters`); chạy `input_cases.json` | FR-008 AC6, AC8, NFR-007 | P5-B7 (∥ T-512) | 🪟 | [x] |
| T-514 | `OnlineRepository` + `SupabaseOnlineRepository`: khởi tạo Supabase lười, `ensureSignedIn` ẩn danh, gọi 7 RPC, `fetchRoom`/`fetchMoves`, `watchRoom` (UPDATE dòng `rooms`), `closeRoomChannel`, `hasNetwork` (gọi thử có timeout). Chỉ module này import `supabase_flutter` | FR-008 AC5, AC7, NFR-002, NFR-004 | T-512, T-509 | 🪟 | [x] |
| T-515 | `OnlineGameController` phần ván: đặt quân lạc quan + `expected_seq`; lỗi → gỡ quân, "Gửi thất bại, thử lại", không tự gửi lại; nhận realtime, `move_count` nhảy > 1 → tải lại `moves` | FR-009 AC1, AC5 | T-514 | 🍎 | [x] |
| T-516 | Heartbeat 4 s (timeout 3 s, không gọi chồng), `opponentOnline`; vòng đời app: `hidden`/`paused` dừng heartbeat + đóng kênh, `resumed` heartbeat ngay → tải lại → mở kênh; `NOT_A_PLAYER`/`ROOM_NOT_FOUND` khi chưa tự rời → `exitedByTimeout` | FR-010 AC1, AC6–AC8 | T-515 | 🍎 | [x] |
| T-517 | Controller: `resign`, `leave`, `requestRematch`; `opponentInRoom = false` → ẩn Chơi lại, hiện "Đối thủ đã rời phòng" (cả khi đang chờ đối thủ đồng ý) | FR-010 AC3–AC5, FR-011 AC1–AC4 | T-515 (∥ T-516) | 🍎 | [x] |
| T-518 | Màn Chơi online: Tạo phòng (chọn bàn, T-107) / Vào phòng (nhập mã, không chọn bàn); kiểm tra tên (lỗi tại ô nhập) và mã ở client; "Không có kết nối mạng", "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút."; màn chờ: mã, nút sao chép, "Đang chờ đối thủ", quay lại có xác nhận → rời, phòng xoá | FR-001 AC2–AC3, FR-008 AC1, AC3, AC6–AC9 | T-513, T-516, T-517 | 🪟 | [x] |
| T-519 | Màn ván online (cả 2 loại bàn): ghi loại bàn, lượt, "Đối thủ đang offline"; Đầu hàng và Rời phòng có xác nhận; `PopScope` báo rời là thua; "Bạn thắng" / "Bạn thua" / "Hòa"; Chơi lại / "Đang chờ đối thủ đồng ý" / "Đối thủ đã rời phòng"; thông báo "Bạn đã rời phòng do mất kết nối quá 60 giây" rồi về màn chính (cả khi ván đã kết thúc, F3) | FR-001 AC3, FR-004 AC1, FR-010 AC1, AC3–AC4, AC8, FR-011 AC2, AC4 | T-518 | 🪟 | [x] |
| T-520 | Âm thanh online: `place` cho quân mình và đối thủ; nước bị server từ chối hoặc gửi thất bại → không âm; âm kết quả theo bên mình; thắng do đối thủ đầu hàng/rời → `win`; tự đầu hàng → `lose`; tự rời khi đang chơi → bắt đầu `lose` rồi chuyển màn ngay (F1); `exitedByTimeout` → không âm; vẫn phát khi đang mở Cài đặt (F2) | FR-012 AC1–AC5, AC9 | T-519 | 🪟 | [x] |
| T-521 | Cài đặt mở từ màn ván online: `push`, heartbeat vẫn chạy, không tính rời; đổi tên chỉ áp dụng cho phòng sau | FR-015 AC2, AC3 | T-519 (∥ T-520) | 🪟 | [x] |
| T-522 | README repo: cách chạy (`--dart-define-from-file`), tạo `env*.json`, cách Restore project Supabase bị tạm dừng, cách áp dụng/rollback migration, chạy test `server`/`perf` | NFR-004 (plan §5, §6) | T-511 | 🪟🍎 | [x] |
| T-523 | Thử thật 2 máy iOS Simulator ↔ Android Emulator: tạo/vào phòng, 2 loại bàn, nền < 60 s và > 64 s, đầu hàng, chơi lại; chạy test đo thời gian 20 lần (FR-008 AC2, FR-009 AC1); **kiểm tra tay NFR-008** trên máy thật (cảm nhận âm, trễ ≤ 100 ms, nút im lặng iPhone), ghi kết quả cho Converge | FR-008 – FR-012, NFR-008 | T-520, T-521, T-511 | 🍎 | [ ] |
| P5-B9 | Converge phase 5, rồi **Converge toàn app** (mọi FR/NFR, kết quả kiểm tra tay) | FR-001 – FR-015, NFR-001 – NFR-009 | T-522, T-523 | 🍎 | [ ] |
| T-524 | Merge `main`, tag `v0.3` (đủ phạm vi) | — | P5-B9 | 🍎 | [ ] |

## Thứ tự thực hiện

1. **Ngày 1:** T-001 → T-002 → T-003, T-004 (song song) → T-005, T-006 (song song) → T-007. Tối: T-008 (song song được với cả nhóm Windows) → T-009. Trong ngày: bước 6 Analyze (kèm T-010) rồi `P1-B7`. T-501 làm bất kỳ lúc nào trước `P5-B7`.
2. **Ngày 2:** `P1-B7` → T-101 → T-102 → T-103 → T-104, T-105 (song song); T-106 → T-107 song song với nhóm `game_core` → T-108 → T-109, T-110 (song song) → tối T-111 → `P1-B9`. Tối: `P2-B7`.
3. **Ngày 3 sáng:** T-201 → T-202 → T-203; T-204, T-206 song song với T-201…T-203 → T-205 → T-207. `P3-B7` viết song song.
4. **Ngày 3 chiều:** T-301 → T-302, T-303 (song song) → T-304 → T-305 → T-306. Tối: T-208, T-307 → `P2-B9`, `P3-B9` → T-308 (**v0.1**).
5. **Ngày 4:** `P4-B7` → T-401 → T-402 → T-403, T-404 (song song) → T-405 → T-406; T-407 song song với nhóm bàn. Tối: T-416.
6. **Ngày 5:** T-408, T-409 (song song) → T-410 → T-411 → T-412, T-413 (song song) → T-414. Tối: T-415 → `P4-B9` → T-417.
7. **Ngày 6:** `P5-B7` → T-502 → T-503 → T-504 → T-505 → T-506; T-507 → T-508, T-509 (song song) → T-510 → T-511. T-512, T-513 song song với nhóm SQL. Tối: T-514 → T-515 → T-516, T-517 (song song).
8. **Ngày 7:** T-518 → T-519 → T-520, T-521 (song song); T-522. Tối: T-523 → `P5-B9` → T-524.

## Tóm tắt truy vết (ma trận đầy đủ ở `analysis.md`)

| Yêu cầu | Task |
|---|---|
| FR-001 | T-106, T-107, T-109, T-111, T-518, T-519 |
| FR-002 | T-101, T-102, T-103, T-105 |
| FR-003 | T-401 – T-406, T-416, T-506 |
| FR-004 | T-103 – T-105, T-108, T-110, T-304 – T-306, T-406, T-519 |
| FR-005 | T-104, T-108, T-110, T-406 |
| FR-006 | T-301 – T-307 |
| FR-007 | T-407 – T-415 |
| FR-008 | T-502 – T-504, T-511 – T-514, T-518, T-523 |
| FR-009 | T-502, T-505, T-506, T-515, T-523 |
| FR-010 | T-503, T-507, T-509 – T-511, T-516, T-517, T-519 |
| FR-011 | T-508, T-517, T-519 |
| FR-012 | T-204 – T-208, T-306, T-520, T-523 |
| FR-013 | T-201, T-203, T-205 |
| FR-014 | T-201, T-202, T-208 |
| FR-015 | T-203, T-521 |
| NFR-001 | T-001, T-007 – T-009, T-111, T-307, T-416 |
| NFR-002 | T-110, T-307, T-514 |
| NFR-003 | T-001, T-501 |
| NFR-004 | T-002, T-006, T-501, T-514, T-522 |
| NFR-005 | T-008, T-402, T-415 |
| NFR-006 | T-006, T-101 |
| NFR-007 | T-502, T-513 |
| NFR-008 | T-003 – T-005, T-010, T-208, T-523, mọi `Pn-B7` |
| NFR-009 | T-007, T-009 |

## Phụ lục: học Dart theo phase (không phải task, chỉ gợi ý cho người biết JS)

| Trước phase | Nên xem | Giống gì trong JS |
|---|---|---|
| 1 | Biến, kiểu, null safety (`?`, `!`, `??`), class bất biến, record, `switch` pattern, `sealed` | `const`, `?.`/`??`, object; record ≈ tuple |
| 1 | Widget `Stateless`/`Stateful`, `Row`/`Column`, `flutter_test` (`testWidgets`, `tap`, `pump`) | React component, Jest + Testing Library |
| 2 | Riverpod `Notifier`, `ref.watch`/`ref.read`; `Future`, `async/await` | context + hook; `Promise` |
| 3 | Isolate / `compute` | Web Worker |
| 4 | `InteractiveViewer`, `CustomPainter` | `<canvas>` + transform |
| 5 | `Stream`, `supabase_flutter`, SQL/PL/pgSQL cơ bản | Observable, `supabase-js` |

## Đề xuất

> Việc ngoài spec/plan hoặc cần người duyệt quyết định. Bước 6 Analyze sẽ ghi lại vào `analysis.md`.

1. **GitHub Free không khoá được nhánh trên repo private.** Repo private ở gói Free không bật được branch protection/rulesets, nên `lock-tests.yml` chỉ báo đỏ chứ không chặn được merge.
   - **Quyết định (Mon, 2026-12-09): dùng repo public** vì dự án chỉ để học và demo. Khi đó bật được branch protection để `lock-tests` và `ci` chặn merge thật (T-005).
   - Lưu ý: GitHub không cho tự approve PR của chính mình, nên **không** bật "Require approvals"; "Mon duyệt" = Mon xem diff rồi tự merge.
   - Hệ quả cho repo public: mọi thứ trong repo ai cũng đọc được. `env*.json` (URL, anon key, `service_role` của `ttt-test`) **tuyệt đối không commit** (đã có trong `.gitignore`, T-002).
   - Chỗ cần cập nhật chữ khi đưa vào repo (T-004): plan §3.11 và ADR-0005 đang ghi "GitHub private".
2. **Thêm package `material_ui` (phát hiện ở T-006, T-007).** `material_ui` dùng được từ Flutter 3.47; từ Flutter 3.50 (bản dự án đang ghim) `package:flutter/material.dart` bị đánh dấu deprecated; Flutter khuyên dùng package chính thức `material_ui` ([hướng dẫn](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui)). Package này chưa có trong plan §4.
   - **Mon đồng ý hướng đề xuất (2026-12-09):** thêm `material_ui` vào plan §4 và chuyển import trước `P1-B7`, để test phase 1 dùng widget Material từ package mới (chạy `dart fix --apply --code=migrate_design_widgets`).
   - Tạm thời: `lib/app/app.dart` có `// ignore_for_file: deprecated_member_use` để `flutter analyze` trong CI không đỏ; bỏ dòng này khi chuyển.
   - ✓ Bước 6 Analyze (2026-12-09): đã ghi vào `analysis.md`, cập nhật plan §4 và làm luôn T-010 (chuyển import, bỏ dòng `ignore_for_file`, bỏ `cupertino_icons` chưa được duyệt).

3. **PR bước 7 đỏ theo thiết kế nhưng ruleset `main` bắt buộc check xanh (phát hiện ở `P1-B7`, PR #7).** Test bước 7 phải fail nên `analyze-and-test` luôn đỏ, ruleset không cho merge.
   - **Quyết định (Mon, 2026-12-10):** thêm **Repository admin** vào Bypass list của ruleset `main`. Chỉ PR bước 7 (`Pn-B7`) được merge bằng bypass; PR `impl/*` và mọi PR khác phải xanh thật.
   - Hệ quả: sau khi merge test một phase, `main` đỏ cho tới khi PR implement của phase đó merge.
   - Test phase 1 cần thêm T-009 làm thật (3 test `Info.plist`); sửa `Info.plist` là sửa văn bản, làm được trên Windows ở bước 8.
   - ✓ Bước 8 phase 1 (2026-12-10): đã sửa `ios/Runner/Info.plist` (chỉ portrait cho iPhone + iPad, `UIRequiresFullScreen = true`). Phần còn lại của T-009 (chạy trên iOS Simulator, `Podfile.lock`) vẫn chờ Mac.

4. **Hai chỗ spec chưa nói, test phase 1 không kiểm tra (bước 8 phase 1 chọn cách đơn giản nhất, chờ Mon xem).**
   - Bấm "Ván mới" khi bàn còn trống (chưa ai đi): **không hỏi xác nhận**, vì không có gì để mất. Chỉ hỏi khi ván đang dở (đã có nước và chưa kết thúc).
   - Quay lại khi ván **đã kết thúc** (hoặc bàn còn trống): **về màn chính luôn, không hỏi**. Chỉ hỏi khi ván đang dở (FR-001 AC3).
   - Nếu Mon muốn khác, sửa spec rồi thêm test ở bước 7 phase sau.
   - Bước 9 phase 1 (2026-12-10): ghi vào `archive/converge-report-phase1.md` mục 3.1 (G1, G2). **Mon chọn đưa vào spec v1.4** (2026-12-10); test thêm ở `P2-B7` (bảng "AC theo phase").

5. **Bước 8 phase 2 (2026-12-10): 3 chỗ làm khác tasks/plan, chờ Mon xem.**
   - **File âm thanh (T-204):** máy làm việc của bước 8 không vào được Kenney.nl/Freesound (mạng chặn), nên 4 file WAV được **tự tổng hợp** bằng `tool/generate_sounds.py` (chỉ dùng toán, CC0 1.0), ghi ở `assets/sounds/CREDITS.md`. Đạt độ dài và định dạng test yêu cầu. Mon nghe thử; muốn thay bằng file Kenney/Freesound thì giữ đúng tên file và độ dài, sửa dòng tương ứng trong `CREDITS.md`.
   - **`GameMode` chuyển vào `game_core`** (`local_play` vẫn export lại như cũ): `outcomeSound` của `sound` cần `GameMode`, mà plan §3.1 không cho `sound` phụ thuộc `local_play`.
   - **Nút Cài đặt ở màn ván** nhận callback từ `app` (giống màn chính), vì plan §3.1 không cho `local_play` phụ thuộc `settings`.
   - T-208 (kiểm tra iOS, nghe thử) chưa làm: cần Mac/iPhone.
   - Bước 9 phase 2 (2026-12-10): cả 3 chỗ **không khác spec** (FR-012 AC8 chỉ đòi CC0 + ghi nguồn; Tên hiển thị trong Cài đặt có ở FR-015 AC1). Đã đồng bộ `GameMode` vào `plan.md` §3.1, `data-model.md` §1.3, `contracts/game-core-api.md` §1. Khi thay file âm thanh, sửa `_lengths` trong `audio_sound_player.dart` (xem `converge-report.md` mục 3).

6. **Bước 8 phase 4 (2026-12-10): ghi chú cho Converge.**
   - T-401 – T-414 xong, 465 test khoá xanh (`flutter test --exclude-tags server,perf`), `flutter analyze` sạch. `game_core` đã hỗ trợ bàn vô hạn từ phase 1 (`winLength` 5, không hòa, `isInBounds` ±10 000), nên T-401 chỉ cần chạy test, không sửa code.
   - Code dựng từ bản dry-run của bước 7 (`phase4-dryrun/`), đã dọn chú thích. T-413 đạt ngay ở lượt tinh chỉnh đầu (test ≥ 90% `infinite_puzzles.json` và Khó thắng Trung bình ≥ 80%/50 ván đều xanh), không cần thêm lượt.
   - `LocalGameController` có thêm `holdAi()`/`releaseAi()` để máy chờ khi hộp xác nhận đang mở (quyết định của Mon 2026-12-10, ui_hooks_p4.dart).
   - Không thêm package mới. T-415 (đo `perf` trên máy ảo chuẩn) và T-416 (iOS Simulator) cần Mac, chưa làm.
   - Bước 9 phase 4 (2026-12-10): converged. Chỗ máy chờ khi hộp xác nhận mở làm khác chữ FR-006 AC5, FR-007 AC6 → **Mon chọn ghi vào spec v1.5**; plan §3, §8.2 đồng bộ dự phòng 3×3 và mốc 1,5 s. Việc nhỏ cho bước 8 phase 5: `converge-report.md` mục 3.

## Nghi vấn về test

> Bước 8 ghi vào đây nếu nghi test sai (không được sửa test).

1. **`test_FR_010_AC6_ca_2_im_65_giay_cron_xoa_phong_khong_ket_qua` có thể chập chờn (phase 5).** Test lùi `last_seen_at` của 2 người bằng 2 lệnh riêng rồi gọi `cleanup_stale_rooms()` và đòi kết quả ≥ 2. Nếu job `pg_cron` mỗi phút trên `ttt-test` chạy đúng lúc giữa 2 lệnh, cron gỡ người thứ nhất trước, lời gọi của test chỉ đếm được 1. Gặp 1 lần trong lượt chạy đầy đủ thứ 2 ngày 2026-12-10; chạy lại riêng file 2 lần đều xanh; trên Postgres local (không có cron) hàm trả 2. Đề xuất cho người viết test: chấp nhận `n ≥ 1` hoặc kiểm tra kết quả cuối (phòng đã xoá) thay vì số đếm.
2. **`test_FR_008_AC2_vao_phong_..._19_tren_20` phụ thuộc mạng.** Lượt chạy đầu đạt 18/20 với 1 lần 99 s (không nhận realtime trong 5 s) và 1 lần 15 s, các lần khác khoảng 0,3 s; lượt sau đạt. Không sửa gì.
