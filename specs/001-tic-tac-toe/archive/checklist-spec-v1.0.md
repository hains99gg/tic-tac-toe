---
feature: 001-tic-tac-toe
result: fail             # pass | fail
reviewed_by: Mon (QA)
date: 2026-12-08
inputs: constitution.md v0.1, spec.md v1.0 (approved), plan.md (approved 2026-12-08), checklist-template.md
---

# Checklist: App Tic-tac-toe (iOS + Android)

> Bước 4 của quy trình SDD. AI đóng vai kỹ sư QA, chỉ đọc constitution, spec, plan và template (prompt `04-checklist.md`).
> **Không sửa spec hay plan**, chỉ báo cáo. Có mục **Không đạt** → `result: fail` → quay lại bước 2 (Clarify).

## Tóm tắt

- **Kết quả: fail.** 5/7 tiêu chí spec, 0/3 tiêu chí plan và 1/2 tiêu chí kiểm thử Không đạt (S2, S3, S5, S6, S7, T1).
- Không có lỗi lớn: spec đủ FR, đủ AC, plan truy vết đủ. Các mục Không đạt đến từ **10 câu hỏi** (mục "Việc cần làm"), trong đó 5 câu là 5 điểm plan §9 đã nêu, 5 câu mới phát hiện ở bước này. Mỗi câu có đề xuất.
- Đã phác thảo test cho **75/75 AC**: 61 AC phác thảo trọn, 13 AC phác thảo được nhưng phụ thuộc câu trả lời, 1 AC không tự động được (FR-012 AC6).
- Nếu Mon đồng ý toàn bộ đề xuất: bước 2 sửa spec thành v1.1 (ghi vào Clarifications và thân spec), bước 3 chỉ đồng bộ lại plan (plan đã dùng sẵn các đề xuất này), rồi chạy lại bước 4 nhanh.

## Spec

| # | Tiêu chí | Đạt | Ghi chú (trích dẫn spec) |
|---|---|---|---|
| S1 | Mỗi FR có ít nhất một acceptance criteria | [x] | FR-001 → FR-015 đều có mục AC trong §4, tổng 75 AC; ít nhất 2 AC mỗi FR (FR-005, FR-015 có 2). |
| S2 | Acceptance criteria đo được, không dùng từ mơ hồ | [ ] | Còn từ chưa có con số hoặc định nghĩa: FR-009 AC1 "trong ≤ 1 giây **(mạng bình thường)**" (C6); FR-007 AC6 và NFR-005 "**máy ảo Android tầm trung**" (C5); FR-008 AC3 "báo lỗi **rõ ràng**" (không nêu nội dung, C9); FR-007 AC4 "3 quân liền **thoáng 2 đầu**" và AC3 "**50% khả năng** chặn" (không nêu sai số cho phép) (C8); FR-007 AC5 "nhìn trước **nhiều nước**", "thế cờ chiến thuật mẫu" (C8); FR-012 AC1 "**kiểu quân cờ gỗ**", AC3 "**vui vẻ**", AC4 "**buồn**" là cảm nhận (C7). Các từ còn lại đều có số: FR-003 AC5 "20 đến 80 điểm ảnh", FR-006 AC5 "0,3–0,8 giây", FR-014 AC4 "≥ 4.5:1". |
| S3 | Có trường hợp lỗi / biên cho mỗi FR quan trọng | [ ] | Đa số FR có AC lỗi (FR-002 AC2/AC5, FR-003 AC6/AC8, FR-008 AC3/AC6–AC8, FR-009 AC2/AC3/AC5, FR-010). Thiếu: FR-011 không nói khi đối thủ **đã rời phòng** hoặc rời trong lúc đang chờ "Chơi lại" (C3); FR-010 AC1 không nói đối thủ offline **bao lâu** thì hiện trạng thái, và ván đứng yên vô thời hạn nếu đối thủ không quay lại (C4); FR-007 AC3 "cách quân gần nhất tối đa 1 ô" không có nghĩa khi bàn trống (C10). Danh sách đầy đủ ở mục "Trường hợp biên". |
| S4 | Mục "Ngoài phạm vi" rõ ràng | [x] | §6 liệt kê cụ thể: tài khoản, bảng xếp hạng, chat, ghép trận, quảng cáo, store, đa ngôn ngữ, rung, undo, lịch sử/tỉ số, hẹn giờ, luật chặn 2 đầu. Khớp với FR-002 AC6, FR-004 AC4, FR-012 AC7. |
| S5 | Không còn câu hỏi mở | [ ] | §7 ghi "Không còn câu hỏi mở", nhưng plan §9 đã phải dùng giá trị đề xuất cho 5 điểm spec chưa nói (plan §9.1–9.5), và bước này tìm thêm 5 điểm. Trên thực tế vẫn còn câu hỏi mở (C1–C10). |
| S6 | Không có yêu cầu mâu thuẫn nhau | [ ] | (1) FR-010 AC4 "một người bấm Rời phòng **(hoặc thoát màn ván)** → tính như đầu hàng" mâu thuẫn với FR-010 AC2 "tôi **tắt app rồi mở lại** … vào lại … chơi tiếp" nếu tắt app được hiểu là thoát màn ván (C1, plan §9.2). (2) FR-001 AC2 "Given đã chọn một chế độ, When tiếp tục, Then **được chọn loại bàn** 3×3 hoặc Vô hạn trước khi vào ván" không đúng với người **vào phòng** online, vì loại bàn do chủ phòng chọn ở FR-008 AC1 (C2). (3) Nhỏ: bảng "Lịch sử thay đổi" có dòng 0.4 nằm sau dòng 1.0 (plan §9.6), chỉ là thứ tự, bước 2 sửa luôn, không cần hỏi. |
| S7 | Yêu cầu phi chức năng có con số cụ thể | [ ] | NFR-001 (API 26, iOS 13), NFR-003 (0đ), NFR-005 (300 quân, ≥ 50 khung hình/giây) có số. Nhưng NFR-005 đo trên "**máy ảo Android tầm trung**" chưa có cấu hình, nên cùng một code có thể đạt trên máy này và trượt trên máy khác (C5, plan §9.4). |

