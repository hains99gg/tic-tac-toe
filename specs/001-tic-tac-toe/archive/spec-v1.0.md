---
feature: 001-tic-tac-toe
status: approved              # draft | clarifying | approved
approved_by: Mon (PO)
date: 2026-12-08
version: 1.0
---

# Spec: App Tic-tac-toe (iOS + Android)

> Spec mô tả **cái gì** và **vì sao**, không mô tả **làm thế nào**.
> File này phải tự đứng được: bước 3 chỉ đọc file này, không đọc lịch sử chat.

## 1. Bối cảnh và mục tiêu

**Vấn đề / mục tiêu:** Mon cần một app tic-tac-toe hoàn chỉnh chạy trên iOS và Android để học Flutter và quy trình SDD. Không phát hành lên store, chỉ dùng để test và học tập.

**Đo thành công bằng:** (1) cả 3 chế độ chơi chạy được trên iOS Simulator và Android Emulator với cả 2 loại bàn; (2) mọi acceptance criteria có test tự động và toàn bộ test xanh; (3) bản offline 3×3 xong sau 3 ngày, đủ phạm vi sau 7 ngày.

**Phạm vi:** 2 loại bàn (3×3, vô hạn) × 3 chế độ (đấu với máy, 2 người cùng máy, 2 người online trong 1 phòng); âm thanh có bật/tắt; giao diện sáng/tối mặc định theo thiết bị. Giao diện tiếng Việt.

### 1.1 Thuật ngữ

| Thuật ngữ | Nghĩa |
|---|---|
| Quân | Ký hiệu X hoặc O đặt vào một ô |
| Ván | Một lượt chơi từ bàn trống đến khi có kết quả |
| Phòng (room) | Không gian online cho đúng 2 người, vào bằng mã phòng |
| Mã phòng | Chuỗi 6 ký tự chữ in hoa + số, bỏ các ký tự dễ nhầm (0/O, 1/I) |
| Bàn vô hạn | Lưới ô không có biên; toạ độ ô là số nguyên (x, y) |

### 1.2 Luật chơi

#### a. Bàn 3×3
- X luôn đi trước, hai bên đi luân phiên.
- Thắng khi có **3 quân liên tiếp** theo hàng ngang, dọc hoặc chéo.
- **Hòa** khi đủ 9 ô mà không ai thắng.

#### b. Bàn vô hạn
- X luôn đi trước, quân đầu tiên đặt ở đâu cũng được (bàn hiển thị ô gốc (0,0) ở giữa màn hình).
- Thắng khi có **5 quân liên tiếp trở lên** theo ngang, dọc hoặc chéo (kiểu "gomoku tự do": 6 quân liên tiếp vẫn tính thắng, không có luật "chặn 2 đầu").
- Không có hòa tự động vì bàn không bao giờ đầy. Ván kết thúc khi có người thắng, hoặc:
  - Offline: người chơi bấm **Ván mới**.
  - Online: một bên bấm **Đầu hàng** (bên kia thắng).
- Giới hạn kỹ thuật: toạ độ nằm trong khoảng −10 000 … 10 000 mỗi chiều (đủ "vô hạn" với người chơi).

> Lý do chọn 5: với 3 hay 4 quân liên tiếp trên bàn không biên, người đi trước thắng trong vài nước nên game không còn thú vị. 5 là chuẩn quen thuộc (caro/gomoku). Lưu ý: luật tự do này có lợi thế cho người đi trước; chấp nhận được cho dự án học tập.

#### c. Ai đi trước
- Người đi trước luôn cầm **X**.
- 2 người cùng máy: X luôn đi trước mọi ván. Đấu với máy: người chơi chọn đi trước hay đi sau (FR-006).
- Online: **ván đầu chủ phòng đi trước**. Mỗi lần chơi lại, **người thua ván trước đi trước**. Nếu ván trước hòa: người đi sau ván trước sẽ đi trước.

## 2. User stories

