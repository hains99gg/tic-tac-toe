---
feature: 001-tic-tac-toe
result: issues          # ok | issues
date: 2026-12-09
inputs: constitution v0.1, spec.md v1.2, plan.md v1.2 (+ data-model.md, contracts/), tasks.md (2026-12-08), repo `main` sau PR #3
---

# Analysis: App Tic-tac-toe (iOS + Android)

> Bước 6 của quy trình SDD: reviewer độc lập đối chiếu chéo spec, plan và tasks.
> Lỗi ở `tasks.md` đã sửa luôn trong cùng PR. Lỗi ở spec, plan hoặc constitution **không sửa**, ghi ở mục 2 để Mon quyết.
> Ngoại lệ: plan §4 được sửa vì Mon đã duyệt thêm `material_ui` (tasks.md Đề xuất 2).

## Tóm tắt

- **15/15 FR và 9/9 NFR đều có phần plan và có task.** Không có task "mồ côi".
- **1 vấn đề nghiêm trọng:** phiên bản iOS tối thiểu (Q1). Mon chọn iOS 15 ngày 2026-12-09, đã sửa spec v1.3.
- **7 vấn đề trung bình:** 6 cái đã sửa trong PR này; 1 cái ở constitution (Q2) đã xong ở PR #5 (constitution v0.2).
- **5 vấn đề nhẹ:** 3 cái đã sửa, 2 chữ cũ trong plan chờ Mon.
- Đề xuất 2 (`material_ui`): đã thêm vào plan §4 và làm luôn T-010 (chuyển import, bỏ `cupertino_icons`).

## 1. Ma trận truy vết

"Phase test" = lần bước 7 viết test cho AC đó (bảng "AC theo phase" trong `tasks.md`, đã sửa ở bước này).

| Yêu cầu | Phần plan | Task | Phase test |
|---|---|---|---|
| FR-001 Màn chính chọn chế độ, loại bàn | §3.7 luồng màn hình; AC3 `PopScope` §3.7, §3.3a | T-106, T-107, T-109, T-111, T-406 (Vô hạn), T-518, T-519 | 1 (offline, 3×3), 4 (Vô hạn), 5 (online) |
| FR-002 Luật 3×3 | §3.1 `game_core`; contracts `GameState.play`, `MoveRejection`; không có undo | T-101, T-102, T-103, T-105 | 1 |
| FR-003 Bàn vô hạn | §3.4; giới hạn ±10 000, vùng cuộn 20 001 ô | T-401 – T-406, T-416, T-506 (bản SQL) | 4 |
| FR-004 Kết thúc ván, ván mới | §3.7 chữ kết quả; §3.5 `gameToken` (AC5); không lưu ván (AC6) | T-103, T-104, T-105, T-108, T-110, T-304 – T-306, T-406, T-519 | 1, 3, 4, 5 |
| FR-005 2 người cùng máy | §3.1 `local_play`; §3.8 không khởi tạo Supabase | T-104, T-108, T-110, T-406 | 1, 4 |
| FR-006 AI 3×3 | §3.5 | T-301 – T-307 | 3 |
| FR-007 AI vô hạn | §3.5; `infinite_puzzles.json`, `ai_config.json` | T-407 – T-415 | 4 |
| FR-008 Tạo/vào phòng | §3.3, §3.7; contracts `create_room`, `join_room`, `ALREADY_IN_ROOM` | T-502 – T-504, T-511 – T-514, T-518, T-523 | 5 |
| FR-009 Đồng bộ nước đi | §3.3; `make_move`, `expected_seq`, RLS chỉ đọc | T-502, T-505, T-506, T-515, T-523 | 5 |
| FR-010 Mất kết nối, đầu hàng, rời phòng | §2.2, §3.3a, ADR-0007; contracts/realtime.md | T-503, T-507, T-509 – T-511, T-516, T-517, T-519 | 5 |
| FR-011 Chơi lại online | §3.3a; `request_rematch`, `OPPONENT_LEFT` | T-508, T-517, T-519 | 5 |
| FR-012 Âm thanh | §3.6 `SoundService`, `outcomeSound`, `playSequence`, WAV | T-204 – T-208, T-306, T-520, T-523 | 2, 3, 5 |
| FR-013 Bật/tắt âm thanh | §3.6, `AppSettings.soundOn` | T-201, T-203, T-205 | 2 |
| FR-014 Sáng/tối | §3.7 `themeMode`, tương phản | T-201, T-202, T-208 | 2 |
| FR-015 Màn Cài đặt | §3.7 `Navigator.push`; tên chỉ gửi lúc tạo/vào phòng | T-203, T-521 | 2, 5 |
| NFR-001 iOS/Android, API 26, iOS 15 (spec v1.3) | §10 (`minSdk` 26, iOS 15) | T-001, T-007 – T-009, T-111, T-307, T-416 | 1 (**xem Q1**) |
| NFR-002 Offline không cần mạng | §3.8 Supabase khởi tạo lười | T-110, T-307, T-514 | 3 |
| NFR-003 Chi phí 0đ | §2, §8.1 | T-001, T-501 | — (không có AC đo được) |
| NFR-004 Không commit secret | §3.8 | T-002, T-006, T-501, T-514, T-522 | 5 |
| NFR-005 ≥ 50 fps, 300 quân | §3.4, §3.10 tag `perf` | T-008, T-402, T-415 | 4 |
| NFR-006 Luật/AI tách UI | §3.1 | T-006, T-101 | 1 |
| NFR-007 Kiểm tra input | §3.7, data-model §2.4, `input_cases.json` | T-502, T-513 | 5 |
| NFR-008 Mỗi AC ≥ 1 test, kiểm tra tay | §3.10, §3.6 | T-003 – T-005, T-010, T-208, T-523, mọi `Pn-B7` | mọi phase |
| NFR-009 Chỉ màn dọc | §3.7 | T-007, T-009 | 1 |