## Plan

| # | Tiêu chí | Đạt | Ghi chú (trích dẫn plan) |
|---|---|---|---|
| P1 | Mỗi FR có phần thiết kế tương ứng | [x] | Plan §11 "Truy vết" có đủ FR-001 → FR-015 và NFR-001 → NFR-008, mỗi dòng trỏ tới mục thiết kế cụ thể (§3.4 bàn vô hạn, §3.5 AI, §3.6 âm thanh, `make_move`, `leave_room`, `request_rematch`…). Hai chỗ plan chưa có thiết kế vì spec chưa nói: chọn bàn khi vào phòng (C2) và chữ thông báo kết quả online (biên B3). |
| P2 | Tuân thủ constitution | [x] | Modular monolith, module chỉ gọi nhau qua API công khai (plan §3.1, constitution §2); PostgreSQL (Supabase); 6 ADR (constitution §2); không thêm dependency ngoài danh sách đã duyệt Q10 (plan §4, constitution §3); secret trong `env.json` gitignore (plan §3.8, constitution §5); kiểm tra input ở client và server (NFR-007, constitution §5); migration + rollback (plan §6); tên test `test_FR_xxx_ACy_...` (plan §3.10, constitution §6); plan ghi điểm chưa rõ vào §9 thay vì tự quyết (constitution §7). Lưu ý: constitution v0.1 còn trống mục 1 (quy mô, đặc thù), 3, 4; plan §10 đã đề xuất nội dung, việc này của Mon (Tech lead), không chặn bước 4. |
| P3 | Có migration / rollback nếu đổi schema | [x] | Plan §6: `0001_init.sql`, `0002_cron.sql`, mỗi file có file down trong `supabase/rollback/`, rollback theo thứ tự ngược, áp dụng trên `ttt-test` trước `ttt-dev`, sửa hàm bằng migration mới có bản cũ trong file down; rollback app bằng tag git. |

## Khả năng kiểm thử

| # | Tiêu chí | Đạt | Ghi chú |
|---|---|---|---|
| T1 | Mỗi acceptance criteria có thể viết thành test tự động | [ ] | Phác thảo được 74/75 AC (bảng bên dưới). **FR-012 AC6** (máy ở chế độ im lặng iOS thì không phát tiếng) không test tự động được; plan §3.10 cũng ghi đây là "kiểm tra tay duy nhất", chỉ test tự động được việc audio context là `ambient`. Phần cảm nhận của FR-012 AC1/AC3/AC4/AC5 ("kiểu gỗ", "vui vẻ", "buồn") cũng chỉ nghe tay được. Điều này trái với spec §1 "mọi acceptance criteria có test tự động" và NFR-008, nên cần Mon chấp nhận ngoại lệ (C7). 9 AC khác phác thảo được nhưng ngưỡng hay định nghĩa phụ thuộc C1, C2, C4, C5, C6, C8. |
| T2 | Dữ liệu test cần thiết đã rõ | [x] | Plan §3.10 và §3.2: `test/fixtures/win_cases.json` (thắng/hòa chạy qua cả Dart và `make_move`), `infinite_puzzles.json` (≥ 20 thế cờ FR-007 AC5), `Random` có seed và `AiLimits` cho AI, đồng hồ giả của `flutter_test`, `SharedPreferences.setMockInitialValues`, `OnlineRepository` và `SoundService` giả (mocktail), project Supabase `ttt-test` + `env.test.json`, gọi thẳng `cleanup_stale_rooms(interval)`. Lưu ý: nội dung 20 thế cờ do bước 7 soạn và khoá cùng bộ test; cách chấm "giải đúng" cần chốt ở C8. |