- **US-1:** Là người chơi, tôi muốn chọn chế độ và loại bàn ngay khi mở app để vào ván nhanh. (FR-001)
- **US-2:** Là người chơi, tôi muốn luật 3×3 chuẩn để chơi như tôi quen. (FR-002, FR-004)
- **US-3:** Là người chơi, tôi muốn chơi trên bàn không biên với luật 5 quân để ván dài và nhiều chiến thuật hơn. (FR-003)
- **US-4:** Là 2 người ngồi cạnh nhau, chúng tôi muốn chơi luân phiên trên 1 máy, không cần mạng. (FR-005)
- **US-5:** Là người chơi một mình, tôi muốn đấu với máy ở 3 mức khó trên cả 2 loại bàn. (FR-006, FR-007)
- **US-6:** Là người chơi, tôi muốn tạo phòng rồi gửi mã cho bạn để cả hai chơi từ 2 máy khác nhau, kết quả công bằng và không gian lận được. (FR-008 – FR-011)
- **US-7:** Là người chơi, tôi muốn nghe tiếng đặt quân như các app cờ và nghe ngay mình thắng, thua hay hòa, và tắt được khi cần yên lặng. (FR-012, FR-013)
- **US-8:** Là người chơi, tôi muốn app sáng/tối theo điện thoại hoặc theo lựa chọn của tôi. (FR-014, FR-015)

## 3. Yêu cầu chức năng

| Mã | Yêu cầu | Ưu tiên |
|---|---|---|
| FR-001 | Màn hình chính chọn chế độ và loại bàn | Must |
| FR-002 | Luật bàn 3×3 | Must |
| FR-003 | Luật và thao tác bàn vô hạn (5 quân liên tiếp trở lên) | Must |
| FR-004 | Kết thúc ván, hiển thị kết quả, ván mới | Must |
| FR-005 | 2 người cùng máy | Must |
| FR-006 | Đấu với máy trên bàn 3×3, 3 mức | Must |
| FR-007 | Đấu với máy trên bàn vô hạn, 3 mức | Must |
| FR-008 | Tạo và vào phòng online bằng mã | Must |
| FR-009 | Đồng bộ nước đi online, server quyết định hợp lệ và kết quả | Must |
| FR-010 | Mất kết nối, đầu hàng, rời phòng, xoá phòng trống | Must |
| FR-011 | Chơi lại online, quy tắc ai đi trước | Must |
| FR-012 | Âm thanh đặt quân, thắng, thua, hòa | Must |
| FR-013 | Bật/tắt âm thanh | Must |
| FR-014 | Giao diện sáng/tối/theo hệ thống | Must |
| FR-015 | Màn hình Cài đặt | Must |

## 4. Acceptance criteria

Mỗi AC có ít nhất 1 test tự động, tên test chứa mã, ví dụ `test_FR_002_AC1_...`.

### FR-001 — Màn hình chính chọn chế độ
- **AC1** Given mở app, When màn hình chính hiện, Then thấy 3 lựa chọn: Đấu với máy, 2 người cùng máy, Chơi online; và nút Cài đặt.
- **AC2** Given đã chọn một chế độ, When tiếp tục, Then được chọn loại bàn 3×3 hoặc Vô hạn trước khi vào ván.
- **AC3** Given đang trong ván, When bấm quay lại, Then hỏi xác nhận rời ván rồi về màn hình chính.

### FR-002 — Luật bàn 3×3
- **AC1** Given bàn trống, When ván bắt đầu, Then lượt đầu là X.
- **AC2** Given một ô đã có quân, When chạm vào ô đó, Then không có gì thay đổi (không đổi lượt, không phát âm thanh).
- **AC3** Given có 3 quân cùng loại thẳng hàng (8 đường thắng), When quân thứ 3 được đặt, Then ván kết thúc với người đó thắng.
- **AC4** Given 9 ô đã đầy và không ai thắng, Then ván kết thúc hòa.
- **AC5** Given ván đã kết thúc, When chạm vào ô trống, Then không đặt được quân.
- **AC6** Không có nút hay thao tác nào để đi lại (undo) một quân đã đặt, ở mọi chế độ.