Đối chiếu từng AC với bảng "AC theo phase": sau khi sửa (S3–S6), mọi AC của FR-001 → FR-015 có ít nhất một phase viết test. FR-010 AC2 bị bỏ ở spec v1.1 nên không có test, đúng.

## 2. Vấn đề phát hiện

### 2.1 Cần Mon quyết (spec / plan / constitution, chưa sửa)

| Mã | Loại | Mô tả | Mức độ | Đề xuất |
|---|---|---|---|---|
| Q1 ✓ | Plan lệch spec / lệch thực tế công cụ | Spec NFR-001 và plan §10 ghi **iOS 13**, T-009 ghi "deployment target 13". Nhưng `flutter create` của Flutter 3.50.2 (bản đang ghim) đã đặt sẵn `IPHONEOS_DEPLOYMENT_TARGET = 15.0` trong `ios/Runner.xcodeproj` (commit T-002). Template Flutter thường đặt đúng mức tối thiểu mà Flutter hỗ trợ, nên hạ xuống 13 nhiều khả năng không build được. Nếu bước 7 viết test "iOS 13" theo spec thì test sẽ đỏ mãi. | **Nghiêm trọng** (chặn T-009 tối nay và test NFR-001 ở `P1-B7`) | **Khuyên:** sửa spec NFR-001 và plan §10 thành **iOS 15** (spec v1.3, chỉ đổi 1 con số). App không lên store, chỉ chạy Simulator và máy của Mon, nên không mất gì. T-009 tạm giữ 15.0 trong lúc chờ (đã ghi vào task). Tối nay trên Mac có thể kiểm tra thêm: đổi thử về 13 rồi `flutter build ios --simulator`; nếu lỗi thì chắc chắn phải là 15. |
| Q2 ✓ | Vi phạm constitution (thiếu nội dung) | Constitution v0.1 còn trống: §1 quy mô và đặc thù, §3 ngôn ngữ và thư viện được phép, §4 chuẩn code (lint, đặt tên, xử lý lỗi, logging), `owner`, `updated`. Bước 8 Implement đọc constitution để biết chuẩn code, nên hiện bước 8 không có quy ước nào để theo. Plan §9 đã soạn sẵn nội dung đề xuất. | Trung bình | Mon (Tech lead) chép plan §9 vào constitution, tăng lên v0.2, trước `P1-B7`. Có thể giao cho 1 thread làm PR nhỏ. |
| Q3 | Mâu thuẫn thuật ngữ (plan) | Plan §3.10 (dòng "Online phía app") và §10 (FR-010) gọi `leftByTimeout` như một trạng thái của controller. Trong contracts và data-model, `leftByTimeout` là **mã lỗi** `AppError`, còn **cờ trạng thái** là `OnlineGameView.exitedByTimeout`. Bước 7 không đọc plan nên test không bị ảnh hưởng, nhưng người đọc plan dễ nhầm. | Nhẹ | Lần sửa plan sau: đổi 2 chỗ đó thành "`AppError(leftByTimeout)` → `exitedByTimeout`". |
| Q4 | Chữ cũ (plan) | Plan dòng 14 và bảng file đi kèm (dòng 26) trỏ tới `sdd-plan/adr/` và link `adr/`; trong repo ADR nằm ở `docs/adr/`, link `adr/` bị gãy. | Nhẹ | Lần sửa plan sau: đổi link thành `../../docs/adr/`, bỏ câu về `sdd-plan/adr/`. |