### Phác thảo test cho từng AC

Ký hiệu: ✓ phác thảo trọn được; ⚠ phác thảo được nhưng cần câu trả lời Cx; ✗ không tự động được. Lớp: U = unit Dart thuần, W = widget test, S = test server gọi RPC thật trên `ttt-test`, I = `integration_test` trên emulator.

| AC | Lớp | Phác thảo test | |
|---|---|---|---|
| FR-001 AC1 | W | Mở app → tìm thấy 3 nút "Đấu với máy", "2 người cùng máy", "Chơi online" và nút Cài đặt | ✓ |
| FR-001 AC2 | W | Chọn "2 người cùng máy" → thấy lựa chọn "3×3" và "Vô hạn"; chọn xong mới vào màn ván. Với "Chơi online → Vào phòng" chưa biết có hỏi bàn hay không | ⚠ C2 |
| FR-001 AC3 | W | Trong ván bấm quay lại → có hộp xác nhận; xác nhận → về màn chính | ✓ |
| FR-002 AC1 | U | Ván 3×3 mới có `turn == X` | ✓ |
| FR-002 AC2 | U+W | Đặt vào ô đã có quân → bị từ chối, lượt không đổi; `SoundService` giả không được gọi | ✓ |
| FR-002 AC3 | U | Chạy 8 đường thắng (fixture) → kết quả thắng đúng người, đúng đường | ✓ |
| FR-002 AC4 | U | Chuỗi 9 nước không ai thắng → hòa | ✓ |
| FR-002 AC5 | U | Sau khi có người thắng, đặt vào ô trống → bị từ chối | ✓ |
| FR-002 AC6 | W | Trên màn ván của cả 3 chế độ không tìm thấy nút/thao tác đi lại (test phủ định) | ✓ |
| FR-003 AC1 | U+W | Ván vô hạn mới `turn == X`; tâm vùng nhìn trùng ô (0,0) | ✓ |
| FR-003 AC2 | U | 5 quân liền theo 4 hướng (ngang, dọc, 2 chéo), quân cuối ở đầu và ở giữa → thắng | ✓ |
| FR-003 AC3 | U | Lấp khoảng trống tạo 6 và 7 quân liền → thắng | ✓ |
| FR-003 AC4 | U | 4 quân liền (và 4 quân có khe) → chưa thắng | ✓ |
| FR-003 AC5 | W | Vuốt 1 ngón → ma trận dịch chuyển đổi; chụm/mở 2 ngón → cỡ ô luôn trong 20–80 px | ✓ |
| FR-003 AC6 | W | Vuốt qua nhiều ô → không có quân nào được đặt | ✓ |
| FR-003 AC7 | W | Đặt quân, cuộn đi xa, bấm "Về nước cuối" → ô vừa đặt nằm trong vùng nhìn | ✓ |
| FR-003 AC8 | U | (10 001, 0) và (0, −10 001) bị từ chối; (10 000, −10 000) được nhận (xem biên B10) | ✓ |
| FR-004 AC1 | W | Có người thắng → đường thắng được tô (kiểm qua key/painter) và hiện đúng chữ kết quả theo chế độ | ✓ (chữ online: C9) |
| FR-004 AC2 | W | Ván kết thúc → "Ván mới" → bàn trống, cùng chế độ, cùng loại bàn | ✓ |
| FR-004 AC3 | W | Đang chơi offline bấm "Ván mới" → có hộp xác nhận; huỷ → bàn giữ nguyên; đồng ý → bàn trống | ✓ |
| FR-004 AC4 | W | Sau nhiều ván không có widget tỉ số; `SharedPreferences` không có khoá lịch sử | ✓ |
| FR-005 AC1 | W | Sau mỗi nước, nhãn lượt đổi X ↔ O | ✓ |
| FR-005 AC2 | W | Provider online ném lỗi nếu bị gọi → chơi trọn ván 2 người không lỗi (chứng minh không đụng mạng) | ✓ |
| FR-006 AC1 | W | Màn chọn có 3 mức và đi trước/đi sau; mặc định Trung bình + đi trước | ✓ |
| FR-006 AC2 | U | Với nhiều seed, nước của máy luôn là ô trống và phủ được mọi ô trống | ✓ |
| FR-006 AC3 | U | Thế có nước thắng → đi nước thắng; thế phải chặn → chặn; thế còn lại → ô trống | ✓ |
| FR-006 AC4 | U | Duyệt toàn bộ cây ván, máy đi trước và đi sau → không có nhánh nào máy thua | ✓ |
| FR-006 AC5 | W | Đồng hồ giả: chưa có nước ở 0,29 s, có nước trước 0,8 s; chạm bàn trong khoảng đó bị bỏ qua | ✓ |
| FR-006 AC6 | W | Như FR-005 AC2 cho chế độ đấu máy | ✓ |
| FR-007 AC1 | W | Như FR-006 AC1 trên bàn vô hạn | ✓ |
| FR-007 AC2 | U | Mỗi mức, thế có nước thắng ngay → luôn đi nước đó | ✓ |
| FR-007 AC3 | U | Dễ: nước luôn cách quân gần nhất ≤ 1 ô; chặn khi người có 4 quân liền khoảng 50% qua N lần chạy có seed. Chưa có sai số cho phép | ⚠ C8 |
| FR-007 AC4 | U | Trung bình: thế 4 quân liền và thế "ba thoáng" → luôn chặn. Chưa định nghĩa "ba thoáng" (có tính ba gãy X·XX không) | ⚠ C8 |
| FR-007 AC5 | U | Khó: bộ ≥ 20 thế cờ → giải đúng ≥ 90%; 50 ván tự đấu với Trung bình → thắng ≥ 80%. Chưa chốt chạy theo độ sâu hay thời gian, và cách chấm thế "phải chặn" | ⚠ C8 |
| FR-007 AC6 | I | Đo thời gian AI Khó ≤ 1,5 s và khung hình khi cuộn trong lúc AI tính. Chưa có cấu hình máy ảo | ⚠ C5 |
| FR-007 AC7 | W | Như FR-005 AC2 | ✓ |
| FR-008 AC1 | W+S | `create_room` trả mã 6 ký tự đúng bảng chữ; màn có nút sao chép và chữ "Đang chờ đối thủ" | ✓ |
| FR-008 AC2 | S | Client B `join_room` → client A nhận `status=playing` qua realtime trong ≤ 2 s. Phụ thuộc chất lượng mạng lúc chạy | ⚠ C6 |
| FR-008 AC3 | S+W | Mã không tồn tại / phòng đủ 2 người / phòng đã kết thúc → 3 mã lỗi; client hiện thông báo (nội dung: C9) | ✓ |
| FR-008 AC4 | S | Ván đầu: `host` cầm X, đến lượt `host` | ✓ |
| FR-008 AC5 | S+W | Đăng nhập ẩn danh có user id; tên hiển thị lưu và hiện lại lần mở sau | ✓ |
| FR-008 AC6 | U+S | `normalizeRoomCode("ab3x9k")` → "AB3X9K"; chuỗi sai bị chặn ở client; gọi thẳng RPC với mã sai → server từ chối | ✓ |
| FR-008 AC7 | W | Repository giả ném lỗi mạng → hiện "Không có kết nối mạng", vẫn ở màn hiện tại | ✓ |
| FR-008 AC8 | U+W | Tên 0 ký tự và 21 ký tự bị từ chối, 1 và 20 được nhận; lỗi hiện tại ô nhập (tên toàn dấu cách: B1) | ✓ |
| FR-009 AC1 | S | A `make_move` → B nhận sự kiện trong ≤ 1 s. "Mạng bình thường" chưa định nghĩa | ⚠ C6 |
| FR-009 AC2 | S+W | Gọi `make_move` khi không phải lượt → server từ chối; insert thẳng vào bảng → RLS chặn; UI không cho chạm khi không phải lượt | ✓ |
| FR-009 AC3 | S | Ô đã có quân / ván đã xong → server từ chối | ✓ |
| FR-009 AC4 | S | `win_cases.json` chạy qua `make_move`; cả 2 client đọc cùng `result` | ✓ |
| FR-009 AC5 | W | Repository giả lỗi khi gửi → quân bị gỡ, hiện "Gửi thất bại, thử lại" | ✓ |
| FR-010 AC1 | W+S | Presence giả báo đối thủ rời → hiện "Đối thủ đang offline". Chưa có thời hạn phải hiện | ⚠ C4 |
| FR-010 AC2 | S+W | Client A ngắt rồi `join_room` lại cùng danh tính → nhận đúng bàn hiện tại, đi tiếp được | ✓ |
| FR-010 AC3 | S+W | `resign` sau xác nhận → đối thủ thắng, cả 2 client thấy ván kết thúc | ✓ |
| FR-010 AC4 | S+W | `leave_room` khi đang chơi → đối thủ thắng, thấy "Đối thủ đã rời phòng". Chưa rõ thao tác nào là "thoát màn ván" | ⚠ C1 |
| FR-010 AC5 | S | Cả 2 `leave_room` (và chủ phòng rời khi đang chờ) → dòng phòng và nước đi biến mất; `join_room` mã cũ → "không tồn tại" | ✓ |
| FR-010 AC6 | S | Gọi `cleanup_stale_rooms` với khoảng im lặng đã quá hạn → phòng bị xoá (bản thân job cron không test tự động, xem plan §7.3) | ✓ |
| FR-011 AC1 | S | Cả 2 `request_rematch` → ván mới cùng phòng, người thua cầm X | ✓ |
| FR-011 AC2 | W | Chỉ 1 người bấm → hiện "Đang chờ đối thủ đồng ý" | ✓ |
| FR-011 AC3 | S | Ván trước hòa → người cầm O ván trước cầm X ván mới | ✓ |
| FR-012 AC1 | W (+tay) | Mỗi nước được chấp nhận (của mình, máy, đối thủ) → `place` được gọi đúng 1 lần. Trễ ≤ 100 ms và "kiểu gỗ" chỉ đo/nghe trên máy thật | ⚠ C7 |
| FR-012 AC2 | W | Nước bị từ chối → không gọi âm thanh | ✓ |
| FR-012 AC3 | U (+tay) | Bảng `outcomeSound`: thắng (đấu máy, online) và mọi kết quả thắng ở 2 người cùng máy → `win`; file `win` dài 1–2 s. "Vui vẻ" chỉ nghe tay | ⚠ C7 |
| FR-012 AC4 | U (+tay) | Thua, kể cả do đầu hàng/rời phòng → `lose`; file dài 1–2 s. "Buồn" chỉ nghe tay | ⚠ C7 |
| FR-012 AC5 | U (+tay) | Hòa → `draw` cho cả 2 người, khác `win`/`lose`; file dài khoảng 1 s | ⚠ C7 |
| FR-012 AC6 | tay | Chỉ test tự động được audio context iOS là `ambient`; việc "không ép phát tiếng" phải gạt nút im lặng trên máy thật | ✗ C7 |
| FR-012 AC7 | W | Không gọi `HapticFeedback` ở bất kỳ luồng nào (test phủ định) | ✓ |
| FR-012 AC8 | U | Đọc `assets/sounds/CREDITS.md`: mỗi file âm thanh có dòng nguồn + giấy phép CC0/tương đương | ✓ |
| FR-013 AC1 | U+W | Cài đặt mới → âm thanh bật; tắt công tắc → cả 4 âm không phát | ✓ |
| FR-013 AC2 | W | Gạt công tắc → nước tiếp theo đã theo cài đặt mới | ✓ |
| FR-013 AC3 | U | Tắt → tạo lại `AppSettings` từ `SharedPreferences` → vẫn tắt | ✓ |
| FR-014 AC1 | W | Màn Cài đặt có 3 lựa chọn, mặc định "Theo hệ thống" | ✓ |
| FR-014 AC2 | W | Đổi `platformBrightnessTestValue` khi app đang mở → theme đổi theo | ✓ |
| FR-014 AC3 | W | Chọn Tối, hệ thống Sáng → vẫn Tối; tải lại → vẫn Tối | ✓ |
| FR-014 AC4 | U | Tính tỉ lệ tương phản các cặp màu chữ/nền, quân X/O/nền bàn ở cả 2 theme → ≥ 4.5 | ✓ |
| FR-015 AC1 | W | Màn Cài đặt có 3 mục: Âm thanh, Giao diện, Tên hiển thị | ✓ |
| FR-015 AC2 | W | Từ màn ván mở Cài đặt rồi quay lại → bàn và lượt giữ nguyên | ✓ |
| NFR-005 | I | Bàn 300 quân, cuộn/phóng tự động, đo khung hình ≥ 50/giây. Chưa có cấu hình máy ảo | ⚠ C5 |

