---
feature: 001-tic-tac-toe
run: 2                   # lần chạy thứ 2 của bước 4
result: fail             # pass | fail
reviewed_by: Mon (QA)    # đã trả lời D1–D8, E1–E5 (đồng ý toàn bộ đề xuất)
date: 2026-12-08
inputs: constitution.md v0.1, spec.md v1.1 (approved), plan.md (approved 2026-12-08, theo spec v1.1), checklist-template.md
previous: archive/checklist-spec-v1.0.md (lần chạy 1, spec v1.0, result fail, có câu trả lời C1–C10, B1–B16 của Mon)
---

# Checklist: App Tic-tac-toe (iOS + Android) — lần chạy 2

> Bước 4 của quy trình SDD. AI đóng vai kỹ sư QA, chỉ đọc constitution, spec, plan và template (prompt `04-checklist.md`); `data-model.md` và `contracts/` chỉ được dùng để kiểm tra T2 (dữ liệu test).
> **Không sửa spec hay plan**, chỉ báo cáo. Có mục **Không đạt** → `result: fail` → quay lại bước 2 (Clarify).
> Lần chạy 1 (spec v1.0) cùng câu trả lời của Mon được lưu nguyên ở `archive/checklist-spec-v1.0.md`.

## Tóm tắt

- **Kết quả: fail, nhưng nhỏ.** Spec v1.1 đã giải quyết toàn bộ C1–C10 và B1–B16 của lần chạy 1. Còn 3 tiêu chí Không đạt: **S2, S3, S5**. Plan (P1–P3) và khả năng kiểm thử (T1–T2) đều **Đạt**.
- Lý do Không đạt: plan §9 ghi **6 điểm** spec v1.1 chưa nói (D1–D6), và bước này tìm thêm **2 điểm** (D7, D8). Mỗi điểm có đề xuất; plan và `contracts/` **đã dùng sẵn** các đề xuất này.
- Đã phác thảo test cho **85/85 AC** đang hiệu lực (FR-010 AC2 đã bỏ) cùng NFR-005, NFR-009: 78 AC phác thảo trọn, 7 AC phác thảo được nhưng ngưỡng phụ thuộc câu trả lời D1–D8. Không có AC nào không viết được test; phần kiểm tra tay ở FR-012 đã được spec chấp nhận ở NFR-008.
- Nếu Mon đồng ý toàn bộ đề xuất: bước 2 chỉ thêm vài câu vào spec (v1.2, không đổi thiết kế); bước 3 chỉ cập nhật số phiên bản spec trong plan và bỏ chữ "chờ xác nhận" ở `contracts/online-rpc.md`; chạy lại bước 4 để xác nhận → mong đợi `pass`.

## Spec