### FR-003 — Luật bàn vô hạn
- **AC1** Given bàn trống, When ván bắt đầu, Then lượt đầu là X và màn hình căn giữa ô (0,0).
- **AC2** Given có 5 quân liền nhau theo bất kỳ hướng nào trong 4 hướng, When quân cuối được đặt, Then người đó thắng.
- **AC3** Given có 6+ quân liền nhau, Then vẫn tính thắng.
- **AC4** Given 4 quân liền nhau, Then chưa thắng.
- **AC5** Given đang chơi, When vuốt bằng 1 ngón, Then bàn cuộn; When chụm/mở 2 ngón, Then phóng to/thu nhỏ trong giới hạn (ô hiển thị từ khoảng 20 đến 80 điểm ảnh).
- **AC6** Given phân biệt chạm và vuốt, When người chơi vuốt để cuộn, Then không vô tình đặt quân.
- **AC7** Given đã có quân, When bấm nút "Về nước cuối", Then màn hình cuộn tới quân vừa đặt.
- **AC8** Given toạ độ ngoài khoảng −10 000…10 000, Then không đặt được quân.

### FR-004 — Kết thúc ván và chơi lại
- **AC1** Given có người thắng, Then đường thắng được tô nổi bật và hiện thông báo kết quả (X thắng / O thắng / Hòa / Bạn thắng / Máy thắng).
- **AC2** Given ván đã kết thúc, When bấm "Ván mới", Then bàn được xoá và bắt đầu ván mới cùng chế độ, cùng loại bàn.
- **AC3** Given đang chơi offline, When bấm "Ván mới" giữa chừng, Then hỏi xác nhận rồi mới xoá bàn.
- **AC4** Chỉ hiển thị kết quả ván vừa xong (ai thắng). Không đếm số ván thắng, không lưu lịch sử.

### FR-005 — 2 người cùng máy
- **AC1** Given chế độ 2 người cùng máy, Then màn hình luôn hiện rõ đang là lượt X hay O.
- **AC2** Given không có mạng, Then chế độ này vẫn chơi được đầy đủ.

### FR-006 — Đấu với máy trên bàn 3×3
- **AC1** Given vào chế độ đấu máy, Then chọn được mức Dễ / Trung bình / Khó và chọn mình đi trước (X) hay đi sau (O). Mặc định: Trung bình, người đi trước.
- **AC2** Mức **Dễ**: máy chọn ngẫu nhiên một ô trống.
- **AC3** Mức **Trung bình**: nếu máy thắng được ngay thì đi nước thắng; nếu không, nếu người sắp thắng thì chặn; nếu không thì chọn ngẫu nhiên.
- **AC4** Mức **Khó**: máy không bao giờ thua (kiểm chứng bằng test duyệt toàn bộ các ván có thể).
- **AC5** Given đến lượt máy, Then máy đi trong vòng 0,3–0,8 giây (có độ trễ nhỏ để người chơi thấy), người chơi không chạm được bàn trong lúc đó.
- **AC6** Không cần mạng.

### FR-007 — Đấu với máy trên bàn vô hạn
- **AC1** Chọn được mức Dễ / Trung bình / Khó như FR-006.
- **AC2** Mọi mức: nếu máy có nước thắng ngay thì luôn đi nước đó.
- **AC3** Mức **Dễ**: ngoài AC2, chọn ngẫu nhiên một ô trống cách quân gần nhất tối đa 1 ô; có 50% khả năng chặn khi người chơi có 4 quân liền.
- **AC4** Mức **Trung bình**: luôn chặn khi người chơi có 4 quân liền hoặc 3 quân liền thoáng 2 đầu; còn lại chọn nước có điểm đánh giá cao nhất (nhìn 1 nước).
- **AC5** Mức **Khó**: nhìn trước nhiều nước trong giới hạn thời gian; với bộ ≥ 20 thế cờ chiến thuật mẫu (thắng trong 1–3 nước hoặc phải chặn), máy giải đúng ≥ 90%; và thắng mức Trung bình ≥ 80% trong 50 ván tự đấu.
- **AC6** Máy trả nước đi trong ≤ 1,5 giây trên máy ảo Android tầm trung; giao diện vẫn phản hồi thao tác cuộn/chạm trong lúc máy tính nước đi.
- **AC7** Không cần mạng.

