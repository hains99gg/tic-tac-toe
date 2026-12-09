---
feature: 001-tic-tac-toe
run: 3                   # lần chạy thứ 3 của bước 4
result: pass             # pass | fail
reviewed_by: Mon (QA)    # duyệt pass 2026-12-08, giữ cách hiểu mặc định F1–F3
date: 2026-12-08
inputs: constitution.md v0.1, spec.md v1.2 (approved), plan.md (approved 2026-12-08, theo spec v1.2), checklist-template.md; data-model.md, contracts/ chỉ dùng cho T2
previous: archive/checklist-spec-v1.1.md (lần 2, spec v1.1, fail nhỏ, Mon trả lời D1–D8, E1–E5); archive/checklist-spec-v1.0.md (lần 1, spec v1.0, fail, C1–C10, B1–B16)
---

# Checklist: App Tic-tac-toe (iOS + Android) — lần chạy 3

> Bước 4 của quy trình SDD. AI đóng vai kỹ sư QA, chỉ đọc constitution, spec, plan và template (prompt `04-checklist.md`); `data-model.md` và `contracts/` chỉ được dùng để kiểm tra T2 (dữ liệu test).
> **Không sửa spec hay plan**, chỉ báo cáo. Có mục **Không đạt** → `result: fail` → quay lại bước 2 (Clarify).
> Lần chạy 1 và 2 cùng câu trả lời của Mon được lưu nguyên ở `archive/checklist-spec-v1.0.md` và `archive/checklist-spec-v1.1.md`.

## Tóm tắt

- **Kết quả: pass.** Cả 12 tiêu chí (S1–S7, P1–P3, T1–T2) đều **Đạt**.
- Spec v1.2 đã ghi vào thân spec đúng cả 8 câu trả lời D1–D8 và 5 trường hợp biên E1–E5 của lần 2 (đối chiếu từng điểm ở bảng "Đối chiếu lần 2" dưới đây). Plan đã bỏ mục "Điểm spec chưa nói rõ" (§9 cũ); `contracts/online-rpc.md` không còn chữ "chờ xác nhận".
- Phác thảo trọn được test cho **85/85 AC** đang hiệu lực (FR-010 AC2 đã bỏ, giữ số) cùng NFR-005, NFR-009. Không còn AC nào phụ thuộc câu trả lời chưa có. Phần kiểm tra tay chỉ còn các phần ghi ở NFR-008.
- Có **3 ghi chú nhỏ** cho bước 7 (F1–F3, không làm hỏng tiêu chí nào, mỗi điểm có cách hiểu mặc định) và **3 chỗ chữ cũ** trong plan (G1–G3, không đổi thiết kế). Không cần quay lại bước 2 hay bước 3.

## Đối chiếu lần 2

| Điểm lần 2 | Đã ghi ở spec v1.2 | Plan / contracts khớp |
|---|---|---|
| D1 | FR-008 AC9: "bị từ chối, hiện "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút." … app **không** tự rời phòng cũ sớm" | Plan 3.3a "Tắt app"; `online-rpc.md` bảng mã lỗi, nguồn chữ "spec FR-008 AC9" |
| D2 | §1.1 "Rời phòng" và FR-010 AC6: "dưới 60 giây thì không bao giờ bị tính rời; quá 64 giây thì chắc chắn bị tính rời; từ 60 đến 64 giây có thể chưa"; AC7 "(luôn an toàn, xem sai số ở AC6)" | `realtime.md` §3.4; plan Rủi ro "Vùng xám" |
| D3 | FR-008 AC8: server "được phép đếm gần đúng, với điều kiện cho kết quả giống app trên mọi ca của bộ dữ liệu test tên hiển thị" | `test-fixtures.md`: `input_cases.json` là bộ dữ liệu đó |
| D4 | FR-012 AC5: "file dài **0,8–1,2 giây**" | Plan 3.6, `game-core-api.md` |
| D5 | §1.1 "Mất kết nối": "Áp dụng như nhau ở mọi lúc trong phòng: khi đang chờ đối thủ …, khi có cuộc gọi đến giữa ván"; FR-010 AC6 | Plan Phản biện 3 |
| D6 | §6: "Thông báo khi **chính mình** mất kết nối lúc app đang mở … không hiện dòng trạng thái" | `game-core-api.md`: lỗi mạng heartbeat bỏ qua |
| D7 | FR-010 AC1: "trạng thái tự ẩn trong ≤ 15 giây kể từ lúc đối thủ kết nối lại" | Plan truy vết FR-010 (heartbeat kế tiếp ≤ 4 s) |
| D8 | FR-012 AC4: đầu hàng → âm thua; rời bằng nút → "phát âm thua rồi về màn hình chính"; bị tính rời → "**không** phát âm thanh" | Plan 3.6; `game-core-api.md` (`exitedByTimeout`) |
| E1 | FR-001 AC3: "Chủ phòng bấm quay lại ở màn chờ đối thủ cũng được hỏi xác nhận; … phòng bị xoá ngay …, không tính thắng thua" | Plan 3.3a, truy vết FR-001 |
| E2, E3 | FR-010 AC1: "hiện như nhau khi đang chơi và khi ván đã kết thúc"; "nếu đang là lượt tôi thì tôi vẫn đặt quân được bình thường" | Plan truy vết FR-010 |
| E4 | FR-012 AC3: "thắng vì đối thủ đầu hàng hoặc rời phòng (bấm nút hay mất kết nối quá 60 giây) cũng phát âm thanh thắng" | Plan 3.6 |
| E5 | FR-009 AC5: "Nếu nước đi thực ra đã tới server nhưng mất phản hồi, app vẫn báo như trên; khi kết nối lại, bàn hiển thị theo trạng thái của server" | Plan 3.3, truy vết FR-009 |