| # | Tiêu chí | Đạt | Ghi chú (trích dẫn spec v1.1) |
|---|---|---|---|
| S1 | Mỗi FR có ít nhất một acceptance criteria | [x] | FR-001 → FR-015 đều có AC trong §4, tổng 86 AC, 85 đang hiệu lực (FR-010 AC2 "*Bỏ ở v1.1*", giữ số). Ít nhất 2 AC mỗi FR (FR-005 có 2). |
| S2 | Acceptance criteria đo được, không dùng từ mơ hồ | [ ] | Đã sửa hết các từ của lần 1: "Máy ảo chuẩn", "Mạng chuẩn" (§1.1), chữ thông báo (FR-004 AC1, FR-008 AC3), cách đo AI (FR-007 AC3–AC5), "ba thoáng" (FR-007 AC4). Còn 3 chỗ: (1) FR-012 AC5 "file dài **khoảng 1 giây**" chưa có sai số (D4, plan §9.4). (2) FR-010 AC6 "mất kết nối **liên tục quá 60 giây** → bị tính rời" và AC7 "**dưới 60 giây** → vẫn ở trong ván": server chỉ biết lần liên lạc cuối, nên không thiết kế nào đo đúng 60,0 s; spec chưa có sai số cho mốc này (D2, plan §9.2). (3) FR-010 AC1 "trạng thái **tự ẩn** khi đối thủ kết nối lại" không có thời hạn, trong khi chiều hiện có ngưỡng "≤ 15 giây" (D7). |
| S3 | Có trường hợp lỗi / biên cho mỗi FR quan trọng | [ ] | FR-008, FR-009, FR-010 đã có đủ AC lỗi (FR-008 AC3, AC6–AC10; FR-009 AC2, AC3, AC5; FR-010 AC4–AC8). Thiếu: (1) Spec §8 điểm suy ra 4 "tắt app rồi mở lại trong vòng 60 giây vẫn không vào lại được ván … bị tính rời khi đủ 60 giây" cộng FR-008 AC9 "không tạo hay vào được phòng khác" → người đó tạo/vào phòng mới trong 60 s đầu thì bị chặn, nhưng spec không nói app báo gì (D1, plan §9.1). (2) FR-012 AC4 "phát âm thanh thua … **kể cả thua do đầu hàng/rời phòng**" không nói người bị tính rời do mất kết nối (FR-010 AC8, app đang ở nền hoặc đã tắt) có nghe gì không, và người bấm "Rời phòng" nghe trước hay sau khi về màn chính (D8). (3) Mất mạng của chính mình khi đang ở foreground: không có AC nào (D6, plan §9.6). |
| S4 | Mục "Ngoài phạm vi" rõ ràng | [x] | §6 có 9 dòng cụ thể, gồm 3 dòng mới ở v1.1: "Vào lại phòng online sau khi đã rời", "Khôi phục ván offline sau khi tắt app", "Màn hình ngang và giao diện riêng cho máy tính bảng". Khớp FR-010 (đoạn mở đầu), FR-004 AC6, NFR-009. |
| S5 | Không còn câu hỏi mở | [ ] | Spec §7 ghi "Không còn câu hỏi mở", nhưng plan §9 phải dùng giá trị đề xuất cho **6 điểm** spec v1.1 chưa nói (§9.1–9.6) và `contracts/online-rpc.md` ghi chữ lỗi `ALREADY_IN_ROOM` là "**plan, chờ xác nhận**". Bước này tìm thêm 2 điểm (D7, D8). Thực tế còn 8 câu hỏi (D1–D8). |
| S6 | Không có yêu cầu mâu thuẫn nhau | [x] | Hai mâu thuẫn của lần 1 đã hết: FR-010 AC4 giờ nói rõ "Mở màn Cài đặt … **không** tính là rời", khớp FR-015 AC2; FR-001 AC2 tách người **Vào phòng** "không chọn loại bàn", khớp FR-008 AC1. Đã soát chéo thuật ngữ "Mất kết nối"/"Rời phòng" (§1.1) với FR-010 AC1, AC4, AC6–AC8, FR-011 AC4, FR-015 AC2, mục 6: thống nhất. Bảng lịch sử đúng thứ tự. |
| S7 | Yêu cầu phi chức năng có con số cụ thể | [x] | NFR-001 (API 26, iOS 13), NFR-003 (0đ), NFR-005 (300 quân, ≥ 50 khung hình/giây trên "máy ảo chuẩn" có cấu hình đầy đủ), NFR-008 (liệt kê đúng các phần kiểm tra tay), NFR-009 (chỉ màn dọc). NFR-002, 004, 006, 007 là yêu cầu có/không, kiểm được bằng test phủ định. |

## Plan

| # | Tiêu chí | Đạt | Ghi chú (trích dẫn plan) |
|---|---|---|---|
| P1 | Mỗi FR có phần thiết kế tương ứng | [x] | Plan §11 "Truy vết" có đủ FR-001 → FR-015 và NFR-001 → NFR-009, gồm mọi AC mới của v1.1: FR-003 AC9 ("ẩn/làm mờ … khi `lastMove == null`", §3.4), FR-004 AC5 (`gameToken`, §3.5), FR-008 AC9–AC10 (khoá chính `player_presence`, khoá dòng), FR-010 AC6–AC8 (§3.3a, ADR-0007), FR-011 AC4 (`OPPONENT_LEFT`), FR-012 AC9 (`playSequence`), FR-015 AC3, NFR-009 (§3.7). Hai chỗ thiết kế dựa trên giá trị chưa có trong spec: chữ `ALREADY_IN_ROOM` (D1) và sai số 60–64 s (D2), đã ghi rõ ở plan §9. |
| P2 | Tuân thủ constitution | [x] | Modular monolith, chỉ `online` import `supabase_flutter` (plan §3.1, constitution §2); PostgreSQL (Supabase); 7 ADR, mới có ADR-0007 cho heartbeat (constitution §2); "Không thêm gì so với bản plan trước" (plan §4, constitution §3); secret trong `env.json`/`env.test.json` gitignore, `service_role` chỉ của project test (§3.8, constitution §5); kiểm tra input ở client và server (§3.7, NFR-007); migration + rollback (§6); tên `test_FR_xxx_ACy_...` (§3.10, constitution §6); điểm chưa rõ ghi vào §9 thay vì tự quyết (constitution §7). Lưu ý giữ từ lần 1: constitution v0.1 còn trống mục 1, 3, 4; plan §10 đã đề xuất, việc của Mon (Tech lead), không chặn bước 4. |
| P3 | Có migration / rollback nếu đổi schema | [x] | Plan §6: `0001_init.sql` (thêm `player_presence`), `0002_cron.sql` (cron mỗi phút + dọn `cron.job_run_details`); mỗi file có file down trong `supabase/rollback/`, rollback theo thứ tự ngược; áp dụng trên `ttt-test` trước `ttt-dev`; "Đổi ngưỡng T_off/T_leave = migration thay hàm hằng số"; rollback app bằng tag git; plan cũ ở `archive/plan-v1.0/`. |

