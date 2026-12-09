---
tài liệu: Hướng dẫn đọc tasks.md theo từng phase (bản dễ hiểu)
nguồn: tasks.md (bước 5), không thay thế tasks.md
updated: 2026-12-08
---

# Đọc `tasks.md` theo từng phase

> File này giải thích lại `tasks.md` bằng lời thường, cho người mới học Flutter/Dart. **`tasks.md` vẫn là nguồn sự thật**; nếu hai file khác nhau thì theo `tasks.md`.

## Trước hết: 3 điều cần biết

**1. App được xây theo 6 phase, mỗi phase thêm một phần chơi được.**

| Phase | Xây cái gì | Ngày |
|---|---|---|
| 0 | Cài máy, tạo repo, dựng khung rỗng | 1 |
| 1 | Bàn 3×3, 2 người chơi trên 1 máy | 2 |
| 2 | Màn Cài đặt, sáng/tối, âm thanh | 3 sáng |
| 3 | Đấu với máy trên 3×3 → **bản v0.1** | 3 chiều + tối |
| 4 | Bàn vô hạn + máy đấu trên bàn vô hạn | 4–5 |
| 5 | Chơi online 2 máy | 6–7 |

**2. Mỗi phase (1–5) đi theo cùng 3 bước:**

```
Pn-B7  Viết test   →   T-n01…T-nxx  Viết code   →   Pn-B9  Đối chiếu
(AI viết, Mon duyệt,     (AI viết code tới khi       (AI kiểm tra mọi yêu cầu
 test bị "khoá")          test chuyển từ đỏ sang xanh)  của phase đã đạt chưa)
```

Giống TDD trong JS (viết test Jest trước rồi mới code). Điểm khác: sau khi Mon duyệt, **test bị khoá**, AI viết code không được sửa test cho dễ qua.

**3. Ký hiệu máy:** 🪟 Windows ở công ty (ban ngày) · 🍎 MacBook ở nhà (buổi tối) · 🪟🍎 máy nào cũng được. Việc cần iPhone giả lập hoặc đo tốc độ đều dồn vào buổi tối trên Mac. Cuối mỗi buổi nhớ push lên GitHub để máy kia kéo về.

**Việc của Mon trong mọi phase:** (a) duyệt bộ test ở `Pn-B7`, (b) chạy app trên máy và bấm thử, (c) merge PR khi CI xanh. AI làm phần viết test, viết code và đối chiếu.

---

## Phase 0 — Chuẩn bị (ngày 1)

**Mục tiêu:** cả 2 máy chạy được một app Flutter trống, có repo GitHub và khung thư mục sẵn sàng.

**Ban ngày 🪟**
- **T-001 Cài đặt** (Mon đã bắt đầu): FVM là công cụ giữ cho 2 máy dùng *cùng một phiên bản* Flutter, giống `nvm` / `.nvmrc` bên Node. Cài Flutter qua FVM, cài Android Studio, tạo máy ảo Android, chạy `flutter doctor` tới khi phần Android báo xanh.
- **T-002 Tạo repo**: `flutter create` sinh project mẫu (giống `npx create-react-app`). Thêm `.gitignore` để file bí mật `env.json` không bao giờ lên GitHub.
- **T-003 Thêm thư viện**: chỉ 5 gói đã duyệt (giống `npm install`, nhưng khai báo trong `pubspec.yaml` thay cho `package.json`).
- **T-004 Đưa tài liệu vào repo**: spec, plan, ADR… commit làm mốc đầu tiên; sửa 3 chỗ chữ cũ G1–G3.
- **T-005 CI**: GitHub Actions tự chạy test mỗi khi có PR, kèm script báo đỏ nếu ai sửa test đã khoá.
- **T-006 Khung thư mục**: tạo sẵn 7 "module" rỗng (`game_core`, `ai`, `settings`, `sound`, `board_ui`, `local_play`, `online`).
- **T-007 Khoá màn dọc** phía Android.

**Buổi tối 🍎**
- **T-008**: cài Flutter (cùng phiên bản), Xcode, iOS Simulator và tạo **máy ảo chuẩn** (Pixel 6, API 34) dùng để đo tốc độ.
- **T-009**: kéo repo về Mac, khoá màn dọc phía iOS, chạy app trống trên iPhone giả lập.

**Mon duyệt gì:** chưa có test để duyệt. Cuối ngày, nếu còn sức: bước 6 Analyze (AI tự làm) và duyệt bộ test phase 1 (`P1-B7`).

**Xong khi:** app trống mở được trên cả Android Emulator và iOS Simulator, CI chạy xanh trên GitHub.

---

## Phase 1 — Bàn 3×3, 2 người cùng máy (ngày 2)

**Mục tiêu:** mở app → chọn "2 người cùng máy" → chọn 3×3 → chơi X/O luân phiên, thấy ai thắng, bấm "Ván mới".