## Spec

| # | Tiêu chí | Đạt | Ghi chú (trích dẫn spec v1.2) |
|---|---|---|---|
| S1 | Mỗi FR có ít nhất một acceptance criteria | [x] | FR-001 → FR-015 đều có AC ở §4: 86 AC, 85 đang hiệu lực (FR-010 AC2 "*Bỏ ở v1.1 (C1)*", giữ số). Mỗi FR ít nhất 2 AC. v1.2 "không thêm/bỏ AC" (bảng lịch sử), đếm lại khớp. |
| S2 | Acceptance criteria đo được, không dùng từ mơ hồ | [x] | 3 chỗ còn mơ hồ ở lần 2 đã có số: FR-012 AC5 "0,8–1,2 giây"; FR-010 AC6 sai số "dưới 60 giây … quá 64 giây … từ 60 đến 64 giây có thể chưa"; FR-010 AC1 "tự ẩn trong ≤ 15 giây". Các ngưỡng khác giữ nguyên số từ v1.1: "≤ 2 giây", "≤ 1 giây" đo trong "Mạng chuẩn" 19/20 lần (§1.1); "0,3–0,8 giây" (FR-006 AC5); "≤ 1,5 giây" trên "Máy ảo chuẩn" (FR-007 AC6); "35%–65%", "≥ 90%", "≥ 80%" (FR-007 AC3, AC5); "20 đến 80 điểm ảnh" (FR-003 AC5); "≥ 4.5:1" (FR-014 AC4). Từ "khoảng" ở FR-003 AC5 đi kèm khoảng số cụ thể, plan 3.4 dùng đúng 20–80 px nên không ảnh hưởng test. Phần cảm nhận ("vui vẻ", "buồn", "trung tính") chỉ nằm trong ngoặc "kiểm tra tay" đã được NFR-008 chấp nhận. |
| S3 | Có trường hợp lỗi / biên cho mỗi FR quan trọng | [x] | 3 chỗ thiếu ở lần 2 đã có: tạo/vào phòng khi server chưa gỡ khỏi phòng cũ (FR-008 AC9); âm thanh khi bị tính rời do mất kết nối và khi rời bằng nút (FR-012 AC4); mất mạng của chính mình (§6, ngoài phạm vi có chủ đích). Các FR online có đủ AC lỗi: FR-008 AC3, AC6–AC10; FR-009 AC2, AC3, AC5 (gồm mất phản hồi); FR-010 AC1, AC3–AC8; FR-011 AC4. FR offline: FR-002 AC2, AC5; FR-003 AC4, AC6, AC8, AC9; FR-004 AC3, AC5, AC6. |
| S4 | Mục "Ngoài phạm vi" rõ ràng | [x] | §6 có 10 dòng cụ thể, mới ở v1.2: "Thông báo khi **chính mình** mất kết nối lúc app đang mở (ngoài lúc gửi nước đi, FR-009 AC5): app tự thử liên lạc lại im lặng". Khớp thuật ngữ "Mất kết nối" ("app không hiện thông báo riêng (mục 6)"). |
| S5 | Không còn câu hỏi mở | [x] | Spec §7: "Không còn câu hỏi mở. C1–C10, B1–B16 … và D1–D8, E1–E5 … đã trả lời và chuyển xuống mục 8." Plan v1.2 đã bỏ mục "Điểm spec chưa nói rõ" (plan §11, dòng v1.2), không còn giá trị nào plan tự đề xuất thay spec. `contracts/online-rpc.md`: chữ `ALREADY_IN_ROOM` có nguồn "spec FR-008 AC9", không còn "chờ xác nhận". Bước này không tìm thấy câu hỏi mới chặn việc viết test (F1–F3 dưới đây đều có cách hiểu mặc định và không làm đổi kết quả test). |
| S6 | Không có yêu cầu mâu thuẫn nhau | [x] | Soát chéo các câu mới của v1.2: (1) FR-012 AC4 "rời bằng nút → âm thua" khớp FR-010 AC4 "tính như đầu hàng"; "bị tính rời → không phát âm" khớp FR-010 AC8. (2) FR-012 AC3 "thắng vì đối thủ … mất kết nối quá 60 giây → âm thắng" khớp FR-010 AC6. (3) FR-001 AC3 (màn chờ: xác nhận, phòng bị xoá, không tính thắng thua) khớp §1.1 "Rời phòng" và FR-010 AC5. (4) FR-008 AC9 "Thử lại sau 1 phút" khớp sai số 64 s ở FR-010 AC6 (64 s < 1 phút + thời gian mở app). (5) FR-010 AC7 "dưới 60 giây (luôn an toàn)" khớp AC6. Mục 8 v1.1 "Suy ra (4) … bị tính rời khi đủ 60 giây" là lịch sử, thân spec (AC6) nói rõ sai số; không mâu thuẫn vì thân spec là nguồn đúng. |
| S7 | Yêu cầu phi chức năng có con số cụ thể | [x] | Không đổi từ lần 2: NFR-001 (API 26, iOS 13), NFR-003 (0đ), NFR-005 (300 quân, ≥ 50 khung hình/giây trên máy ảo chuẩn có cấu hình đầy đủ), NFR-008 (liệt kê đúng phần kiểm tra tay), NFR-009 (chỉ màn dọc). NFR-002, 004, 006, 007 là yêu cầu có/không, kiểm bằng test phủ định. |