## Khả năng kiểm thử

| # | Tiêu chí | Đạt | Ghi chú |
|---|---|---|---|
| T1 | Mỗi acceptance criteria có thể viết thành test tự động | [x] | Phác thảo được **85/85 AC** (bảng dưới). Phần không tự động được (cảm nhận âm thanh, trễ ≤ 100 ms, nút im lặng iOS ở FR-012 AC1, AC3–AC6) giờ được spec chấp nhận là ngoại lệ ở NFR-008 và mục 1, nên không còn trái tiêu chí này. Các luật thời gian online (FR-010 AC1, AC6, AC7) test được không cần chờ thật nhờ lùi `last_seen_at` bằng `service_role` (plan §3.10). 7 AC phác thảo được nhưng ngưỡng phụ thuộc D1, D2, D3, D4, D7, D8. |
| T2 | Dữ liệu test cần thiết đã rõ | [x] | Plan §3.10 và `contracts/test-fixtures.md`: `win_cases.json` (Dart + `make_move`, gồm biên ±10 000), `infinite_puzzles.json` (≥ 20 thế, `accept` liệt kê mọi ô chặn được), `input_cases.json` (tên rỗng, toàn dấu cách, 20/21 ký tự, NFC/NFD, emoji ZWJ, màu da, cờ; mã chữ thường, dấu cách, `-`, 0/O/1/I, dài 5/7), `ai_config.json` (seed, độ sâu), project `ttt-test` + `env.test.json` có `service_role`, đồng hồ giả, `SharedPreferences.setMockInitialValues`, `OnlineRepository`/`SoundPlayer` giả. Bước 7 chỉ đọc spec, `data-model.md`, `contracts/`; các hằng số test cần (H = 4 s, T_off = 9 s, T_leave = 64 s, mốc test 10/50/65 s) đều có trong `contracts/realtime.md` §3. |

### Phác thảo test cho từng AC

Ký hiệu: ✓ phác thảo trọn được; ⚠ phác thảo được nhưng cần câu trả lời Dx; (tay) phần kiểm tra tay đã chấp nhận ở NFR-008. Lớp: U = unit Dart thuần, W = widget test, S = test server gọi RPC thật trên `ttt-test`, I = `integration_test` trên máy ảo chuẩn. Cột "v1.1" đánh dấu AC mới hoặc đổi nội dung so với spec v1.0.