### Trường hợp biên spec chưa nói tới

Các điểm dưới đây không làm hỏng tiêu chí nào một mình, nhưng bước 7 sẽ phải chọn một cách hiểu nếu spec không nói. Mỗi điểm có **đề xuất mặc định**; Mon có thể chấp nhận cả nhóm.

| # | Trường hợp | FR | Đề xuất mặc định |
|---|---|---|---|
| B1 | Tên hiển thị toàn dấu cách, có dấu cách đầu/cuối, emoji (đếm 20 ký tự thế nào), trùng tên với đối thủ | FR-008 AC8 | Cắt dấu cách 2 đầu rồi mới kiểm tra; đếm theo ký tự người đọc thấy (emoji = 1); cho phép trùng tên |
| B2 | Nhập mã phòng có dấu cách/gạch nối, hoặc gõ các ký tự bị loại (0, O, 1, I) | FR-008 AC6 | Tự bỏ dấu cách và gạch nối; ký tự bị loại hoặc độ dài khác 6 → báo "Mã phòng không hợp lệ" |
| B3 | Chữ kết quả ván online khi thua (FR-004 AC1 chỉ liệt kê "Bạn thắng", "Máy thắng") | FR-004 AC1 | Online: "Bạn thắng" / "Bạn thua" / "Hòa"; đấu máy: "Bạn thắng" / "Máy thắng" / "Hòa"; 2 người: "X thắng" / "O thắng" / "Hòa" |
| B4 | Nội dung 3 lỗi vào phòng | FR-008 AC3 | "Không tìm thấy phòng", "Phòng đã đủ người", "Phòng đã kết thúc" |
| B5 | "Ván mới" ở chế độ đấu máy giữ mức khó và bên đi trước không | FR-004 AC2, FR-006 AC1 | Giữ nguyên mức và bên đã chọn |
| B6 | Bấm "Ván mới" hoặc quay lại khi máy đang tính nước | FR-004 AC3, FR-001 AC3 | Huỷ nước máy đang tính, không phát âm thanh của nước đó |
| B7 | Tắt app giữa ván offline thì mở lại có khôi phục không | FR-004 AC4 | Không khôi phục, mở lại là màn chính |
| B8 | Âm đặt quân và âm kết quả của nước cuối: phát cùng lúc hay nối tiếp | FR-012 | Phát `place` trước, âm kết quả ngay sau |
| B9 | "Về nước cuối" khi bàn chưa có quân | FR-003 AC7 | Ẩn hoặc làm mờ nút |
| B10 | Toạ độ ±10 000 tính cả biên không; cuộn bàn ra ngoài vùng này | FR-003 AC8 | Tính cả biên (−10 000 và 10 000 đặt được); không cho cuộn quá vùng này |
| B11 | Xoay ngang màn hình, máy tính bảng | — | Chỉ màn hình dọc; máy tính bảng chạy như điện thoại |
| B12 | "Gửi thất bại, thử lại": app tự gửi lại hay người chơi tự đặt lại | FR-009 AC5 | Người chơi tự chạm lại ô; app không tự gửi lại |
| B13 | Đổi tên hiển thị trong Cài đặt khi đang ở trong phòng | FR-015 AC1, FR-008 AC5 | Áp dụng cho phòng tạo/vào sau, không đổi tên trong phòng đang chơi |
| B14 | Đang ở một phòng lại tạo hoặc vào phòng khác | FR-008 | Không cho: phải rời phòng hiện tại trước (màn online chỉ có 1 phòng) |
| B15 | Bấm huỷ ở hộp xác nhận rời ván / đầu hàng | FR-001 AC3, FR-010 AC3 | Ở lại ván, không đổi gì |
| B16 | 2 người cùng lúc vào một phòng đang chờ | FR-008 AC3 | Một người vào được, người kia nhận lỗi "Phòng đã đủ người" (chỉ cần thêm test, không đổi spec) |