### FR-008 — Tạo và vào phòng online
- **AC1** Given có mạng, When bấm "Tạo phòng" và chọn loại bàn, Then nhận được mã phòng 6 ký tự, có nút sao chép, trạng thái "Đang chờ đối thủ".
- **AC2** Given có mã phòng hợp lệ đang chờ, When người thứ 2 nhập mã và bấm "Vào phòng", Then cả 2 máy chuyển sang màn ván cờ trong ≤ 2 giây.
- **AC3** Given mã không tồn tại, đã đủ 2 người, hoặc đã kết thúc, Then báo lỗi rõ ràng, không vào phòng.
- **AC4** Ván đầu tiên, chủ phòng (người tạo) đi trước và cầm X.
- **AC5** Người chơi không phải đăng ký tài khoản; app tự tạo danh tính ẩn danh. Người chơi nhập **tên hiển thị** (lưu lại cho lần sau).
- **AC6** Mã phòng chỉ nhận chữ/số, tự chuyển in hoa; input sai định dạng bị chặn ngay ở client và cả server.
- **AC7** Given không có mạng, When bấm Tạo phòng hoặc Vào phòng, Then báo "Không có kết nối mạng" và ở lại màn hiện tại.
- **AC8** Given tên hiển thị rỗng hoặc dài hơn 20 ký tự, Then không cho tạo/vào phòng và báo lỗi tại ô nhập.

### FR-009 — Đồng bộ nước đi online
- **AC1** Given đến lượt tôi, When tôi đặt quân, Then máy đối thủ thấy quân đó trong ≤ 1 giây (mạng bình thường).
- **AC2** Given không phải lượt tôi, Then tôi không đặt được quân; nếu client bị sửa để cố gửi, **server từ chối**.
- **AC3** Given ô đã có quân hoặc ván đã kết thúc, Then server từ chối nước đi.
- **AC4** Kết quả thắng/thua/hòa do **server xác định**, hai máy hiển thị cùng một kết quả.
- **AC5** Given mạng chập chờn, When nước đi gửi thất bại, Then quân bị gỡ lại và báo "Gửi thất bại, thử lại".

### FR-010 — Mất kết nối và rời phòng online
- **AC1** Given đối thủ mất kết nối, Then tôi thấy trạng thái "Đối thủ đang offline".
- **AC2** Given tôi tắt app rồi mở lại trong khi ván chưa xong, When vào lại bằng mã phòng, Then thấy đúng trạng thái bàn hiện tại và chơi tiếp.
- **AC3** Given đang chơi, When bấm "Đầu hàng" và xác nhận, Then đối thủ thắng, ván kết thúc trên cả 2 máy.
- **AC4** Given ván đang chơi, When một người bấm "Rời phòng" (hoặc thoát màn ván), Then tính như đầu hàng: đối thủ thắng và thấy "Đối thủ đã rời phòng".
- **AC5** Given không còn ai trong phòng (cả 2 đã rời, hoặc chủ phòng rời khi đang chờ đối thủ), Then phòng và toàn bộ nước đi bị **xoá ngay**; mã phòng không dùng được nữa.
- **AC6** Given cả 2 máy cùng mất mạng hoặc tắt app mà không bấm rời, Then server coi phòng là trống và xoá trong ≤ 3 phút. Vì vậy vào lại phòng (AC2) chỉ được khi đối thủ vẫn còn trong phòng, hoặc trong vòng 3 phút.

### FR-011 — Chơi lại online
- **AC1** Given ván online đã kết thúc, When cả 2 người bấm "Chơi lại", Then ván mới bắt đầu trong cùng phòng và **người thua ván trước đi trước** (cầm X).
- **AC2** Given chỉ 1 người bấm, Then người đó thấy "Đang chờ đối thủ đồng ý".
- **AC3** Given ván trước hòa (chỉ có ở 3×3), Then người đi sau ván trước sẽ đi trước.

