---
feature: 001-tic-tac-toe
phase: 1
iteration: 1
result: converged          # converged | gaps — trong phạm vi phase 1; NFR-001 phần chạy trên iOS Simulator chờ Mac (mục 3)
date: 2026-12-10
spec_version: 1.3
commit: 197499c (main, sau PR #9)
---

# Converge report: App Tic-tac-toe — phase 1, lần 1

**Phạm vi đối chiếu:** đúng các AC của phase 1 (luật 3×3, màn chính, 2 người cùng máy):
FR-001 AC1, AC2 (có đủ lựa chọn 3×3 / Vô hạn, vào được ván 3×3), AC3 (phần offline);
FR-002 AC1–AC6; FR-004 AC1 (2 người cùng máy), AC2–AC4, AC6; FR-005 AC1–AC2;
NFR-001 (minSdk 26, iOS 15), NFR-002 (phần 2 người cùng máy), NFR-006, NFR-009.
Phần còn lại của các FR/NFR này thuộc phase sau, ghi ở mục 2 là "phase N" để không bị tính là thiếu.

## 1. Kết quả test

- Tổng: **99** | Pass: **99** | Fail: **0**
  Nguồn: CI `ci` / job `analyze-and-test` trên `main` @ `197499c`, chạy `flutter test --exclude-tags server,perf`
  ([run 48463097974](https://github.com/hains99gg/tic-tac-toe/actions/runs/48463097974)): "🎉 99 tests passed."; `flutter analyze`: "No issues found!".
- Test đã bị sửa so với bản khóa: **không**.
  `git diff --stat 8590562 197499c -- test/ integration_test/` (8590562 = merge PR #7, test phase 1 khoá) cho kết quả rỗng.
  PR #9 chỉ sửa `lib/`, `ios/Runner/Info.plist`, `specs/001-tic-tac-toe/tasks.md`.
- Kiểm tra tay: Mon chạy app trên **Android Emulator** và chấp nhận các tính năng phase 1 (2026-12-10).
  Chưa chạy trên iOS Simulator (cần Mac, xem mục 3).

## 2. Đối chiếu từng yêu cầu

Đường dẫn test tính từ `test/`. Code tính từ `lib/`.

| Yêu cầu | Đã đáp ứng | Bằng chứng (file / test) | Ghi chú |
|---|---|---|---|
| FR-001 AC1 | [x] | `modules/local_play/src/home_screen.dart`; `local_play/home_screen_test.dart` → `test_FR_001_AC1_man_chinh_co_3_che_do_va_nut_cai_dat` | Nút Cài đặt mở màn tạm, làm thật ở phase 2 (FR-015) |
| FR-001 AC2 | [x] (phần phase 1) | `local_play/src/board_type_screen.dart`; `test_FR_001_AC2_dau_voi_may_hien_lua_chon_3x3_va_vo_han`, `test_FR_001_AC2_chon_3x3_vao_van_co_dung_9_o` | Vào ván Vô hạn: phase 4. Đấu máy: phase 3. Tạo/Vào phòng: phase 5. Hiện tại bấm các lựa chọn này báo "Chế độ này sẽ có ở bản sau" (mục 4) |
| FR-001 AC3 | [x] (phần offline) | `local_play/src/local_game_screen.dart` (`PopScope` + `confirm_dialog.dart`); `test_FR_001_AC3_quay_lai_trong_van_hoi_xac_nhan`, `…_huy_thi_o_lai_van_khong_doi_gi`, `…_dong_y_thi_ve_man_hinh_chinh`, `…_dong_y_roi_vao_lai_la_van_moi` | Vuốt quay lại trên iOS chưa thử (T-111, Mac). Chưa hỏi khi ván đã kết thúc hoặc bàn trống: xem G2 mục 3.1. Phần online: phase 5 |
| FR-002 AC1 | [x] | `modules/game_core/src/game_state.dart` (`GameState.initial`); `game_core/game_core_3x3_test.dart` → nhóm "FR-002 AC1"; `local_play/two_player_3x3_test.dart` → `test_FR_002_AC1_van_moi_ban_trong_luot_X`, `…_quan_dau_tien_la_X` | |
| FR-002 AC2 | [x] (trừ âm thanh) | `GameState.play` trả `Rejected(occupied)`; `LocalGameController.tapCell` bỏ qua; `test_FR_002_AC2_o_cua_doi_thu_bi_tu_choi_occupied`, `…_o_cua_chinh_minh…`, `…_bi_tu_choi_thi_khong_doi_gi`, `test_FR_002_AC2_cham_o_da_co_quan_khong_doi_gi` | "Không phát âm thanh": phase 2 chưa có âm thanh nên đúng một cách hiển nhiên; test thật ở P2-B7 (FR-012 AC2) |
| FR-002 AC3 | [x] | `game_core/src/rules.dart` (`findWinLine` 4 hướng); 8 test `test_FR_002_AC3_duong_thang_<i>_findWinLine`, fixture `win_cases.json` phần 3×3, `test_FR_002_AC3_ca_8_duong_thang_tren_man_van` | |
| FR-002 AC4 | [x] | `GameState.play` (đủ 9 ô, không có đường → `Draw`); `test_FR_002_AC4_du_9_o_khong_ai_thang_la_hoa` (core + màn ván), `…_8_o_chua_ai_thang_van_dang_choi`, `test_FR_002_AC3_thang_o_nuoc_thu_9_la_thang_khong_phai_hoa` | |
| FR-002 AC5 | [x] | `Rejected(gameOver)` được kiểm tra trước; `test_FR_002_AC5_sau_khi_thang_o_trong_bi_tu_choi_gameOver`, `…_sau_khi_hoa…`, `…_bi_tu_choi_thi_ket_qua_va_ban_giu_nguyen`, `…_sau_khi_thang_cham_o_trong_khong_dat_duoc` | |
| FR-002 AC6 | [x] | `GameState` bất biến, không có API đi lại; màn ván không có nút đi lại; `test_FR_002_AC6_GameState_khong_co_api_di_lai`, `…_play_khong_sua_state_goc`, `…_cells_va_moves_khong_sua_duoc_tu_ngoai`, `…_man_van_khong_co_nut_di_lai`, `…_nhan_giu_hoac_cham_lai_khong_go_quan` | Các chế độ khác kiểm tra lại ở phase 3–5 |
| FR-004 AC1 | [x] (2 người cùng máy, 3×3) | `LocalGameScreen.statusText`; `board_ui/src/board_3x3.dart` tô `winLine`; `test_FR_004_AC1_X_thang_hien_X_thang_va_to_duong_thang`, `…_O_thang…`, `…_hoa_hien_Hoa_khong_to_o_nao`, `…_duong_thang_3x3_dung_3_o`, `…_hoa_khong_co_duong_thang` | Đấu máy: phase 3. Bàn vô hạn: phase 4. Online: phase 5 |
| FR-004 AC2 | [x] (2 người cùng máy, 3×3) | `LocalGameController.newGame`; `test_FR_004_AC2_van_moi_xoa_ban_luot_X_khong_hoi_xac_nhan`, `…_van_moi_cung_che_do_cung_loai_ban` | Giữ mức khó/bên đi trước: phase 3 |
| FR-004 AC3 | [x] | `LocalGameScreen._onNewGame` (hỏi khi `inProgress`); `test_FR_004_AC3_van_moi_giua_chung_hoi_xac_nhan`, `…_huy_thi_ban_giu_nguyen`, `…_dong_y_thi_xoa_ban_luot_X` | Bàn trống không hỏi: xem G1 mục 3.1 |
| FR-004 AC4 | [x] | Không có bộ đếm/lịch sử trong `LocalGameView`; `test_FR_004_AC4_khong_dem_ti_so_khong_giu_ket_qua_van_cu` | |
| FR-004 AC5 | — | phase 3 | Chỉ áp dụng khi máy đang tính nước |
| FR-004 AC6 | [x] | `localGameControllerProvider` là `autoDispose`, state chỉ trong bộ nhớ; `test_FR_004_AC6_mo_lai_app_vao_man_chinh_van_cu_mat`, `…_choi_offline_khong_luu_gi_ngoai_cai_dat` | Đấu máy: kiểm tra lại ở phase 3 |
| FR-005 AC1 | [x] | `statusText` hiện "Lượt X"/"Lượt O"; `test_FR_005_AC1_luon_hien_luot_X_hay_O_sau_moi_nuoc` | |
| FR-005 AC2 | [x] | Không có code mạng ngoài `modules/online/` (grep `supabase`/`http` trong `lib/` chỉ thấy chú thích); `test_FR_005_AC2_khong_mang_van_choi_tron_van` | |
| NFR-001 | [~] | `android/app/build.gradle.kts` `minSdk = 26`; `ios/Runner.xcodeproj/project.pbxproj` `IPHONEOS_DEPLOYMENT_TARGET = 15.0`; `app/platform_config_test.dart` → `test_NFR_001_android_minSdk_26`, `test_NFR_001_ios_deployment_target_15`; Mon chạy trên Android Emulator | **Chạy trên iOS Simulator chưa làm** (T-111, cần Mac). Không chặn phase 1 theo quyết định của Mon, xem mục 3 |
| NFR-002 | [x] (2 người cùng máy) | như FR-005 AC2 | Đấu máy: phase 3 |
| NFR-006 | [x] | `modules/game_core/` chỉ import Dart thuần; `test_NFR_006_game_core_chay_khong_can_Flutter_binding`, `test_NFR_006_game_core_khong_import_flutter_hay_module_khac` | Phần AI: phase 3 |
| NFR-008 | [x] (phase 1) | Mỗi AC phase 1 có ≥ 1 test tên chứa mã (bảng trên); test khoá ở PR #7, không bị sửa (mục 1) | Kiểm tra tay âm thanh: phase 2/5 |
| NFR-009 | [x] | `main.dart` gọi `setPreferredOrientations([portraitUp])`; `AndroidManifest.xml` `screenOrientation="portrait"`; `Info.plist` chỉ portrait iPhone + iPad, `UIRequiresFullScreen`; `app/orientation_test.dart`, `app/platform_config_test.dart` (6 test `test_NFR_009_…`) | Chưa thấy chạy thật trên iPad/iOS Simulator (T-111) |
| FR-003, FR-006 – FR-015, NFR-003 – NFR-005, NFR-007 | — | phase 2–5 | Ngoài phạm vi phase 1 |

## 3. Phần còn thiếu (input cho lần chạy bước 8 tiếp theo)

Không có AC nào của phase 1 bị thiếu code hoặc test đỏ. Còn lại:

- [ ] **NFR-001, FR-001 AC3 (iOS):** chạy toàn bộ test và app trên iOS Simulator; kiểm tra safe area và vuốt quay lại với `PopScope` (task T-111). **Chờ Mac**, không chặn phase 1: Mon đã chọn coi T-008/T-009 là xong để đi tiếp trên Windows. Làm khi có Mac, ghi kết quả vào lần converge sau (hoặc P3-B9, mốc v0.1).

### 3.1 Hai chỗ spec chưa nói (đã quyết ở bước 8, Đề xuất 4 trong `tasks.md`)

Test phase 1 không kiểm tra hai trường hợp này. Code chọn cách đơn giản nhất, Mon đã dùng thử trên Android Emulator và chấp nhận:

- **G1 — "Ván mới" khi bàn còn trống:** không hỏi xác nhận (không có gì để mất). Chỉ hỏi khi ván đang dở = đã có ít nhất 1 nước và chưa kết thúc (`LocalGameView.inProgress`).
- **G2 — Quay lại khi ván đã kết thúc hoặc bàn còn trống:** về màn chính luôn, không hỏi. Chỉ hỏi khi ván đang dở (`PopScope(canPop: !view.inProgress)`).

**✓ Mon (PO) chọn ghi vào spec v1.4 (2026-12-10), đã sửa trong cùng PR.** Đề xuất ban đầu: chỉ làm rõ chữ, không đổi thiết kế, không thêm AC mới:

- §1.1 Thuật ngữ thêm: *Ván đang dở = ván đã có ít nhất 1 quân trên bàn và chưa kết thúc.*
- FR-001 AC3: "Given **ván đang dở**, When bấm quay lại, Then hỏi xác nhận…; Given bàn còn trống hoặc ván đã kết thúc, When bấm quay lại, Then về màn trước ngay, không hỏi." (phần offline; online giữ như cũ vì FR-010 quyết định riêng.)
- FR-004 AC3: "Given **ván đang dở** (offline), When bấm Ván mới, Then hỏi xác nhận…; Given bàn còn trống, When bấm Ván mới, Then không hỏi, bàn vẫn trống."
- Nếu duyệt: thêm 3 test cho G1, G2 ở `P2-B7` (bước 7 phase 2), vì test phase 1 đã khoá.

## 4. Phần làm thêm ngoài spec

> Code không gắn với yêu cầu nào trong spec. Cần gỡ hoặc đưa người duyệt quyết định.

- `home_screen.dart` `showComingSoon`: SnackBar "Chế độ này sẽ có ở bản sau" khi bấm Chơi online, Đấu với máy → chọn bàn, hoặc Vô hạn. Chỗ giữ tạm giữa các phase; **phải gỡ dần** khi nối phase 3 (đấu máy), phase 4 (Vô hạn), phase 5 (online). Đề xuất: P5-B9 (converge toàn app) kiểm tra không còn lời gọi `showComingSoon`.
- `settings/src/settings_screen.dart`: màn Cài đặt tạm "Phần cài đặt sẽ có ở bản sau". Thay bằng màn thật ở phase 2 (FR-015).
- `app.dart` `ThemeData(colorSchemeSeed: Colors.indigo)`, `title: 'Tic-tac-toe'`, chữ tiêu đề "Bàn 3×3", "Chọn loại bàn", chữ hộp xác nhận ("Rời ván?", "Ván đang chơi sẽ không được lưu.", "Ván đang chơi sẽ bị huỷ. Bắt đầu ván mới?", nút "Huỷ"/"Đồng ý"): spec không chốt chữ, đây là chi tiết trình bày hợp lý, không cần gỡ. Theme thật làm ở phase 2 (FR-014).
- `models.dart` có sẵn `GameMode.vsAi/online`, `Difficulty`, `LocalGameView.inputLocked/aiThinking`: khung theo data-model §1.3 cho phase 3, chưa dùng. Không ảnh hưởng hành vi.

Không thấy chức năng nào ngoài spec mà người chơi dùng được (không undo, không đếm tỉ số, không lưu ván).

## 5. Ghi chú môi trường

- **Android Emulator hiện màn trắng với chế độ đồ hoạ mặc định.** Chạy được khi chọn Graphics = **ANGLE** (Android Studio → Device Manager → Edit AVD → Show Advanced Settings → Emulated Performance → Graphics; hoặc chạy `emulator -avd <tên> -gpu angle_indirect`). Không phải lỗi code; nên ghi vào README ở T-522 và dùng cùng cài đặt cho **máy ảo chuẩn** (NFR-005) trên Mac nếu gặp lại.

## 6. Kết luận

**converged (phase 1).** Mọi AC Must thuộc phase 1 có code và test, 99/99 test xanh, test khoá không bị sửa. Hai điều kiện đi kèm, không chặn sang phase 2:

1. T-111 (iOS Simulator) chờ Mac, đối chiếu lại ở lần converge sau.
2. G1, G2: đã đưa vào spec v1.4 (mục 3.1); test viết ở `P2-B7`.

Bước tiếp theo: `P2-B7` (test phase 2).