## Việc cần làm nếu Không đạt

Câu hỏi đưa về bước 2 (Clarify), xếp theo mức ảnh hưởng. Mỗi câu có lựa chọn và **đề xuất**. C1, C3, C5, C8, C10 là 5 điểm plan §9.1–9.5; plan §9.6 (thứ tự bảng lịch sử) bước 2 sửa luôn, không cần hỏi.

**C1. "Thoát màn ván" trong FR-010 AC4 gồm những thao tác nào?** (S6, plan §9.2)
- A. Chỉ nút "Rời phòng" và nút quay lại có xác nhận. Mở Cài đặt, đưa app xuống nền, khoá màn hình, app bị tắt thì **không** tính là rời (vào lại được theo AC2). **← đề xuất**
- B. Như A, cộng thêm: đưa app xuống nền quá 60 giây cũng tính là rời.
- C. Mọi cách rời màn ván (kể cả tắt app) đều tính là rời; bỏ AC2.

**C2. Người vào phòng online có phải chọn loại bàn không?** (S6, FR-001 AC2 và FR-008 AC1)
- A. Không. FR-001 AC2 áp dụng cho đấu máy, 2 người cùng máy và **Tạo phòng**; người **Vào phòng** dùng loại bàn của phòng và thấy loại bàn đó trên màn ván. **← đề xuất**
- B. Có, và nếu chọn khác loại bàn của phòng thì báo lỗi.