| AC | v1.1 | Lớp | Phác thảo test | |
|---|---|---|---|---|
| FR-001 AC1 | | W | Mở app → thấy 3 nút "Đấu với máy", "2 người cùng máy", "Chơi online" và nút Cài đặt | ✓ |
| FR-001 AC2 | đổi | W | Đấu máy, 2 người, Tạo phòng → có bước chọn "3×3"/"Vô hạn". Vào phòng → nhập mã rồi vào thẳng màn ván, không có bước chọn bàn; màn ván ghi "Bàn vô hạn" khi `room_state.board_type = infinite` | ✓ |
| FR-001 AC3 | đổi | W | Bấm quay lại (nút back Android và vuốt iOS qua `PopScope`) → hộp xác nhận; huỷ → bàn, lượt không đổi; đồng ý → màn chính. Online: hộp có chữ "thua"; đồng ý → `leaveRoom` được gọi | ✓ |
| FR-002 AC1 | | U | Ván 3×3 mới có `turn == X` | ✓ |
| FR-002 AC2 | | U+W | Đặt vào ô đã có quân → bị từ chối, lượt không đổi, `SoundPlayer` giả không được gọi | ✓ |
| FR-002 AC3 | | U | 8 đường thắng từ `win_cases.json` → thắng đúng người, đúng đường | ✓ |
| FR-002 AC4 | | U | 9 nước không ai thắng → hòa | ✓ |
| FR-002 AC5 | | U | Sau khi có người thắng, đặt vào ô trống → `gameOver` | ✓ |
| FR-002 AC6 | | W | Màn ván của cả 3 chế độ không có nút/thao tác đi lại (test phủ định) | ✓ |
| FR-003 AC1 | | U+W | Ván vô hạn mới `turn == X`; tâm vùng nhìn trùng ô (0,0) | ✓ |
| FR-003 AC2 | | U | 5 quân liền theo 4 hướng, quân cuối ở đầu và ở giữa → thắng | ✓ |
| FR-003 AC3 | | U | Lấp khe tạo 6 và 7 quân liền → thắng | ✓ |
| FR-003 AC4 | | U | 4 quân liền, 4 quân có khe → chưa thắng | ✓ |
| FR-003 AC5 | | W | Vuốt 1 ngón → ma trận dịch chuyển đổi; chụm/mở → cỡ ô luôn trong 20–80 px | ✓ |
| FR-003 AC6 | | W | Vuốt qua nhiều ô → không có quân nào được đặt | ✓ |
| FR-003 AC7 | | W | Đặt quân, cuộn đi xa, bấm "Về nước cuối" → ô vừa đặt nằm trong vùng nhìn | ✓ |
| FR-003 AC8 | đổi | U+W | (10 001, 0), (0, −10 001) bị từ chối `outOfBounds`; (10 000, −10 000) đặt được; kéo mạnh về một phía rồi đọc `TransformationController` → không vượt vùng ±10 000 | ✓ |
| FR-003 AC9 | mới | W | Bàn trống → nút "Về nước cuối" bị ẩn hoặc `onPressed == null`; bấm không đổi ma trận | ✓ |
| FR-004 AC1 | đổi | W | Kết thúc ván ở từng chế độ → đường thắng được tô và đúng 1 trong các chữ: 2 người "X thắng"/"O thắng"/"Hòa"; đấu máy "Bạn thắng"/"Máy thắng"/"Hòa"; online "Bạn thắng"/"Bạn thua"/"Hòa" | ✓ |
| FR-004 AC2 | đổi | W | "Ván mới" → bàn trống, cùng chế độ, cùng bàn; đấu máy giữ mức khó và bên đi trước | ✓ |
| FR-004 AC3 | | W | Đang chơi offline bấm "Ván mới" → xác nhận; huỷ → bàn giữ nguyên; đồng ý → bàn trống | ✓ |
| FR-004 AC4 | | W | Sau nhiều ván không có widget tỉ số; `SharedPreferences` không có khoá lịch sử | ✓ |
| FR-004 AC5 | mới | W | AI giả trả nước sau 2 s (đồng hồ giả); trong lúc chờ, đồng ý "Ván mới" / rời ván → hết thời gian, bàn mới vẫn trống, `SoundPlayer` không được gọi | ✓ |
| FR-004 AC6 | mới | W | Đặt vài quân, dựng lại app từ đầu (`SharedPreferences` giữ nguyên) → màn chính, không có ván cũ; không có khoá lưu ván | ✓ |
| FR-005 AC1 | | W | Sau mỗi nước nhãn lượt đổi X ↔ O | ✓ |
| FR-005 AC2 | | W | Provider online ném lỗi nếu bị gọi → chơi trọn ván 2 người không lỗi | ✓ |
| FR-006 AC1 | | W | Có 3 mức và đi trước/đi sau; mặc định Trung bình + đi trước | ✓ |
| FR-006 AC2 | | U | Nhiều seed: nước máy luôn là ô trống và phủ được mọi ô trống | ✓ |
| FR-006 AC3 | | U | Có nước thắng → thắng; phải chặn → chặn; còn lại → ô trống | ✓ |
| FR-006 AC4 | | U | Duyệt toàn bộ cây ván, máy đi trước và đi sau → không nhánh nào máy thua | ✓ |
| FR-006 AC5 | | W | Đồng hồ giả: chưa có nước ở 0,29 s, có nước trước 0,8 s; chạm bàn trong khoảng đó bị bỏ qua | ✓ |
| FR-006 AC6 | | W | Như FR-005 AC2 cho đấu máy 3×3 | ✓ |
| FR-007 AC1 | | W | Như FR-006 AC1 trên bàn vô hạn | ✓ |
| FR-007 AC2 | | U | Mỗi mức, thế có nước thắng ngay → luôn đi nước đó | ✓ |
| FR-007 AC3 | đổi | U | Dễ: nước luôn cách quân gần nhất ≤ 1 ô; thế người có 4 quân liền chạy 200 seed cố định → tỉ lệ chặn trong 35–65% | ✓ |
| FR-007 AC4 | đổi | U | Trung bình: thế 4 quân liền và thế "ba thoáng" → luôn chặn; thế "ba gãy" X·XX → không bắt buộc chặn (không assert) | ✓ |
| FR-007 AC5 | đổi | U | Khó với `AiLimits.depth(n)`: `infinite_puzzles.json` giải đúng ≥ 90% (must_block đúng nếu thuộc `accept`); 50 ván tự đấu với Trung bình thắng ≥ 80% | ✓ |
| FR-007 AC6 | đổi | I | Trên máy ảo chuẩn với `AiLimits.time`: AI Khó trả nước ≤ 1,5 s; trong lúc tính, cuộn bàn vẫn ra khung hình | ✓ |
| FR-007 AC7 | | W | Như FR-005 AC2 | ✓ |
| FR-007 AC8 | mới | U | Mỗi mức, máy đi trước trên bàn trống → (0,0) | ✓ |
| FR-008 AC1 | | W+S | `create_room` trả mã 6 ký tự đúng bảng chữ; màn chờ có nút sao chép và "Đang chờ đối thủ" | ✓ |
| FR-008 AC2 | đổi | S | B `join_room` → A nhận `status=playing` qua realtime; 20 lần, đạt nếu ≥ 19 lần ≤ 2 s (mạng chuẩn) | ✓ |
| FR-008 AC3 | đổi | S+W | Mã không tồn tại / đủ người / đã kết thúc → `ROOM_NOT_FOUND`/`ROOM_FULL`/`ROOM_FINISHED`; client hiện đúng 3 chữ của spec | ✓ |
| FR-008 AC4 | | S | Ván đầu: `x_player = host_id`, đến lượt chủ phòng | ✓ |
| FR-008 AC5 | đổi | S+W | Có user id ẩn danh; tên lưu và hiện lại lần mở sau; 2 người cùng tên vào được cùng phòng | ✓ |
| FR-008 AC6 | đổi | U+S | `input_cases.json` mục `codes` qua `normalizeRoomCode`/`isValidRoomCode` và qua `join_room` → khớp kỳ vọng; sai → "Mã phòng không hợp lệ" | ✓ |
| FR-008 AC7 | | W | Repository giả báo không có mạng → "Không có kết nối mạng", vẫn ở màn hiện tại | ✓ |
| FR-008 AC8 | đổi | U+S | `input_cases.json` mục `names` qua `validateDisplayName` và qua `create_room`; lỗi hiện tại ô nhập. Server đếm gần đúng | ⚠ D3 |
| FR-008 AC9 | mới | S+W | Người đang ở phòng A gọi `create_room`/`join_room` → `ALREADY_IN_ROOM`. Chữ hiển thị và hành vi sau khi tắt app chưa có trong spec | ⚠ D1 |
| FR-008 AC10 | mới | S | 2 client gọi `join_room` đồng thời (`Future.wait`) → đúng 1 thành công, 1 nhận `ROOM_FULL` | ✓ |
| FR-009 AC1 | đổi | S | A `make_move` → B nhận sự kiện; 20 lần, đạt nếu ≥ 19 lần ≤ 1 s | ✓ |
| FR-009 AC2 | | S+W | `make_move` sai lượt → server từ chối; insert thẳng vào bảng → RLS chặn; UI không nhận chạm khi không phải lượt | ✓ |
| FR-009 AC3 | | S | Ô đã có quân / ván đã xong → server từ chối | ✓ |
| FR-009 AC4 | | S | `win_cases.json` qua `make_move`; 2 client đọc cùng `result` | ✓ |
| FR-009 AC5 | đổi | W | Repository giả lỗi khi gửi → quân bị gỡ, "Gửi thất bại, thử lại"; `makeMove` chỉ được gọi 1 lần (không tự gửi lại) | ✓ |
| FR-010 AC1 | đổi | S+W | Lùi `last_seen_at` của B 10 s → A gọi `heartbeat` → `opponent_online = false`, UI hiện "Đối thủ đang offline". B heartbeat lại → trạng thái ẩn; chưa có ngưỡng thời gian cho chiều ẩn | ⚠ D7 |
| FR-010 AC2 | bỏ | — | Bỏ ở v1.1. Vẫn nên có test phủ định: người đã bị gỡ gọi `join_room` cùng mã → không vào lại được (`ROOM_FINISHED` hoặc `ROOM_NOT_FOUND`) | — |
| FR-010 AC3 | đổi | S+W | `resign` sau xác nhận → đối thủ thắng trên cả 2 client; huỷ → không gọi RPC | ✓ |
| FR-010 AC4 | đổi | S+W | `leave_room` khi đang chơi → đối thủ thắng, thấy "Đối thủ đã rời phòng"; mở Cài đặt từ màn ván → không gọi `leaveRoom`, heartbeat vẫn chạy | ✓ |
| FR-010 AC5 | | S | Cả 2 `leave_room`, hoặc chủ phòng rời khi đang chờ → dòng phòng, nước đi, presence biến mất; `join_room` mã cũ → `ROOM_NOT_FOUND` | ✓ |
| FR-010 AC6 | đổi | S | Lùi `last_seen_at` của B 65 s → A `heartbeat` → A thắng, `end_reason = leave`; lùi cả 2 → `cleanup_stale_rooms` xoá phòng. Mốc đúng 60–64 s chưa chốt trong spec | ⚠ D2 |
| FR-010 AC7 | mới | S+W | Lùi `last_seen_at` 50 s → vẫn trong phòng; app giả `paused` 50 s rồi `resumed` → tải lại bàn, đi tiếp được; heartbeat dừng khi `paused` | ⚠ D2 |
| FR-010 AC8 | mới | W+S | Server trả `NOT_A_PLAYER`/`ROOM_NOT_FOUND` khi quay lại → hiện "Bạn đã rời phòng do mất kết nối quá 60 giây" và về màn chính | ✓ |
| FR-011 AC1 | | S | Cả 2 `request_rematch` → ván mới cùng phòng, người thua cầm X | ✓ |
| FR-011 AC2 | | W | Chỉ 1 người bấm → "Đang chờ đối thủ đồng ý" | ✓ |
| FR-011 AC3 | | S | Ván trước hòa → người cầm O ván trước cầm X ván mới | ✓ |
| FR-011 AC4 | mới | S+W | Đối thủ `leave_room` sau khi ván xong (trước và trong lúc mình chờ) → nút "Chơi lại" ẩn, hiện "Đối thủ đã rời phòng", chỉ còn "Rời phòng"; gọi `request_rematch` → `OPPONENT_LEFT` | ✓ |
| FR-012 AC1 | đổi | W (+tay) | Mỗi nước được chấp nhận (mình, máy, đối thủ) → `place` đúng 1 lần. (tay) kiểu gỗ, ≤ 100 ms | ✓ |
| FR-012 AC2 | | W | Nước bị từ chối → không gọi âm thanh | ✓ |
| FR-012 AC3 | đổi | U (+tay) | `outcomeSound`: mình thắng (đấu máy, online) và mọi kết quả thắng 2 người → `win`; `win.wav` 1–2 s. (tay) vui | ✓ |
| FR-012 AC4 | đổi | U+W (+tay) | Thua, kể cả đầu hàng, rời phòng → `lose`; `lose.wav` 1–2 s. Chưa rõ người bị tính rời do mất kết nối có nghe không | ⚠ D8 |
| FR-012 AC5 | đổi | U (+tay) | Hòa → `draw` cho cả 2, khác `win`/`lose`; độ dài `draw.wav` "khoảng 1 giây" chưa có sai số | ⚠ D4 |
| FR-012 AC6 | đổi | U (+tay) | `audioContextForPlatform()` trên iOS là `ambient`. (tay) gạt nút im lặng | ✓ |
| FR-012 AC7 | | W | Không gọi `HapticFeedback` ở luồng nào (test phủ định) | ✓ |
| FR-012 AC8 | | U | `assets/sounds/CREDITS.md` có nguồn + giấy phép CC0/tương đương cho mỗi file | ✓ |
| FR-012 AC9 | mới | W | Nước cuối thắng → `playSequence([place, win])`; `SoundPlayer` giả ghi `win` bắt đầu sau khi `place` kết thúc | ✓ |
| FR-013 AC1 | | U+W | Cài đặt mới → bật; tắt → 4 âm không phát | ✓ |
| FR-013 AC2 | | W | Gạt công tắc → nước tiếp theo theo cài đặt mới | ✓ |
| FR-013 AC3 | | U | Tắt → tạo lại `AppSettings` từ `SharedPreferences` → vẫn tắt | ✓ |
| FR-014 AC1 | | W | 3 lựa chọn, mặc định "Theo hệ thống" | ✓ |
| FR-014 AC2 | | W | Đổi `platformBrightnessTestValue` khi đang mở → theme đổi | ✓ |
| FR-014 AC3 | | W | Chọn Tối, hệ thống Sáng → Tối; tải lại → Tối | ✓ |
| FR-014 AC4 | | U | Tỉ lệ tương phản các cặp màu ở 2 theme ≥ 4.5 | ✓ |
| FR-015 AC1 | | W | 3 mục: Âm thanh, Giao diện, Tên hiển thị | ✓ |
| FR-015 AC2 | đổi | W | Từ màn ván (offline và online) mở Cài đặt rồi quay lại → bàn, lượt giữ nguyên; online không gọi `leaveRoom`, heartbeat không dừng | ✓ |
| FR-015 AC3 | mới | W | Đang ở phòng, đổi tên → `OnlineRepository` giả không nhận lời gọi đổi tên; lần `createRoom` sau gửi tên mới | ✓ |
| NFR-005 | đổi | I | Bàn 300 quân, cuộn/phóng tự động trên máy ảo chuẩn → ≥ 50 khung hình/giây | ✓ |
| NFR-009 | mới | W+U | Bắt lời gọi `SystemChrome.setPreferredOrientations([portraitUp])`; đọc `AndroidManifest.xml`, `Info.plist` chỉ có portrait | ✓ |