**Ban ngày 🪟**
- **T-101 → T-103 Luật chơi** (`game_core`): code Dart thuần, không dính giao diện. Gồm kiểu dữ liệu (quân X/O, ô, bàn), hàm đặt quân và hàm tìm đường thắng. Giống viết một module JS thuần rồi test bằng Jest, không cần React.
- **T-104 Bộ điều khiển ván**: nhận cú chạm, gọi luật chơi, cập nhật màn hình. Dùng Riverpod (giống React context + hook).
- **T-105 Widget bàn 3×3**: vẽ 9 ô, tô nổi đường thắng. "Widget" trong Flutter giống component trong React.
- **T-106, T-107 Màn chính và màn chọn loại bàn.**
- **T-108 Màn ván**: hiện lượt X/O, "X thắng / O thắng / Hòa", nút Ván mới có hỏi xác nhận.
- **T-109 Nút quay lại**: hỏi "Rời ván?" trước khi thoát.
- **T-110**: đảm bảo không lưu ván và không dùng mạng.

**Buổi tối 🍎**
- **T-111**: chạy trên iPhone giả lập, sửa lỗi riêng của iOS (tai thỏ, vuốt cạnh để quay lại).
- **P1-B9**: AI đối chiếu phase 1. Sau đó AI viết test phase 2 (`P2-B7`) để Mon duyệt.

**Mon duyệt gì:** bộ test phase 1 (trước khi code), sau đó bấm thử app trên 2 máy.

**Xong khi:** 2 người chơi được hết một ván 3×3 trên cả Android và iOS, toàn bộ test phase 1 xanh.

---

## Phase 2 — Cài đặt, sáng/tối, âm thanh (ngày 3, buổi sáng)

**Mục tiêu:** có màn Cài đặt (âm thanh bật/tắt, giao diện sáng/tối/theo máy, tên hiển thị); đặt quân có tiếng "cộc", hết ván có âm thắng/thua/hòa.

**Ban ngày 🪟**
- **T-201 Lưu cài đặt** trên máy bằng `shared_preferences` (giống `localStorage`).
- **T-202 Sáng/tối**: app đổi màu theo lựa chọn; chữ phải đủ tương phản để đọc rõ.
- **T-203 Màn Cài đặt**: mở được từ màn chính và từ giữa ván mà không mất ván.
- **T-204 Chọn 4 file âm thanh** miễn phí bản quyền (CC0). **Mon nên tự nghe và chọn**, vì AI không nghe được.
- **T-205 → T-207 Bộ phát âm thanh**: phát tiếng đặt quân, rồi âm kết quả ngay sau đó (không chồng lên nhau); tắt công tắc thì im hẳn.

**Buổi tối 🍎**
- **T-208**: nghe thử trên iOS, đổi sáng/tối của iPhone giả lập xem app đổi theo không.

**Mon duyệt gì:** bộ test phase 2; chọn 4 file âm thanh.

**Xong khi:** tắt/mở âm thanh và đổi giao diện có hiệu lực ngay, tắt app mở lại vẫn nhớ.

---

## Phase 3 — Đấu với máy 3×3 → bản v0.1 (ngày 3, chiều + tối)

**Mục tiêu:** chơi với máy ở 3 mức. Xong phase này là **v0.1**: mọi chế độ offline trên bàn 3×3.

**Buổi chiều 🪟**
- **T-301 Mức Dễ**: máy chọn ngẫu nhiên một ô trống.
- **T-302 Mức Trung bình**: thắng được ngay thì đi; không thì chặn; còn lại thì ngẫu nhiên.
- **T-303 Mức Khó**: thuật toán minimax thử hết mọi khả năng, nên máy không bao giờ thua.
- **T-304 Máy nghĩ ở luồng riêng** (Isolate, giống Web Worker) và chờ 0,3–0,8 giây cho tự nhiên. Nếu bấm "Ván mới" lúc máy đang nghĩ thì nước đó bị bỏ.
- **T-305, T-306 Màn chọn mức, chọn đi trước/sau, màn ván**: hiện "Bạn thắng / Máy thắng / Hòa".

**Buổi tối 🍎**
- **T-307**: bật chế độ máy bay, chơi thử mọi chế độ trên cả 2 máy.
- **P2-B9, P3-B9**: AI đối chiếu → **T-308: gắn tag `v0.1`**.

**Mon duyệt gì:** bộ test phase 3; chơi thử v0.1.

**Xong khi:** đánh mức Khó không bao giờ thắng được (chỉ hòa hoặc thua), có tag `v0.1` trên GitHub.

---

## Phase 4 — Bàn vô hạn + máy đấu trên bàn vô hạn (ngày 4–5)

**Mục tiêu:** bàn không có biên, 5 quân liên tiếp là thắng, vuốt để cuộn, chụm 2 ngón để phóng to/thu nhỏ; chơi được 2 người và đấu với máy.

