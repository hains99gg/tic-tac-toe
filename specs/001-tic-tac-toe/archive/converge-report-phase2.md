---
feature: 001-tic-tac-toe
phase: 2
iteration: 1
result: converged          # converged | gaps — trong phạm vi phase 2; phần chạy trên iOS (T-208) còn chờ Mac, xem mục 3
date: 2026-12-10
spec_version: 1.4
commit: b62ba6a (main, sau PR #12)
---

# Converge report: App Tic-tac-toe — phase 2, lần 1

> Báo cáo phase 1 lưu ở `archive/converge-report-phase1.md`. Báo cáo này (phase 2) chuyển vào `archive/` khi converge phase 3.

**Phạm vi đối chiếu:** đúng các AC của phase 2 (cài đặt, giao diện sáng/tối, âm thanh):
FR-012 AC1–AC9 (phần chung và 2 người cùng máy; `outcomeSound` thuần cho mọi chế độ);
FR-013 AC1–AC3; FR-014 AC1–AC4 (trừ bàn vô hạn và màn online); FR-015 AC1, AC2 (từ màn chính và ván offline);
phần mới của spec v1.4: FR-001 AC3 (quay lại khi bàn trống hoặc ván đã kết thúc), FR-004 AC3 (Ván mới khi bàn trống).
Các AC phase 1 được chạy lại cùng bộ test (không đổi kết quả). Phần thuộc phase sau ghi "phase N" ở mục 2, không tính là thiếu.

## 1. Kết quả test

- Tổng: **174** | Pass: **174** | Fail: **0**
  Nguồn: CI `ci` / job `analyze-and-test` trên `main` @ `b62ba6a`, chạy `flutter test --exclude-tags server,perf`
  ([run 48472196538](https://github.com/hains99gg/tic-tac-toe/actions/runs/48472196538)): "🎉 174 tests passed."; `flutter analyze`: "No issues found!".
  Cùng kết quả trên nhánh PR #12 ([run 48468832264](https://github.com/hains99gg/tic-tac-toe/actions/runs/48468832264)); `lock-tests` xanh.
  174 = 99 test phase 1 + 75 test phase 2.
- Test đã bị sửa so với bản khóa: **không**.
  - Test phase 2 khoá ở PR #11 (merge `b15ecb8`). `git diff --stat b15ecb8 b62ba6a -- test/ integration_test/` cho kết quả rỗng: PR #12 không đụng `test/`.
  - PR #11 chỉ **thêm** 9 file (1656 dòng thêm, 0 dòng xoá), không sửa file test phase 1 nào (`git diff --stat 4598346 b15ecb8 -- test/`).
- Kiểm tra tay: Mon chạy app phase 2 trên **Android Emulator** (2026-12-10). Chưa chạy trên iOS (T-208, cần Mac).
- Nghe tay (NFR-008): **Mon nghe 4 âm thanh và chấp nhận** ("Tôi thấy âm thanh đã ổn rồi", 2026-12-10). Phần cảm nhận của FR-012 AC1, AC3, AC4, AC5 coi là đạt. Còn chờ máy thật: trễ ≤ 100 ms (AC1) và nút im lặng iPhone (AC6), xem mục 3.

## 2. Đối chiếu từng yêu cầu

Đường dẫn test tính từ `test/`. Code tính từ `lib/`.

| Yêu cầu | Đã đáp ứng | Bằng chứng (file / test) | Ghi chú |
|---|---|---|---|
| FR-012 AC1 | [x] (2 người cùng máy; phần đo được) | `local_play/src/local_game_controller.dart` `_playMoveSound` chỉ gọi khi `Accepted`; `sound/src/audio_sound_player.dart` (`AudioPool` lowLatency, nạp sẵn ở `main.dart` `warmUp()`); `local_play/two_player_sound_test.dart` → `test_FR_012_AC1_moi_quan_dat_thanh_cong_phat_place_dung_1_lan`, `…_cham_dup_nhanh_vao_o_trong_chi_1_place`, `…_khong_phat_am_khi_dieu_huong_va_van_moi` | Kiểm tra tay tiếng gỗ: Mon chấp nhận (mục 1); trễ ≤ 100 ms trên máy thật: mục 3. Quân của máy: phase 3; của đối thủ online: phase 5 |
| FR-012 AC2 | [x] | `tapCell` nhánh `Rejected` không gọi âm; `test_FR_012_AC2_cham_o_da_co_quan_khong_phat_am`, `…_van_da_ket_thuc_cham_o_trong_khong_phat_am`, `…_sau_khi_hoa_cham_lai_o_khong_phat_am` | Đóng phần "không phát âm" để ngỏ ở FR-002 AC2 của phase 1 |
| FR-012 AC3 | [x] (phần đo được) | `sound/src/sound_effect.dart` `outcomeSound`; `assets/sounds/win.wav` 1,5 s; `sound/outcome_sound_test.dart` (6 test `test_FR_012_AC3_…` cho 2 người, đấu máy, online kể cả đối thủ đầu hàng/rời); `sound/sound_assets_test.dart` → `test_FR_012_AC3_file_win_dai_1_den_2_giay`, `…_du_4_file_wav_PCM`, `…_file_duoc_khai_bao_trong_pubspec_assets`; `test_FR_012_AC3_2_nguoi_O_thang_cung_phat_win` | `outcomeSound` đã đúng cho mọi chế độ; nối vào đấu máy: phase 3, online: phase 5. Kiểm tra tay "vui vẻ": Mon chấp nhận (mục 1) |
| FR-012 AC4 | [x] (phần đo được) | `outcomeSound` trả `lose` khi `winner != mySide`; `lose.wav` 1,6 s; `test_FR_012_AC4_dau_may_may_thang_phat_lose`, `…_online_doi_thu_thang_phat_lose`, `…_online_minh_dau_hang_hoac_tu_roi_phat_lose`, `…_2_nguoi_cung_may_khong_bao_gio_phat_lose`, `…_file_lose_dai_1_den_2_giay`, `…_file_lose_khac_file_win` | Không phát âm khi bị tính rời do mất kết nối: phase 5 (controller online). Kiểm tra tay "buồn": Mon chấp nhận (mục 1) |
| FR-012 AC5 | [x] (phần đo được) | `outcomeSound` → `draw` ở mọi chế độ; `draw.wav` 1,0 s; `test_FR_012_AC5_hoa_phat_draw_o_moi_che_do_va_moi_ben`, `…_am_hoa_khac_am_thang_va_thua`, `…_file_draw_dai_0_8_den_1_2_giay`, `…_file_draw_khac_file_win_va_lose`, `…_hoa_phat_place_roi_draw` | Kiểm tra tay "trung tính": Mon chấp nhận (mục 1) |
| FR-012 AC6 | [x] (phần đo được) | `audioContextForPlatform()`: iOS `ambient`, Android `isSpeakerphoneOn: false`, `audioFocus: none`; `test_FR_012_AC6_ios_dung_category_ambient`, `test_FR_012_AC6_android_khong_ep_phat_qua_loa_ngoai` | Nút im lặng trên iPhone thật: kiểm tra tay (T-208/T-523), mục 3 |
| FR-012 AC7 | [x] | Không có `HapticFeedback`/vibrate trong `lib/` (grep rỗng); `test_FR_012_AC7_ca_van_khong_goi_rung`, `…_cai_dat_khong_co_lua_chon_rung` | |
| FR-012 AC8 | [x] | `assets/sounds/CREDITS.md` ghi nguồn + CC0 1.0 cho từng file; `test_FR_012_AC8_co_CREDITS_ghi_nguon_va_CC0_cho_tung_file` | File tự tổng hợp bằng `tool/generate_sounds.py` thay vì Kenney/Freesound (mục 4). Spec chỉ đòi CC0 hoặc tương đương và ghi nguồn: đạt |
| FR-012 AC9 | [x] (2 người cùng máy) | Nước kết thúc ván gọi `playSequence([place, outcome])` một lần; `AudioSoundPlayer.playSequence` chờ độ dài file + 50 ms giữa 2 âm; `test_FR_012_AC9_X_thang_place_roi_win_trong_1_chuoi`, `…_thang_o_nuoc_thu_9_phat_win_khong_phat_draw`, `…_van_moi_sau_khi_thang_am_lai_tu_dau` | Nước cuối của máy: phase 3; online: phase 5. Độ dài chờ đang ghi cứng, xem mục 3 (rủi ro khi thay file) |
| FR-013 AC1 | [x] | `AppSettings.soundOn = true`; `sound/src/sound_providers.dart` `_GatedSoundPlayer` đọc công tắc mỗi lần phát, chặn cả `play` lẫn `playSequence`; `settings/settings_screen_test.dart` → `test_FR_013_AC1_cong_tac_mac_dinh_bat`, `…_tat_thi_ca_place_va_am_ket_qua_deu_im`; `two_player_sound_test.dart` → `test_FR_013_AC1_mac_dinh_am_thanh_bat_khi_chua_co_cai_dat`, `…_gia_tri_luu_sai_kieu_thi_dung_mac_dinh_bat` | |
| FR-013 AC2 | [x] | `SettingsController.setSoundOn` đổi state ngay; `test_FR_013_AC2_tat_giua_van_nuoc_tiep_theo_khong_co_am`, `…_bat_lai_giua_van_nuoc_tiep_theo_co_am`, `…_gat_nhieu_lan_lien_tiep_trang_thai_cuoi_thang` | |
| FR-013 AC3 | [x] | `settings/src/settings_repository.dart` khoá `settings.sound_on`; `test_FR_013_AC3_tat_roi_mo_lai_app_van_tat`, `…_bat_lai_roi_mo_lai_app_van_bat`, `…_chi_luu_dung_khoa_settings` | |
| FR-014 AC1 | [x] | `ThemePreference { system, light, dark }`, mặc định `system`; `SegmentedButton` 3 lựa chọn ở `settings_screen.dart`; `test_FR_014_AC1_mac_dinh_theo_he_thong_sang`, `…_toi`, `…_gia_tri_luu_la_thi_dung_theo_he_thong`, `…_gia_tri_luu_sai_kieu_thi_dung_theo_he_thong` | |
| FR-014 AC2 | [x] (Android, test) | `app/app.dart` `themeMode: ThemeMode.system` khi `system`; `test_FR_014_AC2_doi_he_thong_sang_toi_app_doi_theo_ngay`, `…_chon_lai_Theo_he_thong_sau_khi_chon_Toi` | Đổi theo hệ thống trên iOS khi app đang mở: T-208, chờ Mac |
| FR-014 AC3 | [x] | `themeModeOf` ép `light`/`dark`; lưu khoá `settings.theme`; `test_FR_014_AC3_chon_Sang_khi_he_thong_toi`, `…_chon_Toi_khi_he_thong_sang`, `…_chon_Sang_mo_lai_app_van_sang`, `…_chon_Toi_mo_lai_app_van_toi` | |
| FR-014 AC4 | [x] (màn phase 1–2) | `app/theme.dart` `ColorScheme.fromSeed` (indigo) sáng/tối; `app/theme_contrast_test.dart` đo chữ đang hiện trên màn chính, chọn bàn, màn ván, hộp xác nhận, Cài đặt: `test_FR_014_AC4_che_do_sang_moi_man_tuong_phan_tu_4_5`, `…_che_do_toi_…`, `…_quan_X_O_khac_mau_nen_o_ca_2_che_do`, `…_ham_do_tuong_phan_dung_chuan_WCAG` | Bàn vô hạn: phase 4. Màn online: phase 5. Màn mới của phase 3 (chọn mức, bên đi trước) cần đo lại ở `P3-B7` |
| FR-015 AC1 | [x] | `settings_screen.dart` có 3 mục Âm thanh, Giao diện, Tên hiển thị; tên lưu khoá `settings.display_name`; `test_FR_015_AC1_co_am_thanh_giao_dien_ten_hien_thi`, `…_ten_hien_thi_luu_va_con_sau_khi_mo_lai_app`, `…_ten_da_luu_hien_san_trong_o_nhap` | Ô **Tên hiển thị** đúng spec (FR-015 AC1 ghi rõ "Tên hiển thị online (FR-008 AC5)"), không phải phần làm thêm. Kiểm tra tên rỗng/> 20 ký tự (FR-008 AC8): phase 5, T-513 |
| FR-015 AC2 | [x] (màn chính, ván offline) | `openSettings` dùng `Navigator.push`; nút Cài đặt ở `home_screen.dart` và AppBar `local_game_screen.dart` (callback từ `app`); `test_FR_015_AC2_mo_tu_man_chinh_quay_lai_ve_man_chinh`, `…_mo_tu_van_dang_do_khong_mat_van`, `…_mo_tu_van_da_ket_thuc_giu_ket_qua`, `…_doi_giao_dien_trong_luc_choi_khong_mat_van` | Online (không tính là rời phòng): phase 5 |
| FR-015 AC3 | — | phase 5 | Chỉ áp dụng khi đang trong phòng online |
| FR-001 AC3 (v1.4) | [x] (offline) | `PopScope(canPop: !view.inProgress)`; `local_play/unfinished_game_test.dart` → `test_FR_001_AC3_ban_trong_quay_lai_ve_man_chinh_khong_hoi`, `…_da_thang_…`, `…_hoa_…`, `…_thang_roi_quay_lai_vao_lai_la_van_moi`, `…_van_moi_sau_khi_thang_roi_quay_lai_khong_hoi` | G2 của converge phase 1 đã có test. Vuốt quay lại trên iOS: T-111 |
| FR-004 AC3 (v1.4) | [x] | `_onNewGame` chỉ hỏi khi `inProgress`; `test_FR_004_AC3_ban_trong_bam_van_moi_khong_hoi`, `…_ban_trong_bam_van_moi_roi_choi_binh_thuong`, `…_co_1_quan_la_van_dang_do_van_hoi`, `…_vua_dong_y_van_moi_bam_tiep_khong_hoi_lai` | G1 của converge phase 1 đã có test |
| AC phase 1 (FR-001, 002, 004, 005, NFR-001, 006, 009) | [x] | 99 test phase 1 vẫn xanh trong 174 | Không đổi so với `archive/converge-report-phase1.md` |
| NFR-001 | [~] | như phase 1; Mon chạy phase 2 trên Android Emulator | iOS Simulator: T-111, T-208 chờ Mac |
| NFR-003 | [x] (phase 2) | Chỉ thêm `shared_preferences`, `audioplayers` (miễn phí, đã có trong plan §4); âm thanh CC0 | |
| NFR-006 | [x] | `GameMode` chuyển vào `game_core/src/types.dart` là enum Dart thuần; `test_NFR_006_…` vẫn xanh | |
| NFR-008 | [x] (phase 2, trừ phần máy thật) | Mỗi AC phase 2 có ≥ 1 test tên chứa mã (bảng trên, 75 test); test khoá ở PR #11, không bị sửa (mục 1) | Nghe tay cảm nhận AC1, AC3–AC5: Mon chấp nhận (mục 1). Trễ ≤ 100 ms và nút im lặng AC6 trên máy thật: T-208 / T-523 |
| FR-002, FR-005 | — | không đổi ở phase 2 | |
| FR-003, FR-006 – FR-011, NFR-002, NFR-004, NFR-005, NFR-007 | — | phase 3–5 | Ngoài phạm vi phase 2 |

## 3. Phần còn thiếu (input cho lần chạy bước 8 tiếp theo)

Không có AC nào của phase 2 bị thiếu code hoặc test đỏ. Còn lại, đều không chặn sang phase 3:

- [ ] **T-208 (iOS, chờ Mac):** chạy app trên iOS Simulator; âm thanh phát được; theme đổi theo hệ thống khi app đang mở (FR-014 AC2); nút im lặng (FR-012 AC6, kiểm tra tay). Gộp với T-111 của phase 1.
- [x] **Nghe tay NFR-008 (Mon), phần cảm nhận:** Mon nghe và chấp nhận 4 âm (2026-12-10), giữ file tự tổng hợp.
- [ ] **NFR-008 trên máy thật:** trễ ≤ 100 ms của tiếng đặt quân (FR-012 AC1), gộp vào T-523.
- [ ] **Rủi ro khi thay file âm thanh:** `AudioSoundPlayer._lengths` ghi cứng độ dài từng file (place 140 ms) để chờ giữa 2 âm của FR-012 AC9. Nếu thay `place.wav` bằng file Kenney/Freesound dài hơn mà không sửa `_lengths`, âm kết quả có thể chồng lên tiếng đặt quân; test hiện tại không bắt được vì dùng `SoundPlayer` giả. Khi thay file: sửa `_lengths` cùng lúc (hoặc đọc độ dài từ header WAV như contract §5 gợi ý).
- [ ] **Dọn nhỏ (không ảnh hưởng hành vi):** `game_core/src/types.dart` dòng chú thích "Lý do ván kết thúc bằng thắng thua." đang nằm trên `GameMode` thay vì trên `EndReason` (lệch khi chèn `GameMode`). Sửa kèm task đầu tiên của phase 3 động tới `game_core`.

## 4. Phần làm thêm hoặc làm khác ngoài spec / plan

> Code không gắn với yêu cầu nào trong spec. Cần gỡ hoặc đưa người duyệt quyết định.

Không có chức năng người chơi dùng được nằm ngoài spec. Ba chỗ làm khác **plan/tasks** (không khác spec), đã ghi ở `tasks.md` Đề xuất 5:

- **Âm thanh tự tổng hợp** (`tool/generate_sounds.py`, CC0 1.0) thay vì lấy từ Kenney.nl/Freesound như T-204, vì máy bước 8 bị chặn mạng. Spec FR-012 AC8 chỉ đòi CC0 hoặc tương đương và ghi rõ nguồn: **đạt**. Có thể thay sau mà không đổi spec. `tool/generate_sounds.py` là công cụ phát triển, không nằm trong app.
- **`GameMode` chuyển từ `local_play` sang `game_core`** (`local_play` export lại, code cũ không đổi). Lý do đúng: plan §3.1 cho `sound` phụ thuộc `game_core` nhưng không cho phụ thuộc `local_play`, mà `outcomeSound` (contract §5) cần `GameMode`; plan cũ tự mâu thuẫn ở điểm này. **Đã đồng bộ tài liệu trong cùng PR:** `plan.md` §3.1, `data-model.md` §1.3, `contracts/game-core-api.md` §1.
- **Nút Cài đặt ở màn ván nhận callback từ `app`** (`onOpenSettings`), giống màn chính, để `local_play` không phụ thuộc `settings` (plan §3.1). Hành vi đúng FR-015 AC2. Biến thể nhỏ so với contract §5: công tắc âm thanh được kiểm tra ở lớp bọc `_GatedSoundPlayer` (`soundPlayerProvider`) thay vì bên trong `AudioSoundPlayer`; hành vi giống hệt (đọc công tắc mỗi lần phát).

Chi tiết trình bày spec không chốt, hợp lý, không cần gỡ: nhãn "Hiệu ứng âm thanh", gợi ý "Tên dùng khi chơi online", nút Cài đặt dạng biểu tượng bánh răng ở AppBar màn ván, màu gốc indigo.

Còn lại từ phase 1 (theo dõi tiếp): `showComingSoon` cho Đấu với máy, Vô hạn, Chơi online; gỡ dần ở phase 3–5. Màn Cài đặt tạm của phase 1 **đã được thay** bằng màn thật.

## 5. Kết luận

**converged (phase 2).** Mọi AC Must thuộc phase 2 có code và test, 174/174 test xanh, test khoá không bị sửa. Không có thay đổi nào cần sửa spec. Điều kiện đi kèm, không chặn sang phase 3:

1. T-208 (iOS) chờ Mac, gộp với T-111.
2. Mon đã nghe và chấp nhận âm thanh; trễ ≤ 100 ms trên máy thật kiểm tra ở T-523.
3. Khi thay file âm thanh, sửa `_lengths` theo (mục 3).

Bước tiếp theo: `P3-B7` (test phase 3, đấu máy 3×3).