### Trường hợp biên spec chưa nói tới

Các điểm dưới đây không làm hỏng tiêu chí nào một mình, nhưng bước 7 sẽ phải chọn một cách hiểu. Mỗi điểm có **đề xuất mặc định** (khớp plan hiện tại); Mon có thể chấp nhận cả nhóm.

| # | Trường hợp | FR | Đề xuất mặc định |
|---|---|---|---|
| E1 | Chủ phòng bấm quay lại ở **màn chờ** (chưa có đối thủ): có hỏi xác nhận không | FR-001 AC3, FR-010 AC5 | Có hỏi xác nhận (như plan §3.3a); đồng ý → rời, phòng bị xoá ngay; không tính thắng thua |
| E2 | Đối thủ đang offline (< 60 s) và đang là **lượt mình** | FR-010 AC1, FR-009 | Mình vẫn đặt quân được; server ghi nhận, đối thủ thấy khi quay lại |
| E3 | Trạng thái "Đối thủ đang offline" khi ván **đã kết thúc** (đang chờ "Chơi lại") | FR-010 AC1, FR-011 | Vẫn hiện như lúc đang chơi; quá 60 s thì chuyển sang "Đối thủ đã rời phòng" theo FR-011 AC4 |
| E4 | Người còn lại thắng vì đối thủ rời (bấm nút hoặc quá 60 s) có nghe âm thắng không | FR-012 AC3, FR-010 AC4, AC6 | Có, phát `win` như thắng thường |
| E5 | Mất kết nối đúng lúc đang gửi nước, nước tới server nhưng mất phản hồi | FR-009 AC5 | Báo "Gửi thất bại, thử lại", quân bị gỡ; khi kết nối lại, bàn tải theo server nên quân hiện lại (plan §3.3) |