**C3. Khi đối thủ đã rời phòng (trước hoặc trong lúc chờ "Chơi lại") thì sao?** (S3, FR-011, plan §9.3)
- A. Ẩn nút "Chơi lại", hiện "Đối thủ đã rời phòng"; người còn lại chỉ có thể rời phòng. Nếu đang chờ đồng ý mà đối thủ rời thì cũng chuyển sang trạng thái này. **← đề xuất**
- B. Người còn lại thành chủ phòng mới, phòng quay về "Đang chờ đối thủ" với cùng mã.

**C4. Đối thủ mất kết nối giữa ván: bao lâu thì hiện trạng thái, và ván chờ đến bao giờ?** (S3, FR-010 AC1)
- A. Hiện "Đối thủ đang offline" trong ≤ 60 giây sau khi đối thủ mất kết nối, tự ẩn khi đối thủ quay lại. Ván **chờ vô thời hạn**; người còn lại tự quyết đợi hay Đầu hàng/Rời phòng (khớp mục Ngoài phạm vi "không hẹn giờ"). **← đề xuất**
- B. Như A, nhưng đối thủ offline quá 3 phút thì người còn lại được tính thắng.

**C5. "Máy ảo Android tầm trung" là cấu hình nào?** (S2, S7, NFR-005, FR-007 AC6, plan §9.4)
- A. Pixel 6, Android 14 (API 34), 4 GB RAM, bật tăng tốc phần cứng, chạy trên máy Mac của Mon; test hiệu năng chỉ tính trên cấu hình này. **← đề xuất**
- B. Cấu hình như A nhưng chạy trên máy Windows công ty.
- C. Bỏ ngưỡng số, chỉ kiểm tra tay "mượt".

