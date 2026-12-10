---
feature: 001-tic-tac-toe
phase: 3
iteration: 1
result: converged          # converged | gaps — trong phạm vi phase 3; chạy chế độ máy bay trên iOS/Android (T-307) còn chờ Mac, xem mục 3
date: 2026-12-10
spec_version: 1.4
commit: 57d053f (main, sau PR #15)
---

# Converge report: App Tic-tac-toe — phase 3, lần 1

> Báo cáo phase 1 và phase 2 lưu ở `archive/converge-report-phase1.md`, `archive/converge-report-phase2.md`.

**Phạm vi đối chiếu:** đúng các AC của phase 3 (đấu với máy trên bàn 3×3):
FR-006 AC1–AC6; FR-004 AC1, AC2, AC5 ở chế độ đấu máy; FR-012 AC1–AC5, AC9 ở chế độ đấu máy (quân của máy, âm thắng/thua/hòa theo bên người chơi);
NFR-002 (đấu máy không cần mạng), NFR-006 (AI tách khỏi giao diện).
Đối chiếu lại AC phase 1–2 bằng cùng bộ test (không đổi kết quả). Thêm một mục ngoài spec mà plan §8 đặt ra: AI lỗi hoặc quá 1,5 s thì dùng nước mức Trung bình (mục 4).
Phần thuộc phase sau ghi "phase N" ở mục 2, không tính là thiếu.

## 1. Kết quả test

- Tổng: **263** | Pass: **263** | Fail: **0**
  Nguồn: CI `ci` / job `analyze-and-test` trên `main` @ `57d053f`, chạy `flutter test --exclude-tags server,perf`
  ([run 48491782443](https://github.com/hains99gg/tic-tac-toe/actions/runs/48491782443)): "🎉 263 tests passed."; `flutter analyze`: "No issues found!".
  Cùng kết quả trên nhánh PR #15 ([run 48490689748](https://github.com/hains99gg/tic-tac-toe/actions/runs/48490689748)); `lock-tests` xanh ([run 48490689785](https://github.com/hains99gg/tic-tac-toe/actions/runs/48490689785)).
  263 = 99 test phase 1 + 75 test phase 2 + 89 test phase 3. Phase 3 không có test gắn tag `server`/`perf`, nên không có test nào bị loại khỏi lần chạy này.
- Test đã bị sửa so với bản khóa: **không**.
  - Test phase 3 khoá ở PR #14 (merge `eb91e26`). `git diff --stat eb91e26 57d053f -- test/ integration_test/` cho kết quả rỗng: PR #15 không đụng `test/`.
  - PR #14 chỉ **thêm** 5 file (1987 dòng thêm, 0 dòng xoá): `test/ai/ai_3x3_test.dart`, `test/local_play/vs_ai_3x3_test.dart`, `test/local_play/vs_ai_sound_test.dart`, `test/helpers/app_harness_p3.dart`, `test/helpers/ui_hooks_p3.dart`; không sửa file test phase 1–2 nào (`git diff --stat 4268038 eb91e26 -- test/`).
  - Ghi chú: CI trên `main` @ `eb91e26` (sau PR #14, trước PR #15) đỏ là đúng quy trình: test khoá trước, code chưa có.
- Kiểm tra độc lập của reviewer: chạy module `ai` + `game_core` bằng **Dart SDK 3.14.3 thuần, không có Flutter** (chép 2 module sang một package tạm), gọi AI qua `Isolate.run` đúng như `aiRunnerProvider`, với closure ngoài giữ một đối tượng không gửi được qua isolate (giống `ref`). Cả 3 mức trả nước hợp lệ; nước đầu của mức Khó trên bàn trống mất **13 ms** kể cả dựng isolate. Kết luận: đường Isolate thật chạy được (không âm thầm rơi vào nhánh dự phòng Trung bình), và module `ai` chạy được không cần app (NFR-006).
- Kiểm tra tay: Mon chơi đấu máy trên **Android Emulator** (2026-12-10). Chưa chạy chế độ máy bay trên iOS và Android (T-307, cần Mac).

## 2. Đối chiếu từng yêu cầu

Đường dẫn test tính từ `test/`. Code tính từ `lib/modules/`.

| Yêu cầu | Đã đáp ứng | Bằng chứng (file / test) | Ghi chú |
|---|---|---|---|
| FR-006 AC1 | [x] | `local_play/src/vs_ai_setup_screen.dart`: 2 nhóm `ChoiceChip` "Dễ / Trung bình / Khó" và "Đi trước (X) / Đi sau (O)", mặc định `Difficulty.medium`, `Mark.x`; `LocalGameConfig` mặc định cùng giá trị; `local_play/vs_ai_3x3_test.dart` → `test_FR_006_AC1_man_thiet_lap_co_3_muc_va_2_ben`, `…_mac_dinh_trung_binh_va_nguoi_di_truoc`, `…_moi_nhom_chi_1_lua_chon_duoc_chon`, `…_chon_…` (mỗi mức × mỗi bên), `…_nguoi_di_sau_thi_may_cam_X_di_truoc`, `…_nguoi_di_truoc_thi_may_khong_tu_di`, `…_bat_dau_mac_dinh_may_muc_trung_binh_nguoi_cam_X` | Chỉ bàn 3×3; đấu máy bàn vô hạn: phase 4 (vẫn báo "sẽ có ở bản sau") |
| FR-006 AC2 | [x] | `ai/src/classic_ai.dart` `_pick(empties)`; `ai/ai_3x3_test.dart` → `test_FR_006_AC2_de_ban_trong_moi_o_deu_duoc_chon_gan_deu`, `…_de_moi_the_co_moi_o_trong_deu_co_the_duoc_chon`, `…_de_khong_uu_tien_nuoc_thang_ngay`, `…_de_khong_uu_tien_chan` | |
| FR-006 AC3 | [x] | `_medium`: `_winningCells(…, 1)` → `_winningCells(…, 2)` → ngẫu nhiên; `test_FR_006_AC3_trung_binh_moi_the_co_dung_thu_tu_uu_tien`, `…_thang_duoc_va_phai_chan_thi_chon_thang`, `…_chan_dung_o_nguoi_sap_thang`, `…_khong_co_thang_hay_chan_thi_moi_o_trong_deu_co_the_duoc_chon`, `…_khi_may_cam_X_cung_dung_uu_tien`, `…_khac_kho_X_o_giua_may_co_the_di_canh` | |
| FR-006 AC4 | [x] | `_hard`: negamax đầy đủ có bộ nhớ `_memo`, chọn ngẫu nhiên trong các nước tốt nhất; `test_FR_006_AC4_du_lieu_duyet_du_4520_the_co_chua_ket_thuc`, `…_kho_moi_the_co_con_giu_duoc_hoa_thi_khong_di_nuoc_thua` (duyệt toàn bộ), `…_kho_may_di_truoc_X_khong_thua_seed_…`, `…_kho_may_di_sau_O_khong_thua_seed_…`, `…_kho_dau_voi_kho_luon_hoa`, `…_kho_khong_thua_truoc_de_va_trung_binh`, `…_trong_app_muc_kho_nguoi_…` | Nhánh dự phòng của plan §8 có thể cho máy đi nước Trung bình ở mức Khó, xem mục 4 (thực tế không xảy ra ở 3×3) |
| FR-006 AC5 | [x] | `local_play/src/local_game_controller.dart` `_scheduleAi`: trễ `300 + random.nextInt(501)` ms từ `aiRandomProvider`; `inputLocked = true` tới khi máy đặt quân; `test_FR_006_AC5_sau_nuoc_nguoi_may_di_trong_300_800ms_random_…`, `…_may_di_truoc_trong_300_800ms_tu_luc_bat_dau_random_…`, `…_dang_cho_may_cham_o_trong_khong_dat_quan`, `…_may_di_truoc_dang_cho_cham_o_khong_dat_quan`, `…_cham_lien_2_o_truoc_khi_may_di_chi_nhan_o_dau`, `…_moi_muc_moi_the_co_tinh_duoi_100ms`, `…_kho_ban_trong_lan_dau_tinh_duoi_300ms` | Thời gian tính cộng **sau** độ trễ (đúng contract §3), nên trường hợp xấu nhất là 800 ms + dựng isolate (≈ 10–50 ms). Người chơi không nhận ra; ghi ở mục 3 |
| FR-006 AC6 | [x] (test) | `ai` chỉ import `dart:math` và `game_core`; `local_play` không import `online`; `test_FR_006_AC6_NFR_002_khong_mang_van_dau_may_tron_van`, `test_NFR_002_local_play_va_ai_khong_phu_thuoc_online` | Chạy thật ở chế độ máy bay: T-307, chờ Mac |
| FR-004 AC1 (đấu máy) | [x] | `local_game_screen.dart` `statusText(…, humanMark:)` → "Bạn thắng" / "Máy thắng" / "Hòa"; đường thắng tô như phase 1; `test_FR_004_AC1_dau_may_nguoi_X_thang_hien_Ban_thang`, `…_nguoi_cam_O_thang_…`, `…_may_O_thang_hien_May_thang`, `…_may_cam_X_thang_…`, `…_hoa_hien_Hoa_khong_to_o_nao`, `…_hoa_may_di_nuoc_cuoi_hien_Hoa`, `…_dang_choi_chua_hien_ket_qua`, `…_van_xong_may_khong_di_them` | Online: phase 5 |
| FR-004 AC2 (đấu máy) | [x] | `newGame()` → `_startGame()` dùng lại `config` (mức, `humanMark`); máy đi trước thì hẹn nước đầu ngay; `test_FR_004_AC2_dau_may_van_moi_giu_muc_de_va_nguoi_di_truoc`, `…_giu_muc_kho_va_nguoi_di_sau`, `…_van_moi_choi_lai_den_het_van` | |
| FR-004 AC5 | [x] | `_gameToken` tăng ở `cancelPendingAi()` (Ván mới, rời ván có xác nhận, `PopScope` khi pop thẳng, `ref.onDispose`); `_runAi` bỏ kết quả mang token cũ; huỷ cả 2 hẹn giờ; `test_FR_004_AC5_dong_y_van_moi_luc_dang_cho_may_huy_nuoc_may`, `…_dong_y_van_moi_khi_AI_dang_tinh_ket_qua_ve_sau_bi_bo`, `…_dong_y_roi_van_luc_dang_cho_…`, `…_dong_y_roi_van_khi_AI_dang_tinh_…`, `…_huy_hop_xac_nhan_thi_may_van_di_tiep`, `…_may_di_truoc_bam_van_moi_khi_ban_trong_chi_con_1_nuoc_may` | |
| FR-012 AC1 (đấu máy) | [x] (phần đo được) | `_applyAiMove` gọi `_playMoveSound` cho quân của máy giống quân người; `local_play/vs_ai_sound_test.dart` → `test_FR_012_AC1_quan_cua_may_phat_place_dung_1_lan`, `…_may_di_truoc_quan_dau_phat_place`, `…_tat_am_thanh_thi_quan_may_khong_phat` | Cảm nhận âm: Mon đã chấp nhận ở phase 2. Trễ ≤ 100 ms trên máy thật: T-523 |
| FR-012 AC2 (đấu máy) | [x] | `tapCell` bỏ qua khi `inputLocked`, nhánh `Rejected` không phát âm; `test_FR_012_AC2_cham_o_may_vua_dat_khong_phat_am`, `…_cham_khi_van_da_xong_khong_phat_am`; cùng `FR_006_AC5_dang_cho_may_cham_o_trong_khong_dat_quan` | |
| FR-012 AC3 (đấu máy) | [x] (phần đo được) | `outcomeSound(mode: vsAi, mySide: humanMark)`; `test_FR_012_AC3_nguoi_X_thang_phat_place_roi_win`, `…_nguoi_O_thang_phat_place_roi_win` | Online: phase 5 |
| FR-012 AC4 (đấu máy) | [x] (phần đo được) | như trên, máy thắng → `lose`; `test_FR_012_AC4_AC9_may_X_thang_nuoc_cuoi_cua_may_place_roi_lose`, `…_may_O_thang_…` | Online (đầu hàng, rời, mất kết nối): phase 5 |
| FR-012 AC5 (đấu máy) | [x] (phần đo được) | `test_FR_012_AC5_hoa_nguoi_di_nuoc_cuoi_phat_place_roi_draw`, `…_AC9_hoa_may_di_nuoc_cuoi_phat_place_roi_draw` | |
| FR-012 AC9 (đấu máy) | [x] | Nước cuối (của người hay của máy) gọi `playSequence([place, outcome])` một lần; `test_FR_012_AC9_am_ket_qua_chi_phat_1_lan_sau_khi_van_xong` và 3 test `…_AC9_…` ở trên | Rủi ro `_lengths` ghi cứng khi thay file âm thanh: vẫn như phase 2 (mục 3) |
| FR-014 AC4 (màn mới phase 3) | [~] | Màn thiết lập đấu máy và dòng "Bạn: X · Máy: O" dùng `Theme`/`ColorScheme` chung với các màn đã đo ở phase 2, không có màu tự đặt | **Chưa có test đo tương phản** cho màn thiết lập đấu máy và màn ván đấu máy: `app/theme_contrast_test.dart` (khoá phase 2) chỉ đi đường 2 người cùng máy, còn bộ test phase 3 không thêm phần đo. Phase 2 đã ghi việc này cho `P3-B7`. Xem mục 3 |
| NFR-002 | [x] (test) | như FR-006 AC6 | T-307 chờ Mac |
| NFR-006 | [x] | `ai` là Dart thuần (chỉ `dart:math`, `game_core`); `ai/ai_3x3_test.dart` chạy bằng `test` thuần; reviewer chạy `ai` bằng Dart SDK không có Flutter (mục 1) | |
| NFR-008 | [x] (phase 3) | Mỗi AC phase 3 có ≥ 1 test tên chứa mã (bảng trên, 89 test); test khoá ở PR #14, không bị sửa (mục 1) | Trừ phần đo tương phản màn mới (FR-014 AC4, mục 3) |
| AC phase 1–2 (FR-001, 002, 004 AC3/AC4/AC6, 005, 012 – 015, NFR-001, 006, 009) | [x] | 99 + 75 test vẫn xanh trong 263; quay lại/Ván mới ở đấu máy dùng chung `PopScope(canPop: !inProgress)` và `_onNewGame` của phase 1–2 | Không đổi so với `archive/converge-report-phase2.md` |
| NFR-001 | [~] | Mon chạy đấu máy trên Android Emulator | iOS Simulator: T-111, T-208, T-307 chờ Mac |
| NFR-003 | [x] | Phase 3 không thêm dependency | |
| FR-003, FR-007 – FR-011, FR-015 AC3, NFR-004, NFR-005, NFR-007 | — | phase 4–5 | Ngoài phạm vi phase 3 |

## 3. Phần còn thiếu (input cho lần chạy bước 8 tiếp theo)

Không có AC nào của phase 3 bị thiếu code hoặc test đỏ. Còn lại, đều không chặn tag `v0.1`:

- [ ] **T-307 (chờ Mac):** chế độ máy bay trên iOS Simulator và Android Emulator, chơi đủ đấu máy và 2 người cùng máy trên 3×3, có âm thanh, sáng/tối (FR-006 AC6, NFR-002, NFR-001). Gộp với T-111, T-208.
- [ ] **Đo tương phản màn mới (FR-014 AC4):** thêm test đo chữ ở màn thiết lập đấu máy (cả nhóm chip đang chọn và không chọn) và màn ván đấu máy (dòng "Bạn: X · Máy: O", "Bạn thắng" / "Máy thắng"), sáng và tối. Test phase 2–3 đã khoá nên viết ở file test mới trong `P4-B7`, dùng lại `lowContrastTexts` của `app/theme_contrast_test.dart`. Rủi ro thấp vì màn chỉ dùng màu của theme.
- [ ] **Nên làm khi động lại controller ở phase 4:**
  - Nhánh dự phòng (mục 4): ở bàn 3×3, khi Isolate lỗi thì tính lại **đúng mức đã chọn** ngay trên isolate chính (3×3 tính tức thì) thay vì dùng mức Trung bình. Như vậy kể cả khi lỗi, mức Khó vẫn không thua (FR-006 AC4) và mức Dễ vẫn ngẫu nhiên (AC2). Giữ dự phòng Trung bình cho bàn vô hạn.
  - Hẹn giờ 1,5 s (`kAiTimeout`) đang bắt đầu **sau** độ trễ 0,3–0,8 s. Ở 3×3 không sao (tính ≈ 13 ms). Ở bàn vô hạn, máy có thể mất tới 0,8 + 1,5 = 2,3 s, quá ngưỡng ≤ 1,5 s của FR-007 AC6 nếu độ trễ cũng áp dụng cho bàn vô hạn. Plan phase 4 cần chốt: FR-007 có dùng độ trễ của FR-006 AC5 không, và 1,5 s tính từ lúc nào. Nếu cần, có thể bắt đầu tính nước ngay khi đến lượt máy và đặt quân lúc `max(trễ, tính xong)`, cách này cũng bỏ được phần vượt 800 ms nhỏ ở FR-006 AC5.
- [ ] **Từ phase 2, chưa làm:** chú thích "Lý do ván kết thúc bằng thắng thua." trong `game_core/src/types.dart` vẫn nằm trên `GameMode` (phase 3 không động tới `game_core`). Sửa kèm task đầu tiên của phase 4 động tới `game_core`.
- [ ] **Từ phase 2, theo dõi tiếp:** khi thay file âm thanh, sửa `AudioSoundPlayer._lengths` cùng lúc (FR-012 AC9).

## 4. Phần làm thêm hoặc làm khác ngoài spec / plan

> Code không gắn với yêu cầu nào trong spec. Cần gỡ hoặc đưa người duyệt quyết định.

- **Dự phòng khi AI lỗi hoặc quá 1,5 s → nước mức Trung bình** (`kAiTimeout`, `_fallbackMove` trong `local_game_controller.dart`). Có trong plan §8.2, **không có trong spec**, và **không có test** (bộ test khoá không bắn lỗi hay làm AI chậm).
  - So với spec: spec không nói máy làm gì khi tính lỗi, nên đây không trái AC nào ở đường bình thường. Ở đường lỗi, mức Khó có thể đi nước Trung bình rồi thua (trái tinh thần FR-006 AC4), mức Dễ thì mạnh hơn mong đợi (AC2).
  - Thực tế ở 3×3: AI Khó tính xong ≈ 13 ms kể cả dựng isolate (mục 1), xa ngưỡng 1,5 s; đường Isolate thật chạy được. Nên nhánh này gần như không bao giờ chạy, và nếu chạy thì tốt hơn để ván bị kẹt.
  - Đề xuất: **giữ**, không cần sửa spec. Chỉnh nhỏ cho 3×3 như mục 3. Không cần quyết định của PO.
- **Dòng "Bạn: X · Máy: O"** dưới dòng trạng thái ở màn ván đấu máy. Spec không đòi (FR-005 AC1 chỉ áp dụng cho 2 người cùng máy), nhưng giúp người chơi biết mình cầm quân nào khi chọn đi sau. Chi tiết trình bày, không cần gỡ.
- **Lúc đang chơi, màn đấu máy hiện "Lượt X" / "Lượt O"** như 2 người cùng máy, không có chữ "Máy đang nghĩ". Spec không chốt; hợp lý.
- **`Difficulty` khai báo ở `ai`** (`local_play` export lại), trong khi `data-model.md` §1.3 xếp nó dưới `local_play`. Đúng quy ước của `test/helpers/ui_hooks_p3.dart` (`ai` không được phụ thuộc `local_play`, plan §3.1). **Đã đồng bộ `data-model.md` §1.3 trong PR converge này.**
- Tiêu đề màn "Thiết lập ván với máy", nhãn nhóm "Mức", "Bên đi trước": spec không chốt chữ, hợp lý.

Còn lại từ phase 1–2: `showComingSoon` cho bàn Vô hạn (cả đấu máy và 2 người) và Chơi online; gỡ ở phase 4–5. Nút "Đấu với máy" trên màn chính **đã được nối** (phase 3).

## 5. Kết luận

**converged (phase 3).** Mọi AC Must thuộc phase 3 có code và test, 263/263 test xanh, test khoá không bị sửa. Không có thay đổi nào cần sửa spec. Điều kiện đi kèm, không chặn tag `v0.1`:

1. T-307 (chế độ máy bay iOS/Android) chờ Mac, gộp với T-111, T-208.
2. Test đo tương phản cho màn thiết lập đấu máy và màn ván đấu máy viết ở `P4-B7`.
3. Nhánh dự phòng AI và hẹn giờ 1,5 s chỉnh khi làm controller bàn vô hạn ở phase 4 (mục 3).

Bước tiếp theo: T-308 (tag **`v0.1`**, offline 3×3 có âm thanh và sáng/tối), rồi `P4-B7` (test phase 4, bàn vô hạn).
