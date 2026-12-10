---
feature: 001-tic-tac-toe
phase: 4
iteration: 1
result: converged          # converged | gaps — trong phạm vi phase 4; đo hiệu năng trên máy ảo chuẩn (T-415) và iOS (T-416) còn chờ Mac, xem mục 3
date: 2026-12-10
spec_version: 1.5 (Mon (PO) duyệt trong PR converge này, mục 4)
commit: a6f1dbe (main, sau PR #19)
---

# Converge report: App Tic-tac-toe — phase 4, lần 1

> Báo cáo phase 1–3 lưu ở `archive/converge-report-phase1.md`, `archive/converge-report-phase2.md`, `archive/converge-report-phase3.md`.

**Phạm vi đối chiếu:** đúng các AC của phase 4 (bàn vô hạn, 2 người cùng máy và đấu máy):
FR-003 AC1–AC9; FR-007 AC1–AC8; NFR-005; FR-001 AC2–AC3, FR-004 AC1–AC3, AC5, FR-005 AC1–AC2 trên bàn vô hạn;
FR-014 AC4 cho màn bàn vô hạn và màn đấu máy (việc phase 3 để lại);
cách tính thời gian máy đi Mon chốt ở `P4-B7` (gọi AI ngay khi tới lượt, mốc 1,5 s, dự phòng, máy chờ khi hộp xác nhận mở), áp dụng cho cả FR-006 AC4–AC5 ở 3×3.
Đối chiếu lại AC phase 1–3 bằng cùng bộ test (không đổi kết quả). Phần thuộc phase 5 ghi "phase 5", không tính là thiếu.

## 1. Kết quả test

- Tổng: **465** | Pass: **465** | Fail: **0**
  Nguồn: CI `ci` / job `analyze-and-test` trên `main` @ `a6f1dbe`, chạy `flutter test --exclude-tags server,perf`
  ([run 48507478486](https://github.com/hains99gg/tic-tac-toe/actions/runs/48507478486)): "🎉 465 tests passed."; `flutter analyze`: "No issues found!".
  Cùng kết quả trên nhánh PR #19 ([run 48504688435](https://github.com/hains99gg/tic-tac-toe/actions/runs/48504688435)); `lock-tests` xanh ([run 48504688189](https://github.com/hains99gg/tic-tac-toe/actions/runs/48504688189)).
  465 = 263 test phase 1–3 + 202 test phase 4.
- **Không chạy trong CI** (tag `perf`, cần máy ảo chuẩn trên Mac): `integration_test/perf_infinite_test.dart` → `test_NFR_005_ban_300_quan_cuon_phong_it_nhat_50_fps`, `test_FR_007_AC6_…` (AI Khó ≤ 1,5 s trên máy ảo chuẩn). Đây là T-415, xem mục 3.
- Test đã bị sửa so với bản khóa: **không**.
  - Test phase 4 khoá ở PR #18 (merge `5a39893`). `git diff --stat 5a39893 a6f1dbe -- test/ integration_test/` cho kết quả rỗng: PR #19 không đụng `test/`, `integration_test/`.
  - PR #18 chỉ **thêm** file test (`git diff --numstat aa855ad 5a39893 -- test/ integration_test/`): 10 file mới, và `test/fixtures/win_cases.json` thêm 94 dòng, bớt 1 dòng. Dòng bớt là ca 3×3 cuối được thêm dấu phẩy để nối các ca vô hạn; nội dung ca 3×3 không đổi. Không sửa file test phase 1–3 nào.
  - Ghi chú: CI trên `main` @ `5a39893` (sau PR #18, trước PR #19) đỏ là đúng quy trình: test khoá trước, code chưa có.
- Kiểm tra độc lập của reviewer: chạy module `ai` + `game_core` bằng **Dart SDK 3.14.3 thuần, không có Flutter** (chép 2 module sang một package tạm), gọi AI qua `Isolate.run` như `aiRunnerProvider`, máy Linux 4 nhân:
  - Khó ở chế độ thời gian thật (`AiLimits.time(1000 ms)`, mặc định của `createAi`): 132 nước trong 4 ván tự đấu với Trung bình, thời gian mỗi nước kể cả dựng isolate: trung vị **1000 ms**, lớn nhất **1004 ms**. Khó luôn dùng gần hết ngân sách 1,0 s (iterative deepening tới hết giờ), còn dư ≈ 0,5 s so với mốc 1,5 s. Trên máy ảo chuẩn cần đo lại (T-415).
  - 4 ván Khó đấu Trung bình: Khó thắng 3, 1 ván chưa kết thúc sau 120 nước. Khớp test `…_kho_thang_trung_binh_it_nhat_80_phan_tram_50_van` (đo ở độ sâu cố định).
  - Bàn 300 quân: Dễ, Trung bình, Khó đều trả nước trong ≤ 2 ms (trên bàn đó luôn có nước thắng hoặc chặn ngay). Nước dự phòng Trung bình chạy trên isolate chính ≈ 1 ms, không làm giật giao diện.
  - Module `ai` chạy được không cần app (NFR-006).
- Kiểm tra tay: Mon đang thử phase 4 trên **Android Emulator** (2026-12-10), chưa có phản hồi lúc viết báo cáo. Chưa chạy iOS Simulator (T-416, cần Mac).

## 2. Đối chiếu từng yêu cầu

Đường dẫn test tính từ `test/`. Code tính từ `lib/modules/`.

| Yêu cầu | Đã đáp ứng | Bằng chứng (file / test) | Ghi chú |
|---|---|---|---|
| FR-003 AC1 | [x] | `board_ui/src/infinite_board.dart`: `_center()` khi dựng lần đầu và khi `cells` về rỗng, tâm ô (0,0) trùng tâm vùng nhìn thấy; lượt đầu X do `game_core`; `local_play/infinite_board_test.dart` → `test_FR_003_AC1_mo_van_luot_X_va_o_0_0_o_giua_man_hinh`, `…_cham_o_0_0_dat_X_vao_dung_o_0_0`, `…_cham_dung_toa_do_o_bat_ky_dat_vao_o_do`, `…_quan_duoc_ve_ra_trong_o`; `game_core/game_core_infinite_test.dart` (3 test AC1) | |
| FR-003 AC2 | [x] | `game_core` (`winLength` 5, `findWinLine`, có từ phase 1); `game_core_infinite_test.dart` (5 test AC2, ca vô hạn trong `fixtures/win_cases.json`); `test_FR_003_AC2_FR_004_AC1_X_5_ngang_thang_to_duong_thang`, `…_O_5_cheo_thang_hien_O_thang` | |
| FR-003 AC3 | [x] | `game_core_infinite_test.dart` (3 test AC3); `test_FR_003_AC3_FR_004_AC1_6_quan_doc_thang_to_du_6_o` | |
| FR-003 AC4 | [x] | `game_core_infinite_test.dart` (4 test AC4); `test_FR_003_AC4_4_quan_lien_chua_thang_van_den_luot_O` | |
| FR-003 AC5 | [x] (test) | `InteractiveViewer.builder`, `minScale` 0,5, `maxScale` 2,0, ô 40 px → 20–80 điểm ảnh; `test_FR_003_AC5_vuot_1_ngon_bang_cuon_theo_tay`, `…_chum_2_ngon_thu_nho_toi_thieu_20_diem_anh`, `…_mo_2_ngon_phong_to_toi_da_80_diem_anh`, `…_co_o_luc_mo_van_trong_khoang_20_80`, `…_chum_khong_dat_quan_va_van_cham_dung_o` | Cử chỉ thật trên iOS Simulator: T-416, chờ Mac |
| FR-003 AC6 | [x] (test) | `GestureDetector(onTapUp)` bọc `InteractiveViewer`: vuốt thắng trong gesture arena nên không thành chạm; đổi toạ độ bằng `TransformationController.toScene`; `test_FR_003_AC6_vuot_bat_dau_tren_o_trong_khong_dat_quan`, `…_vuot_nhanh_fling_khong_dat_quan`, `…_cham_sau_khi_vuot_van_dat_dung_1_quan` | T-416 |
| FR-003 AC7 | [x] | `InfiniteBoardState.goToLastMove()`: `Matrix4Tween` 300 ms tới `lastMove`, giữ hệ số phóng; nút `OutlinedButton` "Về nước cuối" ở `local_play/src/local_game_screen.dart`; `test_FR_003_AC7_co_quan_nut_bat_va_cuon_toi_quan_vua_dat`, `…_nut_di_toi_nuoc_cuoi_khong_phai_nuoc_dau`, `…_nut_van_dung_duoc_khi_van_da_ket_thuc` | |
| FR-003 AC8 | [x] | Cảnh 20 001 × 20 001 ô, `boundaryMargin: EdgeInsets.zero`, `_matrixFor` kẹp trong cảnh; `game_core` `isInBounds` tính cả biên; `game_core_infinite_test.dart` (7 test AC8); `test_FR_003_AC8_keo_manh_sang_phai_dung_o_bien_10000`, `…_keo_manh_xuong_duoi_…`, `…_keo_manh_len_tren_trai_dung_o_goc_am`, `…_chum_khi_dang_o_bien_van_khong_vuot_bien`; `ai/ai_infinite_test.dart` → `test_FR_007_AC2_FR_003_AC8_moi_muc_nuoc_sat_bien_khong_ra_ngoai_bien` | |
| FR-003 AC9 | [x] | `onPressed: game.lastMove == null ? null : …` (nút tắt khi bàn trống); `test_FR_003_AC9_ban_trong_nut_an_hoac_tat`, `…_ban_trong_bam_nut_khong_co_tac_dung`, `…_van_moi_ban_trong_lai_nut_an_hoac_tat` | |
| FR-007 AC1 | [x] | `board_type_screen.dart` bỏ `showComingSoon` cho bàn Vô hạn; màn thiết lập dùng chung với phase 3; `local_play/vs_ai_infinite_test.dart` → `test_FR_007_AC1_vo_han_co_3_muc_2_ben_mac_dinh_TB_di_truoc`, `test_FR_007_AC1_FR_001_AC2_chon_<mức>_vao_ban_vo_han`, `…_nguoi_di_sau_may_cam_X_di_nuoc_dau` | |
| FR-007 AC2 | [x] | `ai/src/infinite_ai.dart` `chooseMove`: `myWins` kiểm tra trước mọi mức; `test_FR_007_AC2_<mức>_<thế>` (mỗi mức × mỗi thế), `…_moi_muc_goi_khi_van_da_xong_nem_StateError`, `…_FR_003_AC8_moi_muc_nuoc_sat_bien_…` | |
| FR-007 AC3 | [x] | Dễ: `_pick(_cands(1))`; đối thủ có ô tạo 5 thì chặn nếu `random.nextBool()`; `test_FR_007_AC3_de_luon_di_o_cach_quan_gan_nhat_toi_da_1`, `…_de_1_quan_tren_ban_di_1_trong_8_o_quanh`, `…_de_nguoi_co_4_lien_mo_2_dau_chan_35_65`, `…_bi_chan_1_dau_chan_35_65`, `…_ai_config_dung_200_lan_khoang_35_65`, `…_de_khong_dung_uu_tien_chan_ba_thoang`, `…_de_cung_seed_cung_ket_qua` | Dễ cũng chặn (50%) "bốn gãy" X X · X X, spec chỉ nói "4 quân liền". Xem mục 4 |
| FR-007 AC4 | [x] | Trung bình: chặn ô tạo 5 của đối thủ → chặn 2 đầu ba thoáng (`_openThreeBlocks`, chỉ dãy đúng 3 liền, 2 đầu trống) → `_best` theo `_cellScore` (cửa sổ 5 ô, nhìn 1 nước); 11 test AC4, gồm `…_trung_binh_ba_gay_khong_bat_buoc_chan`, `…_ba_bi_chan_1_dau_khong_bat_buoc_chan`, `…_co_4_lien_va_ba_thoang_thi_chan_4`, `…_chan_ba_thoang_truoc_ca_khi_tu_tao_duoc_bon`, `…_khong_co_de_doa_thi_tu_tao_bon_mo` | |
| FR-007 AC5 | [x] | Khó: negamax alpha-beta, 10 ứng viên tốt nhất mỗi tầng, `AiLimits.depth(4)` từ `fixtures/ai_config.json`; `test_FR_007_AC5_kho_giai_dung_it_nhat_90_phan_tram_the_co` (24 thế trong `infinite_puzzles.json`), `…_kho_thang_trung_binh_it_nhat_80_phan_tram_50_van`, `…_bo_the_co_du_20_va_hop_le`, `…_the_chan_4_accept_dung_moi_o_chan`, `…_kho_cung_seed_cung_do_sau_cung_nuoc` | T-413 đạt ở lượt tinh chỉnh đầu |
| FR-007 AC6 | [~] | Controller gọi AI qua Isolate ngay khi tới lượt máy, đặt quân lúc `max(T0 + trễ, có nước)`, quá 1,5 s từ T0 dùng nước dự phòng; khi máy nghĩ vẫn cuộn, phóng, dùng "Về nước cuối"; `vs_ai_infinite_test.dart` → 9 test AC6 (`…_AI_duoc_goi_ngay_khi_toi_luot_may`, `…_AI_treo_dat_nuoc_du_phong_trong_1_5s_tre_300/800`, `…_AI_loi_dung_nuoc_du_phong_sau_do_tre`, `…_tinh_lau_1000ms_dat_quan_ngay_khi_xong`, `…_may_nghi_van_vuot_cuon_duoc`, `…_may_nghi_nut_ve_nuoc_cuoi_van_dung_duoc`, `…_hop_van_moi_mo_qua_1_5s_may_chua_dat_huy_thi_dat`, …); `ai_infinite_test.dart` → `…_kho_qua_isolate_tra_nuoc_trong_1_5_s`, `…_kho_gioi_han_thoi_gian_van_thang_ngay_va_chan`; reviewer đo ≤ 1004 ms (mục 1) | **Ngưỡng ≤ 1,5 s trên máy ảo chuẩn** chưa đo: T-415. Khi hộp xác nhận mở, máy chờ quá 1,5 s (quyết định của Mon); đã ghi ở spec v1.5, xem mục 4 |
| FR-007 AC7 | [x] (test) | `ai` chỉ import `dart:math` và `game_core`; `test_FR_007_AC7_NFR_006_module_ai_chi_dung_dart_math_va_game_core`, `test_FR_007_AC7_vo_han_dau_may_khong_mang_tron_van` | Chạy thật ở chế độ máy bay: gộp với T-307, chờ Mac |
| FR-007 AC8 | [x] | `state.cells.isEmpty → (0,0)` trước mọi nhánh; `test_FR_007_AC8_ban_trong_muc_<mức>_di_0_0`, `…_kho_gioi_han_thoi_gian_ban_trong_van_0_0`, `…_trong_app_muc_<mức>_may_di_0_0` | |
| FR-006 AC4–AC5 (3×3, cách tính thời gian mới) | [x] | Cùng `_scheduleAi` cho 2 loại bàn; dự phòng 3×3 gọi `chooseMove` của chính AI đúng mức đã chọn trên isolate chính; `vs_ai_infinite_test.dart` → `test_FR_006_AC4_3x3_isolate_loi_kho_tinh_lai_dung_muc_kho`, `…_isolate_loi_kho_that_van_khong_thua`, `test_FR_006_AC5_3x3_AI_goi_ngay_dat_quan_luc_het_tre`, `…_AI_treo_dat_quan_trong_1_5s_dung_muc`, `…_hop_van_moi_mo_qua_1_5s_dong_y_khong_co_nuoc_may`; 89 test phase 3 vẫn xanh | Đóng 2 việc phase 3 để lại (dự phòng 3×3, mốc 1,5 s). 3×3 bình thường giờ đặt quân đúng lúc hết trễ (≤ 0,8 s), không còn cộng thêm thời gian tính |
| FR-001 AC2 (vô hạn) | [x] | `test_FR_001_AC2_2_nguoi_chon_vo_han_vao_ban_vo_han`, `…_vo_han_quay_lai_khi_ban_trong_ve_man_chinh`, `test_FR_007_AC1_FR_001_AC2_…` | Online: phase 5 (vẫn `showComingSoon`) |
| FR-001 AC3 (vô hạn) | [x] | `PopScope(canPop: !inProgress)` dùng chung; `holdAi()` trước hộp "Rời ván?", `releaseAi()` khi huỷ; `test_FR_001_AC3_vo_han_van_dang_do_quay_lai_hoi_xac_nhan`, `…_vo_han_hop_roi_van_mo_may_chua_dat_huy_thi_dat` | |
| FR-004 AC1 (vô hạn) | [x] | `winLine` → `InfiniteBoard` tô nền `primaryContainer`; chữ kết quả dùng chung `statusText`; `test_FR_004_AC1_vo_han_nguoi_thang_hien_Ban_thang_to_duong`, `…_may_thang_hien_May_thang`, `…_nguoi_cam_O_thang_hien_Ban_thang`, `…_van_xong_cham_o_trong_khong_dat`, cùng 3 test `FR_003_AC2/AC3_FR_004_AC1` ở trên | Bàn vô hạn không có "Hòa" (đúng §1.2b) |
| FR-004 AC2 (vô hạn) | [x] | `newGame()` giữ `config`; `InfiniteBoard.didUpdateWidget` căn giữa lại khi bàn về rỗng; `test_FR_004_AC2_vo_han_van_moi_giu_ban_vo_han_va_can_giua`, `…_giu_muc_de_va_nguoi_di_truoc`, `…_giu_muc_kho_va_nguoi_di_sau` | |
| FR-004 AC3 (vô hạn) | [x] | `_onNewGame` chỉ hỏi khi `inProgress`; `test_FR_004_AC3_vo_han_van_dang_do_van_moi_hoi_huy_giu_ban`, `…_ban_trong_van_moi_khong_hoi` | |
| FR-004 AC5 (vô hạn) | [x] | `_gameToken` + `placed`/`result` trong `_scheduleAi`; `cancelPendingAi()` huỷ cả hẹn giờ trễ, hẹn giờ 1,5 s và nước đang giữ; `test_FR_004_AC5_vo_han_van_moi_luc_may_nghi_bo_ket_qua_muon`, `…_vo_han_roi_van_luc_may_nghi_khong_dat_quan` | |
| FR-005 AC1–AC2 (vô hạn) | [x] | `test_FR_005_AC1_vo_han_luot_doi_sau_moi_nuoc`, `test_FR_005_AC2_vo_han_khong_mang_choi_tron_van` | |
| FR-014 AC4 (màn mới phase 3–4) | [x] | `InfiniteBoard` chỉ dùng màu `ColorScheme`; `app/theme_contrast_p4_test.dart` → `test_FR_014_AC4_<sáng/tối>_man_thiet_lap_dau_may`, `…_man_van_dau_may_3x3`, `…_man_van_dau_may_3x3_may_thang`, `…_ban_vo_han_2_nguoi_chu`, `…_ban_vo_han_dau_may_chu`, `…_quan_X_O_tren_ban_vo_han` | Đóng việc phase 3 để lại (đo tương phản màn đấu máy) |
| NFR-005 | [~] | `CustomPainter` chỉ vẽ lưới trong vùng nhìn thấy, bỏ qua quân ngoài vùng; `test_NFR_005_ban_300_quan_van_ve_cuon_phong_va_cham_dung` (chạy được, chưa đo khung hình) | **≥ 50 fps trên máy ảo chuẩn chưa đo:** `integration_test/perf_infinite_test.dart` (tag `perf`), T-415 chờ Mac |
| NFR-006 | [x] | `ai`, `game_core` Dart thuần; reviewer chạy bằng Dart SDK không có Flutter (mục 1) | |
| NFR-008 | [x] (phase 4) | Mỗi AC phase 4 có ≥ 1 test tên chứa mã (bảng trên, 202 test + 2 test `perf`); test khoá ở PR #18, không bị sửa (mục 1) | |
| NFR-001 | [~] | Mon đang thử trên Android Emulator | iOS Simulator: T-111, T-208, T-307, T-416 chờ Mac |
| NFR-003 | [x] | PR #19 không thêm package. PR #18 thêm dev dependency `integration_test` (SDK Flutter, miễn phí, plan §3.10) | |
| AC phase 1–3 | [x] | 263 test vẫn xanh trong 465 | Không đổi so với `archive/converge-report-phase3.md` |
| FR-008 – FR-011, FR-015 AC3, NFR-004, NFR-007 (online) | — | phase 5 | Ngoài phạm vi phase 4 |

## 3. Phần còn thiếu (input cho lần chạy bước 8 tiếp theo)

Không có AC nào của phase 4 bị thiếu code hoặc test đỏ. Còn lại:

- [ ] **T-415 (chờ Mac):** chạy `integration_test/perf_infinite_test.dart` trên máy ảo chuẩn: cuộn/phóng bàn 300 quân ≥ 50 fps (NFR-005), AI Khó ≤ 1,5 s (FR-007 AC6). Đây là 2 ngưỡng số của yêu cầu Must chỉ đo được trên Mac. Nếu không đạt: quay lại bước 8 (gợi ý: `shouldRepaint` đang luôn trả `true`, có thể so `cells`/`view`; ngân sách AI Khó có thể hạ từ 1,0 s).
- [ ] **T-416 (chờ Mac):** iOS Simulator: vuốt, chụm 2 ngón, chạm không nhầm vuốt, "Về nước cuối" (FR-003 AC5–AC7, NFR-001). Gộp với T-111, T-208, T-307.
- [ ] **Phản hồi của Mon trên Android Emulator:** nếu có lỗi thì ghi vào lần converge sau.
- [ ] **Nhỏ, không có test, nên sửa ở bước 8 phase 5 khi động tới controller:** nếu nước dự phòng cũng ném lỗi (`_scheduleAi` → `fallback()` → `catch`), controller chỉ ghi log và ván bị kẹt ở lượt máy (bàn khoá, chỉ thoát được bằng Ván mới hoặc quay lại). Thực tế gần như không xảy ra (dự phòng là AI Trung bình hoặc 3×3 chạy trên isolate chính), nhưng có thể chọn một ô trống bất kỳ cạnh quân cuối làm lớp dự phòng cuối.
- [ ] **Từ phase 2, chưa làm:** chú thích "Lý do ván kết thúc bằng thắng thua." trong `game_core/src/types.dart` vẫn nằm trên `GameMode` (phase 4 không động tới `game_core`). Sửa kèm task đầu tiên của phase 5 động tới `game_core`.
- [ ] **Từ phase 2, theo dõi tiếp:** khi thay file âm thanh, sửa `AudioSoundPlayer._lengths` cùng lúc (FR-012 AC9).

## 4. Phần làm thêm hoặc làm khác ngoài spec / plan

> Code không gắn với yêu cầu nào trong spec. Cần gỡ hoặc đưa người duyệt quyết định.

Ba quyết định Mon chốt ở `P4-B7` (đã ghi ở `contracts/game-core-api.md` §3, `test/helpers/ui_hooks_p4.dart`, `tasks.md` P4-B7). Đối chiếu với spec:

1. **Gọi AI ngay khi tới lượt máy, song song với độ trễ; mốc 1,5 s tính từ lúc tới lượt máy.** Khớp chữ của FR-006 AC5 (0,3–0,8 s) và FR-007 AC6 (≤ 1,5 s) tốt hơn cách cũ (phase 3 cộng thời gian tính sau độ trễ). Spec không nói mốc tính từ lúc nào; đã ghi rõ ở spec v1.5 (dưới).
2. **3×3: Isolate lỗi hoặc quá giờ thì tính lại đúng mức đã chọn trên isolate chính.** Đường lỗi, spec không nói gì; giữ FR-006 AC2, AC4 đúng cả khi lỗi. Không cần sửa spec. Ở đường lỗi này, máy 3×3 có thể đi muộn tới 1,5 s (trái chữ 0,3–0,8 s của FR-006 AC5), chấp nhận vì chỉ xảy ra khi Isolate treo. **Plan §8.2 còn ghi "dùng nước của mức Trung bình" cho mọi bàn, và sơ đồ §3 còn "chờ 0,3–0,8 s rồi gọi AI": đã đồng bộ plan trong PR converge này.**
3. **Hộp xác nhận (Ván mới, rời ván) đang mở thì máy chờ, không đặt quân dưới hộp** (`holdAi()`/`releaseAi()`). Đây là chỗ code **làm khác chữ của spec**: FR-006 AC5 ("máy đi trong vòng 0,3–0,8 giây") và FR-007 AC6 ("trả nước đi trong ≤ 1,5 giây") không có ngoại lệ, còn code cho máy đi muộn hơn khi người chơi đang đọc hộp. Hành vi hợp lý (bàn không đổi dưới hộp) và đã có test khoá. **Spec v1.5**: thêm 1 mục Clarification ghi (a) mốc 0,3–0,8 s và 1,5 s tính từ lúc tới lượt máy, (b) khi hộp xác nhận Ván mới/rời ván đang mở thì máy chờ tới khi hộp đóng. Không thêm AC, không đổi test. **Mon (PO) chọn ghi vào spec v1.5 (2026-12-10); đã sửa trong PR converge này.**

Phần làm thêm khác, đều nhỏ, không cần gỡ:

- **Dễ và Trung bình chặn cả "bốn gãy"** (X X · X X): code coi mọi ô làm đối thủ đủ 5 là "4 quân liền". Trung bình có test khoá đòi việc này (`…_trung_binh_chan_4_gay_X_X_trong_X_X`); với Dễ thì spec chỉ nói "4 quân liền", chặn thêm 50% bốn gãy không trái AC nào và hợp lý.
- **Khó luôn nghĩ ≈ 1 s mỗi nước** (iterative deepening tới hết ngân sách 1,0 s, kể cả khi nước dễ thấy), trừ khi có nước thắng ngay hoặc phải chặn. Đúng plan §3.5, trong ngưỡng 1,5 s.
- **"Về nước cuối" giữ nguyên mức phóng**, có hiệu ứng cuộn 300 ms; **Ván mới đặt lại mức phóng về 1,0**. Spec không chốt; hợp lý.
- **Tiêu đề màn "Bàn vô hạn"** (màn 3×3 là "Bàn 3×3"), nút "Về nước cuối" là `OutlinedButton` đặt cạnh "Ván mới". Chi tiết trình bày.

Còn lại từ phase 1–3: `showComingSoon` chỉ còn cho Chơi online (màn chính và màn chọn bàn); gỡ ở phase 5. Bàn Vô hạn **đã được nối** cho cả đấu máy và 2 người cùng máy.

## 5. Kết luận

**converged (phase 4).** Mọi AC Must thuộc phase 4 có code và test, 465/465 test xanh, test khoá không bị sửa. Hai việc phase 3 để lại (dự phòng AI 3×3, mốc 1,5 s) và đo tương phản màn đấu máy đã xong. Điều kiện đi kèm:

1. T-415 (NFR-005 ≥ 50 fps, FR-007 AC6 ≤ 1,5 s trên máy ảo chuẩn) và T-416 (iOS) chờ Mac. Không chặn bước tiếp theo; nếu T-415 không đạt thì quay lại bước 8 với mục 3.
2. Spec lên v1.5 (mục 4 số 3): ghi mốc thời gian tính từ lúc tới lượt máy và ngoại lệ máy chờ khi hộp xác nhận mở. Mon (PO) duyệt 2026-12-10.

Bước tiếp theo: T-417 (tag **`v0.2`**, bàn vô hạn + AI vô hạn), rồi `P5-B7` (test phase 5, online).