**Ngày 4 🪟 (bàn)**
- **T-401 Luật bàn vô hạn**: 5 quân trở lên là thắng; toạ độ giới hạn ±10 000.
- **T-402 Vẽ bàn**: chỉ vẽ phần đang hiện trên màn hình để không lag (giống "virtual list" trên web).
- **T-403**: phân biệt chạm (đặt quân) và vuốt (cuộn), để vuốt không bị đặt nhầm quân.
- **T-404**: không cho cuộn ra ngoài vùng ±10 000.
- **T-405 Nút "Về nước cuối"**: cuộn tới quân vừa đặt.
- **T-406**: gắn bàn vô hạn vào chế độ 2 người.
- Tối 🍎 **T-416**: thử vuốt và chụm ngón trên iPhone giả lập.

**Ngày 5 🪟 (máy đấu)**
- **T-407, T-408**: máy chỉ xét các ô gần quân đã có, và chấm điểm từng ô (4 quân mở > 3 quân mở…).
- **T-409 Dễ / T-410 Trung bình / T-411, T-412 Khó**: Khó nhìn trước nhiều nước nhưng phải trả lời trong 1,5 giây.
- **T-413 Tinh chỉnh** cho máy Khó giải đúng ≥ 90% thế cờ mẫu. **Đây là việc cắt đầu tiên nếu trễ.**
- **T-414**: gắn máy vào chế độ đấu máy; bàn vẫn cuộn được trong lúc máy nghĩ.
- Tối 🍎 **T-415**: đo tốc độ trên máy ảo chuẩn (300 quân, ≥ 50 khung hình/giây). Sau đó `P4-B9` → **tag `v0.2`**.

**Mon duyệt gì:** bộ test phase 4 (gồm bộ thế cờ mẫu); chơi thử.

**Xong khi:** chơi bàn vô hạn mượt, máy Khó đủ mạnh theo test, có tag `v0.2`.

---

## Phase 5 — Chơi online (ngày 6–7)

**Mục tiêu:** máy A tạo phòng, nhận mã 6 ký tự, gửi cho máy B; B nhập mã vào phòng; hai bên chơi, server quyết định ai thắng. Rớt mạng quá 60 giây thì bị tính thua.

**Trước khi bắt đầu:** **T-501** tạo 2 project Supabase miễn phí (`ttt-dev` để chơi, `ttt-test` để chạy test). Việc này làm lúc nào rảnh cũng được, miễn là trước ngày 6. Supabase là dịch vụ có sẵn database Postgres, giống Firebase.

**Ngày 6 🪟 (phần server, viết bằng SQL)**
- **T-502**: tạo 3 bảng: phòng, nước đi, ai đang online.
- **T-503 → T-509**: các hàm chạy trên server: tạo phòng, vào phòng, đi quân (server tự kiểm tra lượt, ô trống, ai thắng), đầu hàng, rời phòng, chơi lại, "heartbeat" (app báo "tôi còn đây" mỗi 4 giây).
- **T-510**: việc dọn phòng tự chạy mỗi phút.
- **T-511**: đưa SQL lên `ttt-test`, chạy test server tới khi xanh.
- Song song: **T-512, T-513** kiểu dữ liệu online và kiểm tra mã phòng / tên hiển thị phía app.
- Tối 🍎 **T-514 → T-517**: phần app nói chuyện với server, đặt quân, gửi heartbeat, xử lý khi app bị đưa xuống nền, đầu hàng, rời, chơi lại.

**Ngày 7 🪟**
- **T-518 Màn tạo/vào phòng**, có nút sao chép mã và các thông báo lỗi.
- **T-519 Màn ván online**: "Đối thủ đang offline", Đầu hàng, Rời phòng, Chơi lại.
- **T-520 Âm thanh online**, **T-521 Cài đặt trong ván online**, **T-522 README** hướng dẫn chạy.

**Tối ngày 7 🍎**
- **T-523**: chơi thật giữa iPhone giả lập và Android giả lập; thử rớt mạng dưới 60 giây và trên 64 giây; **Mon nghe âm thanh trên điện thoại thật** (phần kiểm tra tay duy nhất).
- **P5-B9**: đối chiếu phase 5, rồi **đối chiếu toàn app** → **T-524: tag `v0.3`** (đủ phạm vi).

**Mon duyệt gì:** bộ test phase 5; tự tay làm T-501 (tạo tài khoản Supabase); kiểm tra tay âm thanh ở T-523.

**Xong khi:** 2 máy chơi online được trên cả 2 loại bàn, mọi test xanh, báo cáo Converge cuối cùng ghi `converged`.

---

## Câu hỏi hay gặp

- **"Pn-B7", "Pn-B9" là gì?** Là mốc của quy trình (viết test / đối chiếu), không phải việc code. `P2-B7` = bước 7 (viết test) của phase 2.
- **Cột "Yêu cầu" (FR-xxx) để làm gì?** Để biết task phục vụ dòng nào trong spec. Không cần nhớ, AI dùng để kiểm tra không bỏ sót.
- **"∥" nghĩa là gì?** Hai task không phụ thuộc nhau, làm cái nào trước cũng được.
- **Trễ thì sao?** Cắt T-413 (tinh chỉnh máy Khó) và tối ưu ở T-415 trước. Không bỏ test.