## Plan

| # | Tiêu chí | Đạt | Ghi chú (trích dẫn plan) |
|---|---|---|---|
| P1 | Mỗi FR có phần thiết kế tương ứng | [x] | Plan §10 "Truy vết" có đủ FR-001 → FR-015 và NFR-001 → NFR-009, gồm mọi câu mới của v1.2: FR-001 AC3 màn chờ (3.3a), FR-008 AC9 chữ thông báo (3.3a), FR-009 AC5 mất phản hồi ("bàn vẽ lại theo server qua realtime/heartbeat `move_count`"), FR-010 AC1 tự ẩn ≤ 15 s, vẫn đặt quân, hiện khi ván đã xong; FR-010 AC6 sai số 64 s, màn chờ và cuộc gọi; FR-012 AC3–AC5 (3.6: `exitedByTimeout` không phát âm, hòa 0,8–1,2 s). |
| P2 | Tuân thủ constitution | [x] | Modular monolith, chỉ `online` import `supabase_flutter` (3.1, constitution §2); PostgreSQL (Supabase); 7 ADR, ADR-0007 accepted (constitution §2); "Không thêm gì so với bản plan trước" (§4, constitution §3); secret trong `env.json`/`env.test.json` gitignore, `service_role` chỉ của project test (3.8, constitution §5); kiểm tra input ở client và server (3.7, NFR-007); migration + rollback (§6); tên `test_FR_xxx_ACy_...` (3.10, constitution §6); không còn điểm plan tự giả định thay spec (constitution §7). Lưu ý giữ từ lần 1: constitution v0.1 còn trống mục 1, 3, 4; plan §9 đã đề xuất, việc của Mon (Tech lead), không chặn bước 4. |
| P3 | Có migration / rollback nếu đổi schema | [x] | Plan §6: `0001_init.sql`, `0002_cron.sql`, mỗi file có file down trong `supabase/rollback/`, rollback theo thứ tự ngược; áp dụng `ttt-test` trước `ttt-dev`; "Đổi ngưỡng T_off/T_leave = migration thay hàm hằng số"; rollback app bằng tag git. v1.2 không đổi schema (`data-model.md` lịch sử: "không đổi bảng, cột hay quy tắc"). |

## Khả năng kiểm thử