### FR-012 — Âm thanh
- **AC1** Given âm thanh đang bật, When một quân được đặt thành công (của mình, của máy, hoặc của đối thủ online), Then phát tiếng **đặt quân** ngắn kiểu quân cờ gỗ gõ lên bàn (giống các app đánh cờ), bắt đầu trong ≤ 100 ms.
- **AC2** Given đặt quân không hợp lệ, Then không phát âm thanh.
- **AC3** Given ván kết thúc và **tôi thắng** (đấu máy, online), Then phát âm thanh **vui vẻ** (khoảng 1–2 giây). Ở chế độ 2 người cùng máy, ai thắng cũng phát âm thanh vui vẻ.
- **AC4** Given ván kết thúc và **tôi thua** (đấu máy, online, kể cả thua do đầu hàng/rời phòng), Then phát âm thanh **buồn** (khoảng 1–2 giây).
- **AC5** Given ván hòa, Then **cả 2 người chơi** nghe cùng một âm thanh **trung tính** (khoảng 1 giây), khác với âm thanh thắng và thua.
- **AC6** Given máy đang ở chế độ im lặng (iOS) / âm lượng 0, Then app không ép phát tiếng.
- **AC7** Không có hiệu ứng rung.
- **AC8** File âm thanh là loại miễn phí bản quyền (CC0 hoặc tương đương), ghi rõ nguồn và giấy phép trong tài liệu dự án.

### FR-013 — Cấu hình bật/tắt âm thanh
- **AC1** Mặc định: **bật**. Một công tắc duy nhất điều khiển mọi âm thanh (đặt quân, thắng, thua, hòa).
- **AC2** Given vào Cài đặt, When gạt công tắc Âm thanh, Then có hiệu lực ngay, không cần khởi động lại.
- **AC3** Given đã tắt, When tắt hẳn app rồi mở lại, Then vẫn đang tắt (lưu trên máy).

### FR-014 — Giao diện sáng / tối
- **AC1** Cài đặt có 3 lựa chọn: **Theo hệ thống** (mặc định), Sáng, Tối.
- **AC2** Given đang "Theo hệ thống", When người dùng đổi chế độ sáng/tối của điện thoại, Then app đổi theo ngay khi đang mở.
- **AC3** Given chọn Sáng hoặc Tối, Then app giữ đúng chế độ đó bất kể cài đặt hệ thống, và nhớ sau khi khởi động lại.
- **AC4** Mọi màn hình (kể cả bàn vô hạn và hộp thoại) đọc rõ ở cả 2 chế độ (tương phản chữ ≥ 4.5:1).

### FR-015 — Màn hình Cài đặt
- **AC1** Gồm: Âm thanh (FR-013), Giao diện (FR-014), Tên hiển thị online (FR-008 AC5).
- **AC2** Mở được từ màn hình chính và từ trong ván (không làm mất ván đang chơi).

## 5. Yêu cầu phi chức năng

| Mã | Yêu cầu |
|---|---|
| NFR-001 | Chạy được trên iOS Simulator và Android Emulator; thiết bị thật tối thiểu Android 8.0 (API 26), iOS 13 |
| NFR-002 | Chế độ đấu máy và 2 người cùng máy hoạt động hoàn toàn không cần mạng |
| NFR-003 | Chi phí hạ tầng = 0đ, chỉ dùng công cụ/dịch vụ miễn phí |
| NFR-004 | Không commit secret; cấu hình backend lấy từ file môi trường không đưa lên git |
| NFR-005 | Cuộn/phóng bàn vô hạn có 300 quân giữ được ≥ 50 khung hình/giây trên máy ảo Android tầm trung |
| NFR-006 | Luật chơi và AI tách khỏi giao diện, kiểm thử được độc lập không cần chạy app |
| NFR-007 | Mọi input từ người dùng và từ mạng đều được kiểm tra hợp lệ (constitution mục 5) |
| NFR-008 | Mọi tính năng có test tự động: mỗi AC ≥ 1 test; Mon (QA) duyệt bộ test trước khi implement (bước 7) |

## 6. Ngoài phạm vi

- Tài khoản đăng nhập email/mạng xã hội, bảng xếp hạng, chat, ghép trận ngẫu nhiên, quảng cáo, phát hành store, đa ngôn ngữ.
- Rung (haptic).
- Đi lại (undo): quân đã đặt không đi lại được ở mọi chế độ.
- Lưu lịch sử, đếm tỉ số: chỉ hiển thị kết quả của ván vừa đấu.
- Hẹn giờ mỗi nước, ở mọi chế độ.
- Luật "chặn 2 đầu" kiểu caro Việt Nam (để dành, có thể làm sau như một tuỳ chọn).