### 2.2 Đã sửa trong PR này

| Mã | Loại | Mô tả | Mức độ | Đã làm |
|---|---|---|---|---|
| S1 | Vi phạm constitution §3 | `flutter create` 3.50.2 tự thêm `material_ui` và `cupertino_icons` vào `pubspec.yaml` (T-002), cả hai chưa có trong plan §4. Constitution: không thêm dependency khi chưa duyệt trong plan. | Trung bình | `material_ui`: Mon đã duyệt (Đề xuất 2) → thêm vào plan §4. `cupertino_icons`: app không dùng → bỏ khỏi `pubspec.yaml` và `pubspec.lock` (T-010), plan §4 ghi vào "Không dùng". |
| S2 | Đề xuất 2 chưa thành task | Mon duyệt chuyển sang `material_ui` trước `P1-B7`, nhưng không có task nào làm việc này và `P1-B7` không phụ thuộc vào nó. | Trung bình | Thêm **T-010** (đã làm trong PR này: đổi import ở `lib/app/app.dart`, bỏ dòng `ignore_for_file`); `P1-B7` phụ thuộc T-010. Sửa chữ Đề xuất 2: `material_ui` dùng được từ 3.47, bị deprecate chính thức từ **3.50**. |
| S3 | Yêu cầu chưa có test ở phase nào (FR-012 đấu máy) | Bảng "AC theo phase" phase 3 chỉ có FR-012 AC3–AC4. Thiếu: AC1 (quân **của máy** phát `place`), AC5 (hòa khi đấu máy), AC9 (nước cuối của máy: `place` rồi âm kết quả). Phase 2 chỉ test phần 2 người cùng máy. | Trung bình | Phase 3 thêm FR-012 AC1, AC5, AC9; T-306 ghi thêm các AC này. |
| S4 | Yêu cầu chưa có test ở phase nào (FR-012 online) | Phase 5 chỉ có FR-012 AC1, AC3–AC4 nhưng T-520 làm cả AC5 (cả 2 nghe hòa), AC9; còn AC2 (nước bị server từ chối thì không phát âm) không có ở đâu. | Trung bình | Phase 5 đổi thành FR-012 AC1–AC5, AC9; T-520 thêm "bị từ chối/gửi thất bại → không âm". |
| S5 | Thứ tự phase không khớp (FR-001 AC2, bàn vô hạn) | Phase 1 test FR-001 AC2 (chọn 3×3 hoặc Vô hạn rồi vào ván), nhưng ván vô hạn tới phase 4 mới có (T-406) → test phase 1 sẽ đỏ tới tận phase 4. Phase 4 cũng thiếu FR-004 AC1 (tô đường thắng trên bàn vô hạn) và FR-005 AC1 trên bàn vô hạn, dù T-406 làm các việc này. | Trung bình | Phase 1: FR-001 AC2 chỉ test có đủ 2 lựa chọn và vào được ván 3×3. Phase 4 thêm: FR-001 AC2 (Vô hạn), FR-004 AC1, FR-005 AC1 trên bàn vô hạn. |
| S6 | Tham chiếu bước 7 không đọc được | Phase 5 ghi "theo cách hiểu F1–F3 của checklist", nhưng bước 7 không đọc `checklist.md` và `tasks.md`. | Trung bình | Chép thẳng nội dung F1, F2, F3 vào ô phase 5 để prompt bước 7 mang theo. |
| S7 | Task mô tả sai spec | T-204 ghi "`place`, `win`, `lose` dài 1–2 s". Spec chỉ yêu cầu `win`/`lose` dài 1–2 s; `place` là tiếng gõ ngắn (FR-012 AC1). | Nhẹ | Sửa thành "`place` ngắn; `win`, `lose` dài 1–2 s". |
| S8 | Mâu thuẫn thuật ngữ (tên check CI) | T-005 gọi check bắt buộc là `lock-tests` và `ci`; trên GitHub tên check thật là `check-locked-tests` và `analyze-and-test` (tên job), `lock-tests`/`ci` là tên workflow. | Nhẹ | Sửa T-005 ghi cả 2 tên. |
| S9 | Trạng thái task | T-001 → T-007 đã xong (PR #1 – #3 đã merge) nhưng còn `[ ]`; frontmatter còn "chờ Mon xem". | Nhẹ | Tick `[x]` T-001 → T-007 và T-010; cập nhật frontmatter. T-008, T-009 (Mac) để tối nay. |

### 2.3 Đã kiểm tra, không có vấn đề

- **Task không thuộc yêu cầu nào:** không có. T-308, T-417, T-524 (tag) là mốc của spec §1; T-522 (README) phục vụ NFR-004 và plan §5–§6.
- **Plan lệch spec** (ngoài Q1): đã soát các ngưỡng số: offline ≤ 15 s (plan 13 s), bị tính rời 60–64 s, thấy rời ≤ 75 s (plan 68 s), ô 20–80 px (40 px × 0,5–2,0), AI Khó ≤ 1,5 s (ngân sách 1,0 s), Dễ 35–65% trên 200 lần, đo mạng 19/20, hòa 0,8–1,2 s. Đều khớp.
- **Dependency:** `flutter_riverpod` ^3.5, `shared_preferences` ^2.5, `audioplayers` ^6.8, `supabase_flutter` ^2.18 (2.x), `mocktail`, `flutter_lints` trong `pubspec.yaml` đều nằm trong plan §4.
- **Thuật ngữ trong spec** (Quân, Ván, Phòng, Rời phòng, Mất kết nối, Máy ảo chuẩn, Mạng chuẩn) được dùng nhất quán ở plan và tasks. `humanMark` (cấu hình đấu máy) và `mySide` (tham số `outcomeSound`) là 2 khái niệm khác nhau, dùng đúng chỗ.
- **Secret:** `.gitignore` có `env*.json` trừ `env.example.json`; repo public không chứa khoá thật.

## 3. Kết luận

**result: issues.** Không có lỗ hổng truy vết; các lỗi ở `tasks.md` đã sửa. Trước khi sang bước 7 (`P1-B7`), Mon cần:

1. ✓ **Q1 đã quyết (Mon, 2026-12-09): iOS 15.** Đã sửa trong PR này: spec v1.3 NFR-001, plan §10, T-009, bảng AC phase 1.
2. ✓ **Q2 đã xong:** constitution v0.2 điền từ plan §9 (PR #5); v0.3 chốt thêm tên test `test_FR_xxx_ACy_...` và database Supabase (PostgreSQL).
3. Merge PR này (gồm T-010). Q3, Q4 là chữ cũ, gộp vào lần sửa plan tới.

Sau 3 việc trên thì sang bước 7 phase 1 được, không cần chạy lại bước 6.

## Lịch sử

| Ngày | Thay đổi |
|---|---|
| 2026-12-09 | Bản đầu. Sửa `tasks.md` (S2 – S9, thêm T-010), plan §4 thêm `material_ui`, làm T-010 |
| 2026-12-09 | Q1 đã quyết: iOS 15 (spec v1.3, plan §10, T-009) |
| 2026-12-09 | Q2 đã xong: constitution v0.2 (PR #5), v0.3 |