**C6. "Mạng bình thường" khi đo ≤ 1 giây (FR-009 AC1) và ≤ 2 giây (FR-008 AC2) là gì?** (S2)
- A. Wi-Fi ổn định tới project Supabase `ttt-test`; đo 20 lần trong test server, **ít nhất 19/20 lần** đạt ngưỡng (bỏ 1 lần do mạng). **← đề xuất**
- B. Như A nhưng phải 20/20 lần.
- C. Không đo tự động; kiểm tra tay bằng 2 máy.

**C7. Chấp nhận kiểm tra tay cho phần cảm nhận âm thanh và chế độ im lặng iOS không?** (T1, FR-012 AC1/AC3–AC6, spec §1, NFR-008)
- A. Có. Test tự động kiểm tra: đúng âm nào được gọi, độ dài file, công tắc, audio context `ambient`. Phần "kiểu gỗ / vui / buồn / trung tính", trễ ≤ 100 ms và nút im lặng iOS do Mon nghe thử 1 lần trên máy thật, ghi kết quả vào báo cáo Converge. Spec ghi rõ ngoại lệ này ở NFR-008. **← đề xuất**
- B. Không, bỏ các yêu cầu cảm nhận khỏi AC, chỉ giữ phần đo được.

**C8. Cách đo AI vô hạn (FR-007 AC3–AC5)?** (S2, T1, plan §9.5)
- a) Test tỉ lệ ở AC5 (90% thế cờ, 80% thắng 50 ván) chạy với **độ sâu cố định** để nhanh và lặp lại được; một test riêng kiểm tra AI Khó trả nước trong giới hạn thời gian. **← đề xuất** (khác: chạy đúng giới hạn thời gian thật, có thể mất 30+ phút)
- b) Thế "phải chặn" tính là giải đúng nếu nước của máy nằm trong **mọi nước chặn được** (có thể nhiều ô). **← đề xuất**
- c) AC3 "50%": chạy 200 lần có seed, chấp nhận 35–65%. **← đề xuất**
- d) AC4 "3 quân liền thoáng 2 đầu" = 3 quân liền nhau (không tính ba gãy X·XX), 2 ô ở 2 đầu đều trống. **← đề xuất** (khác: tính cả ba gãy)

**C9. Chữ hiển thị cho lỗi vào phòng và kết quả ván online?** (S2, FR-008 AC3 "báo lỗi rõ ràng", FR-004 AC1 thiếu chữ khi thua online)
- A. Dùng đúng chữ ở biên B3 và B4: lỗi vào phòng "Không tìm thấy phòng" / "Phòng đã đủ người" / "Phòng đã kết thúc"; online "Bạn thắng" / "Bạn thua" / "Hòa". Test so khớp đúng chữ. **← đề xuất**
- B. Không chốt chữ, test chỉ kiểm tra 3 lỗi hiện 3 thông báo khác nhau.

**C10. AI vô hạn đi trước trên bàn trống đặt ở đâu?** (S3, FR-007 AC3, plan §9.1)
- A. Mọi mức đặt ở (0,0). **← đề xuất**
- B. Dễ đặt ngẫu nhiên trong vùng 3×3 quanh (0,0); Trung bình và Khó đặt ở (0,0).

**Các trường hợp biên B1–B16:** đề nghị Mon chấp nhận cả nhóm theo đề xuất mặc định, hoặc chỉ ra điểm muốn đổi. Bước 2 ghi những điểm cần thiết vào thân spec.

## Bước tiếp theo