## Việc cần làm nếu Không đạt

Câu hỏi đưa về bước 2 (Clarify), xếp theo mức ảnh hưởng. D1–D6 là 6 điểm plan §9.1–9.6; D7, D8 mới ở bước này. Mỗi câu có lựa chọn và **đề xuất** (plan đã dùng sẵn đề xuất, nên chọn đề xuất thì không phải đổi thiết kế).

**D1. Tắt app rồi mở lại và tạo/vào phòng mới khi server chưa gỡ khỏi phòng cũ (≤ 60 s).** (S3, FR-008 AC9, spec §8 điểm 4, plan §9.1)
- A. Từ chối, hiện "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút."; không tự rời phòng cũ sớm. **← đề xuất**
- B. Tạo/vào phòng mới thì tự rời phòng cũ ngay (đối thủ cũ thắng sớm hơn).

**D2. Sai số của mốc 60 giây (FR-010 AC6, AC7).** (S2, plan §9.2)
- A. Spec ghi: mất kết nối **dưới 60 s** thì không bao giờ bị tính rời; **quá 64 s** thì chắc chắn bị tính rời; từ 60 đến 64 s có thể chưa bị tính (tuỳ lần liên lạc cuối). Ngưỡng 75 s cho đối thủ thấy kết quả giữ nguyên. Test dùng ≤ 50 s và ≥ 65 s. **← đề xuất**
- B. Đòi đúng 60 s ± 1 s: phải gửi heartbeat mỗi 1 s (gấp 4 lần RPC, tốn pin hơn), phải sửa plan và ADR-0007.