| # | Tiêu chí | Đạt | Ghi chú |
|---|---|---|---|
| T1 | Mỗi acceptance criteria có thể viết thành test tự động | [x] | Phác thảo trọn **85/85 AC** (bảng dưới), cùng NFR-005, NFR-009. 7 AC còn ⚠ ở lần 2 (FR-008 AC8, AC9; FR-010 AC1, AC6, AC7; FR-012 AC4, AC5) nay có ngưỡng trong spec. Phần không tự động được chỉ là các phần "kiểm tra tay" của FR-012 đã liệt kê ở NFR-008. Luật thời gian online test được không cần chờ thật nhờ lùi `last_seen_at` bằng `service_role` (plan 3.10); test chỉ dùng mốc an toàn 10 s, 50 s, 65 s, không đụng vùng 60–64 s mà spec cho phép cả 2 kết quả. |
| T2 | Dữ liệu test cần thiết đã rõ | [x] | Plan 3.10 và `contracts/test-fixtures.md`: `win_cases.json` (Dart + `make_move`, biên ±10 000), `infinite_puzzles.json` (≥ 20 thế, `accept` đủ mọi ô chặn), `input_cases.json` (tên: rỗng, toàn dấu cách, 20/21 ký tự, NFC/NFD, emoji ZWJ, màu da, cờ; mã: chữ thường, dấu cách, `-`, 0/O/1/I, dài 5/7) — đúng "bộ dữ liệu test tên hiển thị" mà FR-008 AC8 nhắc tới; `ai_config.json` (seed, độ sâu); project `ttt-test` + `env.test.json` có `service_role`; đồng hồ giả, `SharedPreferences.setMockInitialValues`, `OnlineRepository`/`SoundPlayer` giả. Bước 7 chỉ đọc spec, `data-model.md`, `contracts/`: hằng số H = 4 s, T_off = 9 s, T_leave = 64 s ở `contracts/realtime.md` §3; mã lỗi và chữ hiển thị ở `contracts/online-rpc.md`; `exitedByTimeout`, `opponentOnline` ở `data-model.md`. |

### Phác thảo test cho từng AC

Ký hiệu: ✓ phác thảo trọn được; (tay) phần kiểm tra tay đã chấp nhận ở NFR-008. Lớp: U = unit Dart thuần, W = widget test, S = test server gọi RPC thật trên `ttt-test`, I = `integration_test` trên máy ảo chuẩn. Cột "v1.2" đánh dấu AC có câu mới hoặc đổi nội dung so với spec v1.1.