## 7. Câu hỏi còn mở

> Không còn câu hỏi mở (tất cả đã chuyển xuống mục 8).

## 8. Clarifications

### 2026-12-08
- **H:** Q1 Luật thắng bàn vô hạn? → **Đ:** 5 quân liên tiếp trở lên là thắng, không chặn 2 đầu; toạ độ giới hạn ±10 000 (ảnh hưởng: FR-003)
- **H:** Q2 Thời hạn? → **Đ:** Bản offline 3×3 sau 3 ngày, đủ phạm vi sau 7 ngày (ảnh hưởng: mục 1, kế hoạch)
- **H:** Q3 Máy công ty chạy được Android Studio và máy ảo? → **Đ:** Có (ảnh hưởng: NFR-001, kế hoạch làm 2 máy)
- **H:** Q4 Ai đi trước khi chơi online? → **Đ:** Ván đầu chủ phòng đi trước; mỗi lần chơi lại người thua ván trước đi trước (ảnh hưởng: FR-008, FR-011)
- **H:** Q5 Xoá phòng khi nào? → **Đ:** Xoá ngay khi không còn ai trong phòng (ảnh hưởng: FR-010)
- **H:** Q6 Ngôn ngữ giao diện? → **Đ:** Chỉ tiếng Việt (ảnh hưởng: mục 1, mục 6)
- **H:** Q7 Tỉ số? → **Đ:** Chỉ hiển thị ai thắng ván vừa đấu, không đếm số ván, không lưu (ảnh hưởng: FR-004)
- **H:** Q8 Âm thanh gồm những gì? → **Đ:** Tiếng đặt quân (tham khảo các app cờ), thắng vui vẻ, thua buồn; không rung (ảnh hưởng: FR-012)
- **H:** Q9 Phiên bản hệ điều hành tối thiểu? → **Đ:** Android 8.0+ / iOS 13+ (ảnh hưởng: NFR-001)
- **H:** Q10 Duyệt dependency? → **Đ:** Đồng ý (ảnh hưởng: plan)
- **H:** Có làm nút đi lại (undo) không? → **Đ:** Không, quân đã đặt không đi lại được (ảnh hưởng: FR-002 AC6, mục 6)
- **H:** Có lưu lịch sử/tỉ số lâu dài không? → **Đ:** Không, chỉ hiển thị kết quả thắng/thua của ván (ảnh hưởng: FR-004)
- **H:** Có hẹn giờ mỗi nước không? → **Đ:** Không (ảnh hưởng: mục 6)
- **H:** Q11 Ván online hòa thì ván sau ai đi trước? → **Đ:** Người đi sau ván trước sẽ đi trước (ảnh hưởng: FR-011)
- **H:** Q12 Rời phòng giữa ván? → **Đ:** Tính là thua (ảnh hưởng: FR-010)
- **H:** Q13 Âm thanh khi hòa? → **Đ:** Âm thanh trung tính, giống nhau cho cả 2 người (ảnh hưởng: FR-012)
- **H:** Q15 Chế độ 2 người cùng máy ai đi trước? → **Đ:** X luôn đi trước (ảnh hưởng: mục 1.2)
- **H:** Q14 Quy trình làm việc? → **Đ:** Theo quy trình SDD 9 bước trong `process-9-steps.md` (ảnh hưởng: NFR-008)

## Lịch sử thay đổi

| Version | Ngày | Thay đổi |
|---|---|---|
| 0.1 | 2026-12-08 | Bước 1 Specify: bản nháp đầu |
| 0.2 | 2026-12-08 | Bước 2 Clarify: Q1–Q10 và comment của Mon |
| 0.3 | 2026-12-08 | Bước 2 Clarify: Q11–Q15 |
| 1.0 | 2026-12-08 | **Mon (PO) duyệt — spec khoá.** Mọi thay đổi sau này phải quay lại bước 2 và ghi vào bảng này |
| 0.4 | 2026-12-08 | Chuyển sang đúng `spec-template.md`; thêm US, bảng FR + ưu tiên, Clarifications; bỏ chi tiết công nghệ khỏi AC; thêm AC lỗi FR-008 AC7–AC8; NFR-005 có con số |