**D3. Server đếm độ dài tên gần đúng.** (S5, FR-008 AC8, NFR-007, plan §9.3)
- A. Chấp nhận: app đếm chính xác theo ký tự người đọc thấy; server đếm gần đúng, khớp app trên mọi ca trong bộ test `input_cases.json`; ca lạ ngoài bộ này có thể lệch. **← đề xuất**
- B. Server chỉ chặn giới hạn lỏng (ví dụ ≤ 80 ký tự mã hoá), việc chặn đúng 20 chỉ ở app.

**D4. "Âm hòa dài khoảng 1 giây" (FR-012 AC5).** (S2, plan §9.4)
- A. 0,8–1,2 giây. **← đề xuất**
- B. 0,5–1,5 giây.

**D5. Luật 60 s áp dụng cả khi chủ phòng đang chờ** (ví dụ chuyển sang Zalo gửi mã) **và khi có cuộc gọi giữa ván.** (S5, plan §9.5, Phản biện 3)
- A. Áp dụng như nhau, đúng định nghĩa "Mất kết nối" ở §1.1: chủ phòng để app ở nền quá 60 s thì phòng bị xoá; nghe điện thoại quá 60 s giữa ván là thua. **← đề xuất** (giữ đơn giản; sao chép mã, gửi xong quay lại trong 1 phút)
- B. Không áp dụng ở màn chờ: phòng đang chờ giữ đến khi chủ phòng tự rời (phải sửa plan: ngoại lệ cho `waiting`, cron dọn phòng chờ theo thời hạn khác).

**D6. Khi chính mình mất mạng lúc app đang mở (ngoài lúc đặt quân).** (S3, plan §9.6, Phản biện 7)
- A. Không thêm thông báo; heartbeat lỗi thì thử lại im lặng. Ghi vào mục "Ngoài phạm vi". **← đề xuất**
- B. Hiện dòng "Đang mất kết nối…" khi heartbeat lỗi liên tiếp quá 10 s, tự ẩn khi kết nối lại (thêm 1 AC, plan sửa nhỏ).