| AC | v1.2 | Lớp | Phác thảo test | |
|---|---|---|---|---|
| FR-001 AC1 |  | W | Mở app → thấy 3 nút "Đấu với máy", "2 người cùng máy", "Chơi online" và nút Cài đặt | ✓ |
| FR-001 AC2 |  | W | Đấu máy, 2 người, Tạo phòng → có bước chọn "3×3"/"Vô hạn". Vào phòng → nhập mã rồi vào thẳng màn ván, không có bước chọn bàn; màn ván ghi "Bàn vô hạn" khi `room_state.board_type = infinite` | ✓ |
| FR-001 AC3 | đổi | W | Bấm quay lại (nút back Android và vuốt iOS qua `PopScope`) → hộp xác nhận; huỷ → bàn, lượt không đổi; đồng ý → màn chính. Online đang chơi: hộp có chữ "thua"; đồng ý → `leaveRoom`. Chủ phòng ở **màn chờ**: cũng có hộp xác nhận; đồng ý → `leaveRoom`, S: `join_room` mã đó → `ROOM_NOT_FOUND`, không có kết quả thắng thua | ✓ |
| FR-002 AC1 |  | U | Ván 3×3 mới có `turn == X` | ✓ |
| FR-002 AC2 |  | U+W | Đặt vào ô đã có quân → bị từ chối, lượt không đổi, `SoundPlayer` giả không được gọi | ✓ |
| FR-002 AC3 |  | U | 8 đường thắng từ `win_cases.json` → thắng đúng người, đúng đường | ✓ |
| FR-002 AC4 |  | U | 9 nước không ai thắng → hòa | ✓ |
| FR-002 AC5 |  | U | Sau khi có người thắng, đặt vào ô trống → `gameOver` | ✓ |
| FR-002 AC6 |  | W | Màn ván của cả 3 chế độ không có nút/thao tác đi lại (test phủ định) | ✓ |
| FR-003 AC1 |  | U+W | Ván vô hạn mới `turn == X`; tâm vùng nhìn trùng ô (0,0) | ✓ |
| FR-003 AC2 |  | U | 5 quân liền theo 4 hướng, quân cuối ở đầu và ở giữa → thắng | ✓ |
| FR-003 AC3 |  | U | Lấp khe tạo 6 và 7 quân liền → thắng | ✓ |
| FR-003 AC4 |  | U | 4 quân liền, 4 quân có khe → chưa thắng | ✓ |
| FR-003 AC5 |  | W | Vuốt 1 ngón → ma trận dịch chuyển đổi; chụm/mở → cỡ ô luôn trong 20–80 px | ✓ |
| FR-003 AC6 |  | W | Vuốt qua nhiều ô → không có quân nào được đặt | ✓ |
| FR-003 AC7 |  | W | Đặt quân, cuộn đi xa, bấm "Về nước cuối" → ô vừa đặt nằm trong vùng nhìn | ✓ |
| FR-003 AC8 |  | U+W | (10 001, 0), (0, −10 001) bị từ chối `outOfBounds`; (10 000, −10 000) đặt được; kéo mạnh về một phía rồi đọc `TransformationController` → không vượt vùng ±10 000 | ✓ |
| FR-003 AC9 |  | W | Bàn trống → nút "Về nước cuối" bị ẩn hoặc `onPressed == null`; bấm không đổi ma trận | ✓ |
| FR-004 AC1 |  | W | Kết thúc ván ở từng chế độ → đường thắng được tô và đúng 1 trong các chữ: 2 người "X thắng"/"O thắng"/"Hòa"; đấu máy "Bạn thắng"/"Máy thắng"/"Hòa"; online "Bạn thắng"/"Bạn thua"/"Hòa" | ✓ |
| FR-004 AC2 |  | W | "Ván mới" → bàn trống, cùng chế độ, cùng bàn; đấu máy giữ mức khó và bên đi trước | ✓ |
| FR-004 AC3 |  | W | Đang chơi offline bấm "Ván mới" → xác nhận; huỷ → bàn giữ nguyên; đồng ý → bàn trống | ✓ |
| FR-004 AC4 |  | W | Sau nhiều ván không có widget tỉ số; `SharedPreferences` không có khoá lịch sử | ✓ |
| FR-004 AC5 |  | W | AI giả trả nước sau 2 s (đồng hồ giả); trong lúc chờ, đồng ý "Ván mới" / rời ván → hết thời gian, bàn mới vẫn trống, `SoundPlayer` không được gọi | ✓ |
| FR-004 AC6 |  | W | Đặt vài quân, dựng lại app từ đầu (`SharedPreferences` giữ nguyên) → màn chính, không có ván cũ; không có khoá lưu ván | ✓ |
| FR-005 AC1 |  | W | Sau mỗi nước nhãn lượt đổi X ↔ O | ✓ |
| FR-005 AC2 |  | W | Provider online ném lỗi nếu bị gọi → chơi trọn ván 2 người không lỗi | ✓ |
| FR-006 AC1 |  | W | Có 3 mức và đi trước/đi sau; mặc định Trung bình + đi trước | ✓ |
| FR-006 AC2 |  | U | Nhiều seed: nước máy luôn là ô trống và phủ được mọi ô trống | ✓ |
| FR-006 AC3 |  | U | Có nước thắng → thắng; phải chặn → chặn; còn lại → ô trống | ✓ |
| FR-006 AC4 |  | U | Duyệt toàn bộ cây ván, máy đi trước và đi sau → không nhánh nào máy thua | ✓ |
| FR-006 AC5 |  | W | Đồng hồ giả: chưa có nước ở 0,29 s, có nước trước 0,8 s; chạm bàn trong khoảng đó bị bỏ qua | ✓ |
| FR-006 AC6 |  | W | Như FR-005 AC2 cho đấu máy 3×3 | ✓ |
| FR-007 AC1 |  | W | Như FR-006 AC1 trên bàn vô hạn | ✓ |
| FR-007 AC2 |  | U | Mỗi mức, thế có nước thắng ngay → luôn đi nước đó | ✓ |
| FR-007 AC3 |  | U | Dễ: nước luôn cách quân gần nhất ≤ 1 ô; thế người có 4 quân liền chạy 200 seed cố định → tỉ lệ chặn trong 35–65% | ✓ |
| FR-007 AC4 |  | U | Trung bình: thế 4 quân liền và thế "ba thoáng" → luôn chặn; thế "ba gãy" X·XX → không bắt buộc chặn (không assert) | ✓ |
| FR-007 AC5 |  | U | Khó với `AiLimits.depth(n)`: `infinite_puzzles.json` giải đúng ≥ 90% (must_block đúng nếu thuộc `accept`); 50 ván tự đấu với Trung bình thắng ≥ 80% | ✓ |
| FR-007 AC6 |  | I | Trên máy ảo chuẩn với `AiLimits.time`: AI Khó trả nước ≤ 1,5 s; trong lúc tính, cuộn bàn vẫn ra khung hình | ✓ |
| FR-007 AC7 |  | W | Như FR-005 AC2 | ✓ |
| FR-007 AC8 |  | U | Mỗi mức, máy đi trước trên bàn trống → (0,0) | ✓ |
| FR-008 AC1 |  | W+S | `create_room` trả mã 6 ký tự đúng bảng chữ; màn chờ có nút sao chép và "Đang chờ đối thủ" | ✓ |
| FR-008 AC2 |  | S | B `join_room` → A nhận `status=playing` qua realtime; 20 lần, đạt nếu ≥ 19 lần ≤ 2 s (mạng chuẩn) | ✓ |
| FR-008 AC3 |  | S+W | Mã không tồn tại / đủ người / đã kết thúc → `ROOM_NOT_FOUND`/`ROOM_FULL`/`ROOM_FINISHED`; client hiện đúng 3 chữ của spec | ✓ |
| FR-008 AC4 |  | S | Ván đầu: `x_player = host_id`, đến lượt chủ phòng | ✓ |
| FR-008 AC5 |  | S+W | Có user id ẩn danh; tên lưu và hiện lại lần mở sau; 2 người cùng tên vào được cùng phòng | ✓ |
| FR-008 AC6 |  | U+S | `input_cases.json` mục `codes` qua `normalizeRoomCode`/`isValidRoomCode` và qua `join_room` → khớp kỳ vọng; sai → "Mã phòng không hợp lệ" | ✓ |
| FR-008 AC7 |  | W | Repository giả báo không có mạng → "Không có kết nối mạng", vẫn ở màn hiện tại | ✓ |
| FR-008 AC8 | đổi | U+S | `input_cases.json` mục `names`: `validateDisplayName` (app, đếm chính xác) và `create_room`/`join_room` (server) cho **cùng kết quả trên mọi ca**; lỗi hiện tại ô nhập. Ca ngoài bộ không assert (spec cho phép lệch) | ✓ |
| FR-008 AC9 | đổi | S+W | Người đang ở phòng A gọi `create_room`/`join_room` (cả phòng khác và chính mã A) → `ALREADY_IN_ROOM`; UI hiện "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút.", ở lại màn hiện tại, **không** gọi `leaveRoom`. Mô phỏng tắt app: client mới cùng user id, `last_seen_at` lùi 30 s → vẫn bị từ chối; lùi 65 s → tạo được | ✓ |
| FR-008 AC10 |  | S | 2 client gọi `join_room` đồng thời (`Future.wait`) → đúng 1 thành công, 1 nhận `ROOM_FULL` | ✓ |
| FR-009 AC1 |  | S | A `make_move` → B nhận sự kiện; 20 lần, đạt nếu ≥ 19 lần ≤ 1 s | ✓ |
| FR-009 AC2 |  | S+W | `make_move` sai lượt → server từ chối; insert thẳng vào bảng → RLS chặn; UI không nhận chạm khi không phải lượt | ✓ |
| FR-009 AC3 |  | S | Ô đã có quân / ván đã xong → server từ chối | ✓ |
| FR-009 AC4 |  | S | `win_cases.json` qua `make_move`; 2 client đọc cùng `result` | ✓ |
| FR-009 AC5 | đổi | W+S | Repository giả lỗi khi gửi → quân bị gỡ, "Gửi thất bại, thử lại"; `makeMove` chỉ được gọi 1 lần. Ca mất phản hồi: repository giả ghi nước lên server giả rồi ném lỗi → báo lỗi, sau đó sự kiện `rooms` (hoặc heartbeat `move_count` lệch) → tải lại, quân hiện lại, lượt là của đối thủ | ✓ |
| FR-010 AC1 | đổi | S+W | Lùi `last_seen_at` của B 10 s → A `heartbeat` → `opponent_online = false`, UI hiện "Đối thủ đang offline" (cả khi đang chơi và khi ván đã xong). B heartbeat lại → heartbeat kế tiếp của A (≤ 4 s, đồng hồ giả) → ẩn, dưới ngưỡng 15 s. Khi B offline mà đến lượt A: `make_move` của A thành công | ✓ |
| FR-010 AC2 | bỏ | — | Bỏ ở v1.1. Vẫn nên có test phủ định: người đã bị gỡ gọi `join_room` cùng mã → không vào lại được (`ROOM_FINISHED` hoặc `ROOM_NOT_FOUND`) | — |
| FR-010 AC3 |  | S+W | `resign` sau xác nhận → đối thủ thắng trên cả 2 client; huỷ → không gọi RPC | ✓ |
| FR-010 AC4 |  | S+W | `leave_room` khi đang chơi → đối thủ thắng, thấy "Đối thủ đã rời phòng"; mở Cài đặt từ màn ván → không gọi `leaveRoom`, heartbeat vẫn chạy | ✓ |
| FR-010 AC5 |  | S | Cả 2 `leave_room`, hoặc chủ phòng rời khi đang chờ → dòng phòng, nước đi, presence biến mất; `join_room` mã cũ → `ROOM_NOT_FOUND` | ✓ |
| FR-010 AC6 | đổi | S | Lùi `last_seen_at` của B 65 s (> 64 s) → A `heartbeat` → A thắng, `end_reason = leave`, UI A hiện "Đối thủ đã rời phòng"; chủ phòng ở màn chờ lùi 65 s → `cleanup_stale_rooms`/`join_room` → phòng bị xoá; lùi cả 2 → phòng bị xoá. Không test vùng 60–64 s (spec cho phép cả 2 kết quả) | ✓ |
| FR-010 AC7 | đổi | S+W | Lùi `last_seen_at` 50 s (< 60 s) → vẫn trong phòng; app giả `paused` 50 s rồi `resumed` → tải lại bàn, đi tiếp được; heartbeat dừng khi `paused` | ✓ |
| FR-010 AC8 |  | W+S | Server trả `NOT_A_PLAYER`/`ROOM_NOT_FOUND` khi quay lại → hiện "Bạn đã rời phòng do mất kết nối quá 60 giây" và về màn chính | ✓ |
| FR-011 AC1 |  | S | Cả 2 `request_rematch` → ván mới cùng phòng, người thua cầm X | ✓ |
| FR-011 AC2 |  | W | Chỉ 1 người bấm → "Đang chờ đối thủ đồng ý" | ✓ |
| FR-011 AC3 |  | S | Ván trước hòa → người cầm O ván trước cầm X ván mới | ✓ |
| FR-011 AC4 |  | S+W | Đối thủ `leave_room` sau khi ván xong (trước và trong lúc mình chờ) → nút "Chơi lại" ẩn, hiện "Đối thủ đã rời phòng", chỉ còn "Rời phòng"; gọi `request_rematch` → `OPPONENT_LEFT` | ✓ |
| FR-012 AC1 |  | W (+tay) | Mỗi nước được chấp nhận (mình, máy, đối thủ) → `place` đúng 1 lần. (tay) kiểu gỗ, ≤ 100 ms | ✓ |
| FR-012 AC2 |  | W | Nước bị từ chối → không gọi âm thanh | ✓ |
| FR-012 AC3 | đổi | U+W (+tay) | `outcomeSound`: mình thắng (đấu máy, online) và mọi kết quả thắng 2 người → `win`; online thắng do đối thủ `resign`/`leave` (cả hết hạn 64 s) → `win`; `win.wav` 1–2 s. (tay) vui | ✓ |
| FR-012 AC4 | đổi | U+W (+tay) | Online `resign` → `lose`; rời bằng nút/quay lại khi đang chơi → `lose` được gọi trước khi điều hướng về màn chính; `exitedByTimeout` → `SoundPlayer` **không** được gọi, chỉ hiện thông báo FR-010 AC8. Đấu máy thua → `lose`. `lose.wav` 1–2 s. (tay) buồn | ✓ |
| FR-012 AC5 | đổi | U (+tay) | Hòa → `draw` cho cả 2 client, khác `win`/`lose`; đọc header `draw.wav` → độ dài trong 0,8–1,2 s. (tay) trung tính | ✓ |
| FR-012 AC6 |  | U (+tay) | `audioContextForPlatform()` trên iOS là `ambient`. (tay) gạt nút im lặng | ✓ |
| FR-012 AC7 |  | W | Không gọi `HapticFeedback` ở luồng nào (test phủ định) | ✓ |
| FR-012 AC8 |  | U | `assets/sounds/CREDITS.md` có nguồn + giấy phép CC0/tương đương cho mỗi file | ✓ |
| FR-012 AC9 |  | W | Nước cuối thắng → `playSequence([place, win])`; `SoundPlayer` giả ghi `win` bắt đầu sau khi `place` kết thúc | ✓ |
| FR-013 AC1 |  | U+W | Cài đặt mới → bật; tắt → 4 âm không phát | ✓ |
| FR-013 AC2 |  | W | Gạt công tắc → nước tiếp theo theo cài đặt mới | ✓ |
| FR-013 AC3 |  | U | Tắt → tạo lại `AppSettings` từ `SharedPreferences` → vẫn tắt | ✓ |
| FR-014 AC1 |  | W | 3 lựa chọn, mặc định "Theo hệ thống" | ✓ |
| FR-014 AC2 |  | W | Đổi `platformBrightnessTestValue` khi đang mở → theme đổi | ✓ |
| FR-014 AC3 |  | W | Chọn Tối, hệ thống Sáng → Tối; tải lại → Tối | ✓ |
| FR-014 AC4 |  | U | Tỉ lệ tương phản các cặp màu ở 2 theme ≥ 4.5 | ✓ |
| FR-015 AC1 |  | W | 3 mục: Âm thanh, Giao diện, Tên hiển thị | ✓ |
| FR-015 AC2 |  | W | Từ màn ván (offline và online) mở Cài đặt rồi quay lại → bàn, lượt giữ nguyên; online không gọi `leaveRoom`, heartbeat không dừng | ✓ |
| FR-015 AC3 |  | W | Đang ở phòng, đổi tên → `OnlineRepository` giả không nhận lời gọi đổi tên; lần `createRoom` sau gửi tên mới | ✓ |
| NFR-005 |  | I | Bàn 300 quân, cuộn/phóng tự động trên máy ảo chuẩn → ≥ 50 khung hình/giây | ✓ |
| NFR-009 |  | W+U | Bắt lời gọi `SystemChrome.setPreferredOrientations([portraitUp])`; đọc `AndroidManifest.xml`, `Info.plist` chỉ có portrait | ✓ |