1. Mon (QA) trả lời C1–C10 và B1–B16 (hoặc "đồng ý toàn bộ đề xuất").
2. Bước 2 Clarify: ghi vào Clarifications, sửa thân spec, sửa thứ tự bảng lịch sử, nâng spec lên v1.1, Mon (PO) duyệt.
3. Bước 3: đồng bộ plan với spec v1.1 (plan đã dùng sẵn đề xuất C1, C3, C5, C8a, C10 nên thay đổi nhỏ), Mon (Tech lead) duyệt.
4. Chạy lại bước 4 → mong đợi `result: pass` → bước 5 Tasks.

## Trả lời của Mon (QA), 2026-12-08

> Ghi lại để bước 2 dùng. Câu chưa có dòng ở đây là chưa trả lời.

| Câu | Trả lời | Hệ quả cho bước 2 |
|---|---|---|
| C1 | **C. Mọi cách rời màn ván** (kể cả tắt app) đều tính là rời phòng → thua | Bỏ FR-010 AC2 (vào lại phòng); sửa FR-010 AC4 và AC6. Mở Cài đặt vẫn không tính là rời vì FR-015 AC2 yêu cầu không mất ván (chờ Mon xác nhận cùng câu hỏi về đưa app xuống nền) |
| C1 thêm | **Đưa app xuống nền quá 60 giây** tính là rời phòng → thua; dưới 60 giây vẫn chơi tiếp. Mở Cài đặt không tính | Thêm AC mới cho FR-010; ảnh hưởng C4 (đối thủ offline) và FR-010 AC6 |
| C2 | **A. Không**: người vào phòng dùng loại bàn của phòng | Sửa FR-001 AC2: áp dụng cho đấu máy, 2 người cùng máy và Tạo phòng; màn ván online hiện loại bàn |
| C3 | **A.** Đối thủ đã rời → ẩn "Chơi lại", hiện "Đối thủ đã rời phòng", chỉ còn nút Rời phòng | Thêm AC cho FR-011 |
| C4 | **A.** Hiện "Đối thủ đang offline" trong ≤ 15 giây; mất kết nối quá 60 giây (tắt app, mất mạng, ở nền) tính là rời phòng → đối thủ thắng | Sửa FR-010 AC1, AC6; plan phải đổi heartbeat 20 s / ngưỡng 90 s / cron mỗi phút cho kịp 60 giây (bước 3) |
| C5 | **A.** Pixel 6, Android 14 (API 34), 4 GB RAM, bật tăng tốc phần cứng, chạy trên Mac | Ghi cấu hình vào NFR-005 và FR-007 AC6 |
| C6 | **A.** Wi-Fi ổn định tới project `ttt-test`, đo 20 lần, đạt nếu ≥ 19/20 lần trong ngưỡng | Sửa FR-008 AC2, FR-009 AC1 |
| C7 | **A.** Test tự động (âm nào được gọi, độ dài file, công tắc, audio context `ambient`) + Mon nghe tay 1 lần trên máy thật, ghi vào báo cáo Converge | NFR-008 và spec §1 ghi ngoại lệ cho FR-012 AC1 (cảm nhận, ≤ 100 ms), AC3–AC5 (cảm nhận), AC6 |
| C8 | **Đồng ý cả 4:** a) tỉ lệ AC5 đo với độ sâu cố định + test riêng cho giới hạn thời gian; b) thế "phải chặn" đúng nếu là một trong các nước chặn được; c) "50%" = 200 lần có seed, nhận 35–65%; d) "ba thoáng" = 3 quân liền, 2 đầu trống (không tính ba gãy) | Sửa FR-007 AC3, AC4, AC5 |
| C9 | **A.** Chốt chữ: lỗi vào phòng "Không tìm thấy phòng" / "Phòng đã đủ người" / "Phòng đã kết thúc"; online "Bạn thắng" / "Bạn thua" / "Hòa" | Sửa FR-008 AC3, FR-004 AC1 |
| C10 | **A.** Mọi mức đặt quân đầu ở (0,0), ô giữa màn hình lúc mở ván | Sửa FR-007 AC3 (thêm trường hợp bàn trống cho mọi mức) |
| B1–B16 | **Đồng ý cả nhóm** theo đề xuất mặc định (B3, B4 đã chốt ở C9) | Bước 2 ghi các điểm cần thiết vào thân spec |

**Đủ câu trả lời (2026-12-08).** Kết quả bước 4 vẫn là `fail` cho spec v1.0; bước tiếp theo là bước 2 Clarify với input `spec.md` + `checklist.md` (mục này), rồi bước 3 đồng bộ plan. Lưu ý cho bước 3: C1 và C4 **khác** đề xuất ban đầu của plan (bỏ vào lại phòng; mất kết nối hoặc ở nền quá 60 giây là thua; trạng thái offline hiện trong ≤ 15 giây), nên phần heartbeat, Presence, dọn phòng và `join_room` vào lại cần thiết kế lại.