**D7. "Đối thủ đang offline" tự ẩn sau bao lâu khi đối thủ kết nối lại (FR-010 AC1)?** (S2)
- A. Trong ≤ 15 giây kể từ khi đối thủ kết nối lại (cùng ngưỡng với chiều hiện). Plan hiện đạt ≤ 4 s + 1 RPC. **← đề xuất**
- B. Không cần ngưỡng, chỉ kiểm tra là có ẩn.

**D8. Âm thanh thua khi rời phòng (FR-012 AC4).** (S3)
- A. Bấm "Đầu hàng" → nghe `lose`. Bấm "Rời phòng"/quay lại khi đang chơi → nghe `lose` rồi về màn chính. Bị tính rời do mất kết nối quá 60 s → **không** phát âm (app đang ở nền hoặc đã tắt), chỉ hiện thông báo FR-010 AC8. **← đề xuất**
- B. Như A, nhưng rời bằng nút cũng không phát âm (về màn chính ngay).

**Các trường hợp biên E1–E5:** đề nghị Mon chấp nhận cả nhóm theo đề xuất mặc định, hoặc chỉ ra điểm muốn đổi.

## Bước tiếp theo

1. Mon (QA) trả lời D1–D8 và E1–E5 (hoặc "đồng ý toàn bộ đề xuất").
2. Bước 2 Clarify lần 3: ghi vào Clarifications, thêm các câu vào thân spec (FR-008 AC9, FR-010 AC1/AC6/AC7, FR-012 AC4/AC5, mục 6 nếu chọn D6-A), nâng spec lên v1.2, Mon (PO) duyệt.
3. Bước 3: nếu chọn toàn bộ đề xuất thì chỉ cập nhật số phiên bản spec trong plan, xoá plan §9 và chữ "chờ xác nhận" ở `contracts/online-rpc.md`; Mon (Tech lead) duyệt. Nếu chọn D2-B, D5-B hoặc D6-B thì phải sửa thiết kế.
4. Chạy lại bước 4 (lần 3) → mong đợi `result: pass` → bước 5 Tasks.

## Trả lời của Mon (QA), 2026-12-08

> Ghi lại để bước 2 dùng.

| Câu | Trả lời | Hệ quả cho bước 2 |
|---|---|---|
| D1 | **A.** Từ chối, hiện "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút."; không tự rời phòng cũ sớm | Thêm vào FR-008 AC9 (chữ thông báo, trường hợp tắt app rồi mở lại trong 60 s) |
| D2 | **A.** Dưới 60 s không bao giờ bị tính rời; quá 64 s chắc chắn bị tính rời; 60–64 s có thể chưa; ngưỡng 75 s giữ nguyên | Sửa FR-010 AC6, AC7 (và thuật ngữ "Rời phòng" ở §1.1) |
| D3 | **A.** App đếm chính xác; server đếm gần đúng, khớp app trên mọi ca của `input_cases.json` | Ghi vào FR-008 AC8 hoặc NFR-007 |
| D4 | **A.** Âm hòa dài 0,8–1,2 giây | Sửa FR-012 AC5 |
| D5 | **A.** Luật 60 s áp dụng cả ở màn chờ và khi có cuộc gọi giữa ván | Ghi rõ ở thuật ngữ "Mất kết nối" / FR-010 AC6 (gồm màn chờ: phòng bị xoá) |
| D6 | **A.** Không thông báo khi chính mình mất mạng; heartbeat lỗi thì thử lại im lặng | Thêm 1 dòng vào mục 6 "Ngoài phạm vi" |
| D7 | **A.** "Đối thủ đang offline" tự ẩn trong ≤ 15 giây sau khi đối thủ kết nối lại | Sửa FR-010 AC1 |
| D8 | **A.** Đầu hàng → `lose`; rời bằng nút → `lose` rồi về màn chính; bị tính rời do mất kết nối → không phát âm, chỉ hiện thông báo FR-010 AC8 | Sửa FR-012 AC4 |
| E1–E5 | **Đồng ý cả nhóm** theo đề xuất mặc định | Bước 2 ghi những điểm cần thiết vào thân spec (E1 → FR-001 AC3/FR-010 AC5; E2, E3 → FR-010 AC1; E4 → FR-012 AC3; E5 → FR-009 AC5) |

**Đủ câu trả lời (2026-12-08).** Kết quả lần chạy 2 vẫn là `fail` cho spec v1.1. Bước tiếp theo: bước 2 Clarify lần 3 với input `spec.md` + `checklist.md` (mục này) → spec v1.2; bước 3 chỉ đồng bộ số phiên bản và xoá plan §9 / chữ "chờ xác nhận" ở `contracts/online-rpc.md` (mọi câu chọn đề xuất nên không đổi thiết kế); rồi chạy lại bước 4 lần 3.