### Trường hợp biên spec chưa nói tới

Không điểm nào dưới đây làm hỏng tiêu chí, vì cách hiểu nào cũng viết được test và không đổi thiết kế. Ghi lại để bước 7 dùng **cách hiểu mặc định**; Mon (QA) chỉ cần lên tiếng nếu muốn khác.

| # | Trường hợp | FR | Cách hiểu mặc định cho bước 7 |
|---|---|---|---|
| F1 | Rời bằng nút khi đang chơi: "phát âm thua rồi về màn hình chính" có phải **chờ âm phát hết** (1–2 s) rồi mới chuyển màn không | FR-012 AC4 | Không chờ: bắt đầu phát `lose` rồi chuyển màn ngay, âm phát tiếp. Test chỉ assert `lose` được gọi trước khi điều hướng |
| F2 | Đang mở màn Cài đặt từ ván online (FR-015 AC2) thì đối thủ đi nước hoặc ván kết thúc: có phát âm không | FR-012 AC1, AC3–AC5, FR-015 AC2 | Có, như đang ở màn ván (ván vẫn chạy, công tắc âm thanh quyết định) |
| F3 | Bị tính rời do mất kết nối khi ván **đã kết thúc** (đang chờ "Chơi lại"): khi quay lại có hiện thông báo FR-010 AC8 không | FR-010 AC6, AC8 | Có, cùng chữ "Bạn đã rời phòng do mất kết nối quá 60 giây" rồi về màn chính (AC8 không giới hạn theo trạng thái ván) |

### Chữ cũ trong plan (không thuộc tiêu chí, không đổi thiết kế)

| # | Chỗ | Ghi chú |
|---|---|---|
| G1 | Plan 3.2 cây thư mục: "`docs/adr/` ADR-0001 … ADR-0006" | Nên là ADR-0001 … ADR-0007 |
| G2 | Plan §6 "Rollback tài liệu" và §8.3: chỉ nhắc `archive/plan-v1.0/` | Thiếu `archive/plan-v1.1/` |
| G3 | ADR-0007 mục "Liên quan": "spec v1.1" | Đúng lúc tạo; có thể thêm "và v1.2" khi copy vào `docs/adr/` |

Đề xuất: sửa G1–G3 cùng lúc khi tạo repo và commit các file đã duyệt (process: "khi tạo repo thì commit các file đã duyệt làm mốc"), không cần chạy lại bước 3.

## Việc cần làm nếu Không đạt

Không có mục Không đạt. Không có câu hỏi đưa về bước 2.

## Bước tiếp theo

1. ✓ Mon (QA) đã duyệt `result: pass` ngày 2026-12-08, giữ cách hiểu mặc định F1–F3.
2. Bước 5 Tasks (phiên mới): viết lại `tasks.md` từ `spec.md` v1.2, `plan.md`, `data-model.md`, `contracts/`, `tasks-template.md`.
