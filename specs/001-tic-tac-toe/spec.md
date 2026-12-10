---
feature: 001-tic-tac-toe
status: approved              # draft | clarifying | approved
approved_by: Mon (PO)
date: 2026-12-10
version: 1.5
---

# Spec: App Tic-tac-toe (iOS + Android)

> Spec mô tả **cái gì** và **vì sao**, không mô tả **làm thế nào**.
> File này phải tự đứng được: bước 3 chỉ đọc file này, không đọc lịch sử chat.

## 1. Bối cảnh và mục tiêu

**Vấn đề / mục tiêu:** Mon cần một app tic-tac-toe hoàn chỉnh chạy trên iOS và Android để học Flutter và quy trình SDD. Không phát hành lên store, chỉ dùng để test và học tập.

**Đo thành công bằng:** (1) cả 3 chế độ chơi chạy được trên iOS Simulator và Android Emulator với cả 2 loại bàn; (2) mọi acceptance criteria có test tự động và toàn bộ test xanh, **trừ các phần kiểm tra tay được liệt kê ở NFR-008**; (3) bản offline 3×3 xong sau 3 ngày, đủ phạm vi sau 7 ngày.

**Phạm vi:** 2 loại bàn (3×3, vô hạn) × 3 chế độ (đấu với máy, 2 người cùng máy, 2 người online trong 1 phòng); âm thanh có bật/tắt; giao diện sáng/tối mặc định theo thiết bị. Giao diện tiếng Việt. Chỉ màn hình dọc.

### 1.1 Thuật ngữ

| Thuật ngữ | Nghĩa |
|---|---|
| Quân | Ký hiệu X hoặc O đặt vào một ô |
| Ván | Một lượt chơi từ bàn trống đến khi có kết quả |
| Ván đang dở | Ván đã có ít nhất 1 quân trên bàn và chưa kết thúc. Bàn còn trống hoặc ván đã kết thúc thì không phải ván đang dở |
| Phòng (room) | Không gian online cho đúng 2 người, vào bằng mã phòng |
| Mã phòng | Chuỗi 6 ký tự chữ in hoa + số, bỏ các ký tự dễ nhầm (0/O, 1/I) |
| Bàn vô hạn | Lưới ô không có biên; toạ độ ô là số nguyên (x, y) |
| Mất kết nối | Với chế độ online: máy của người chơi không liên lạc được với server, vì mất mạng, app bị tắt, hoặc app đang ở nền (không hiển thị trên màn hình). Áp dụng như nhau ở mọi lúc trong phòng: khi đang chờ đối thủ (ví dụ chuyển sang app khác để gửi mã), khi đang chơi, khi ván đã kết thúc, và khi có cuộc gọi đến giữa ván. Khi chính mình mất kết nối, app không hiện thông báo riêng (mục 6) |
| Rời phòng | Người chơi không còn thuộc phòng nữa: bấm "Rời phòng", thoát màn ván online có xác nhận, hoặc mất kết nối liên tục quá 60 giây (FR-010 AC6; dưới 60 giây không bao giờ bị tính rời, quá 64 giây chắc chắn bị tính rời). Rời phòng khi ván đang chơi = thua; rời khi đang chờ đối thủ thì phòng bị xoá, không tính thắng thua |
| Máy ảo chuẩn | Máy ảo Android dùng để đo hiệu năng: Pixel 6, Android 14 (API 34), 4 GB RAM, bật tăng tốc phần cứng, chạy trên máy Mac của Mon. Mọi ngưỡng hiệu năng trong spec chỉ tính trên cấu hình này |
| Mạng chuẩn | Điều kiện đo các ngưỡng thời gian online: Wi-Fi ổn định tới server dùng cho kiểm thử; đo 20 lần, **đạt nếu ít nhất 19/20 lần** nằm trong ngưỡng |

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
  - Online: một bên bấm **Đầu hàng** hoặc **rời phòng** (bên kia thắng).
- Giới hạn kỹ thuật: toạ độ nằm trong khoảng −10 000 … 10 000 mỗi chiều, **tính cả 2 biên** (đủ "vô hạn" với người chơi).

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
| FR-010 | Mất kết nối, đầu hàng, rời phòng, xoá phòng trống (không có vào lại phòng) | Must |
| FR-011 | Chơi lại online, quy tắc ai đi trước | Must |
| FR-012 | Âm thanh đặt quân, thắng, thua, hòa | Must |
| FR-013 | Bật/tắt âm thanh | Must |
| FR-014 | Giao diện sáng/tối/theo hệ thống | Must |
| FR-015 | Màn hình Cài đặt | Must |

## 4. Acceptance criteria

Mỗi AC có ít nhất 1 test tự động, tên test chứa mã, ví dụ `test_FR_002_AC1_...`. Phần ghi **(kiểm tra tay)** là ngoại lệ đã được chấp nhận ở NFR-008. AC bị bỏ giữ nguyên số để không đổi mã các AC khác.

### FR-001 — Màn hình chính chọn chế độ
- **AC1** Given mở app, When màn hình chính hiện, Then thấy 3 lựa chọn: Đấu với máy, 2 người cùng máy, Chơi online; và nút Cài đặt.
- **AC2** Given đã chọn Đấu với máy, 2 người cùng máy, hoặc Chơi online → **Tạo phòng**, When tiếp tục, Then được chọn loại bàn 3×3 hoặc Vô hạn trước khi vào ván. Người **Vào phòng** không chọn loại bàn: dùng loại bàn chủ phòng đã chọn, và màn ván online luôn hiện loại bàn của phòng.
- **AC3** Given **ván đang dở**, When bấm quay lại, Then hỏi xác nhận rời ván; đồng ý thì về màn hình chính, **huỷ thì ở lại ván, không có gì thay đổi**. Ở chế độ offline, Given bàn còn trống hoặc ván đã kết thúc, When bấm quay lại, Then về màn hình chính ngay, không hỏi. Ở chế độ online, hộp xác nhận nói rõ rời ván đang chơi là thua (FR-010 AC4). Chủ phòng bấm quay lại ở **màn chờ đối thủ** cũng được hỏi xác nhận; đồng ý thì rời phòng, phòng bị xoá ngay (FR-010 AC5), không tính thắng thua.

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
- **AC8** Given toạ độ ngoài khoảng −10 000…10 000 (ví dụ 10 001 hoặc −10 001), Then không đặt được quân; toạ độ đúng bằng −10 000 hoặc 10 000 thì đặt được. Bàn không cuộn được ra ngoài vùng này.
- **AC9** Given bàn chưa có quân nào, Then nút "Về nước cuối" bị ẩn hoặc làm mờ, bấm không có tác dụng.

### FR-004 — Kết thúc ván và chơi lại
- **AC1** Given ván kết thúc, Then đường thắng (nếu có) được tô nổi bật và hiện đúng một trong các thông báo sau:
  - 2 người cùng máy: "X thắng" / "O thắng" / "Hòa".
  - Đấu với máy: "Bạn thắng" / "Máy thắng" / "Hòa".
  - Online: "Bạn thắng" / "Bạn thua" / "Hòa".
- **AC2** Given ván đã kết thúc, When bấm "Ván mới", Then bàn được xoá và bắt đầu ván mới cùng chế độ, cùng loại bàn; ở chế độ đấu máy giữ nguyên mức khó và bên đi trước đã chọn.
- **AC3** Given **ván đang dở** ở chế độ offline, When bấm "Ván mới", Then hỏi xác nhận rồi mới xoá bàn; huỷ thì bàn giữ nguyên. Given bàn còn trống, When bấm "Ván mới", Then không hỏi, bàn vẫn trống.
- **AC4** Chỉ hiển thị kết quả ván vừa xong (ai thắng). Không đếm số ván thắng, không lưu lịch sử.
- **AC5** Given máy đang tính nước, When người chơi đồng ý "Ván mới" hoặc đồng ý rời ván, Then nước máy đang tính bị huỷ: không được đặt lên bàn nào và không phát âm thanh.
- **AC6** Given đang chơi offline (đấu máy hoặc 2 người cùng máy), When tắt hẳn app rồi mở lại, Then app mở ở màn hình chính, ván cũ không được khôi phục.

### FR-005 — 2 người cùng máy
- **AC1** Given chế độ 2 người cùng máy, Then màn hình luôn hiện rõ đang là lượt X hay O.
- **AC2** Given không có mạng, Then chế độ này vẫn chơi được đầy đủ.

### FR-006 — Đấu với máy trên bàn 3×3
- **AC1** Given vào chế độ đấu máy, Then chọn được mức Dễ / Trung bình / Khó và chọn mình đi trước (X) hay đi sau (O). Mặc định: Trung bình, người đi trước.
- **AC2** Mức **Dễ**: máy chọn ngẫu nhiên một ô trống.
- **AC3** Mức **Trung bình**: nếu máy thắng được ngay thì đi nước thắng; nếu không, nếu người sắp thắng thì chặn; nếu không thì chọn ngẫu nhiên.
- **AC4** Mức **Khó**: máy không bao giờ thua (kiểm chứng bằng test duyệt toàn bộ các ván có thể).
- **AC5** Given đến lượt máy, Then máy đi trong vòng 0,3–0,8 giây **tính từ lúc tới lượt máy** (có độ trễ nhỏ để người chơi thấy), người chơi không chạm được bàn trong lúc đó. Ngoại lệ: khi hộp xác nhận Ván mới hoặc rời ván đang mở, máy chờ tới khi hộp đóng (mục 8, v1.5).
- **AC6** Không cần mạng.

### FR-007 — Đấu với máy trên bàn vô hạn
- **AC1** Chọn được mức Dễ / Trung bình / Khó như FR-006.
- **AC2** Mọi mức: nếu máy có nước thắng ngay thì luôn đi nước đó.
- **AC3** Mức **Dễ** (khi bàn đã có quân): ngoài AC2, chọn ngẫu nhiên một ô trống cách quân gần nhất tối đa 1 ô; khi người chơi có 4 quân liền, máy chặn với xác suất 50%. Đo: 200 lần chạy với seed cố định, đạt nếu tỉ lệ chặn trong khoảng **35%–65%**.
- **AC4** Mức **Trung bình**: luôn chặn khi người chơi có 4 quân liền hoặc có **"ba thoáng"**; còn lại chọn nước có điểm đánh giá cao nhất (nhìn 1 nước). "Ba thoáng" = 3 quân cùng loại liền nhau trên một đường (không tính "ba gãy" kiểu X·XX) và 2 ô ở 2 đầu đều trống.
- **AC5** Mức **Khó**: nhìn trước nhiều nước trong giới hạn thời gian của AC6. Đo bằng 2 tiêu chí, chạy ở **độ sâu tìm kiếm cố định** để nhanh và lặp lại được:
  - Với bộ ≥ 20 thế cờ chiến thuật mẫu (thắng trong 1–3 nước hoặc phải chặn), máy giải đúng ≥ 90%. Thế "phải chặn" tính là giải đúng nếu nước của máy là **một trong các nước chặn được** (có thể có nhiều ô).
  - Thắng mức Trung bình ≥ 80% trong 50 ván tự đấu.
- **AC6** Máy trả nước đi trong ≤ 1,5 giây **tính từ lúc tới lượt máy** trên **máy ảo chuẩn** (cùng ngoại lệ hộp xác nhận như FR-006 AC5); giao diện vẫn phản hồi thao tác cuộn/chạm trong lúc máy tính nước đi. Test riêng với AC5: chạy ở chế độ giới hạn thời gian thật.
- **AC7** Không cần mạng.
- **AC8** Mọi mức: Given máy đi trước trên bàn trống, Then máy đặt quân đầu tiên ở ô (0,0) (ô giữa màn hình lúc mở ván).

### FR-008 — Tạo và vào phòng online
- **AC1** Given có mạng, When bấm "Tạo phòng" và chọn loại bàn, Then nhận được mã phòng 6 ký tự, có nút sao chép, trạng thái "Đang chờ đối thủ".
- **AC2** Given có mã phòng hợp lệ đang chờ, When người thứ 2 nhập mã và bấm "Vào phòng", Then cả 2 máy chuyển sang màn ván cờ trong ≤ 2 giây (đo trong **mạng chuẩn**).
- **AC3** Given mã không hợp lệ để vào, Then không vào phòng và hiện đúng thông báo:
  - Mã không tồn tại → "Không tìm thấy phòng".
  - Phòng đã đủ 2 người → "Phòng đã đủ người".
  - Phòng đã kết thúc → "Phòng đã kết thúc".
- **AC4** Ván đầu tiên, chủ phòng (người tạo) đi trước và cầm X.
- **AC5** Người chơi không phải đăng ký tài khoản; app tự tạo danh tính ẩn danh. Người chơi nhập **tên hiển thị** (lưu lại cho lần sau). Hai người trong phòng được phép trùng tên.
- **AC6** Mã phòng chỉ nhận chữ/số, tự chuyển in hoa, tự bỏ dấu cách và dấu gạch nối. Mã có ký tự bị loại (0, O, 1, I), ký tự khác chữ/số, hoặc độ dài khác 6 → báo "Mã phòng không hợp lệ"; bị chặn ngay ở client và cả server.
- **AC7** Given không có mạng, When bấm Tạo phòng hoặc Vào phòng, Then báo "Không có kết nối mạng" và ở lại màn hiện tại.
- **AC8** Tên hiển thị được cắt dấu cách 2 đầu rồi mới kiểm tra; độ dài đếm theo ký tự người đọc thấy (một emoji = 1 ký tự). Given tên sau khi cắt rỗng (kể cả tên toàn dấu cách) hoặc dài hơn 20 ký tự, Then không cho tạo/vào phòng và báo lỗi tại ô nhập. App đếm chính xác theo quy tắc trên; server cũng kiểm tra nhưng được phép đếm gần đúng, với điều kiện **cho kết quả giống app trên mọi ca của bộ dữ liệu test tên hiển thị** (rỗng, toàn dấu cách, 20/21 ký tự, chữ có dấu dựng sẵn và tổ hợp, emoji ghép, màu da, cờ). Ca lạ ngoài bộ này có thể lệch giữa app và server.
- **AC9** Given đang ở trong một phòng, Then không tạo hay vào được phòng khác; phải rời phòng hiện tại trước (mỗi người chỉ ở 1 phòng một lúc). Trường hợp tắt app rồi mở lại khi server chưa tính mình rời phòng cũ (chưa quá 60 giây, FR-010 AC6): bấm Tạo phòng hoặc Vào phòng thì bị từ chối, hiện "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút." và ở lại màn hiện tại; app **không** tự rời phòng cũ sớm.
- **AC10** Given 2 người cùng lúc vào một phòng đang chờ, Then đúng 1 người vào được, người kia nhận "Phòng đã đủ người".

### FR-009 — Đồng bộ nước đi online
- **AC1** Given đến lượt tôi, When tôi đặt quân, Then máy đối thủ thấy quân đó trong ≤ 1 giây (đo trong **mạng chuẩn**).
- **AC2** Given không phải lượt tôi, Then tôi không đặt được quân; nếu client bị sửa để cố gửi, **server từ chối**.
- **AC3** Given ô đã có quân hoặc ván đã kết thúc, Then server từ chối nước đi.
- **AC4** Kết quả thắng/thua/hòa do **server xác định**, hai máy hiển thị cùng một kết quả.
- **AC5** Given mạng chập chờn, When nước đi gửi thất bại, Then quân bị gỡ lại và báo "Gửi thất bại, thử lại". App **không tự gửi lại**; người chơi tự chạm lại ô nếu muốn. Nếu nước đi thực ra đã tới server nhưng mất phản hồi, app vẫn báo như trên; khi kết nối lại, bàn hiển thị theo trạng thái của server nên quân đó hiện lại (và lượt chuyển sang đối thủ).

### FR-010 — Mất kết nối, đầu hàng và rời phòng online

Không có chức năng vào lại phòng: đã rời phòng (theo bất kỳ cách nào) thì không quay lại ván đó được.

- **AC1** Given đối thủ mất kết nối (mất mạng, tắt app, hoặc đưa app xuống nền), Then tôi thấy trạng thái "Đối thủ đang offline" trong ≤ 15 giây; nếu đối thủ kết nối lại trước khi bị tính rời (AC6), trạng thái tự ẩn trong ≤ 15 giây kể từ lúc đối thủ kết nối lại. Trạng thái này hiện như nhau khi đang chơi và khi ván đã kết thúc (đang chờ "Chơi lại"); nếu đối thủ bị tính rời thì chuyển sang "Đối thủ đã rời phòng" (AC6, FR-011 AC4). Trong lúc đối thủ offline, nếu đang là lượt tôi thì tôi vẫn đặt quân được bình thường; server ghi nhận nước đi và đối thủ thấy khi kết nối lại.
- **AC2** *Bỏ ở v1.1 (C1): không còn vào lại phòng sau khi tắt app.*
- **AC3** Given đang chơi, When bấm "Đầu hàng" và xác nhận, Then đối thủ thắng, ván kết thúc trên cả 2 máy. Huỷ ở hộp xác nhận thì ở lại ván, không có gì thay đổi.
- **AC4** Given ván đang chơi, When một người bấm "Rời phòng" hoặc thoát màn ván bằng nút quay lại và xác nhận, Then tính như đầu hàng ngay: đối thủ thắng và thấy "Đối thủ đã rời phòng". Mở màn Cài đặt từ trong ván (FR-015 AC2) **không** tính là rời.
- **AC5** Given không còn ai trong phòng (cả 2 đã rời, hoặc chủ phòng rời khi đang chờ đối thủ), Then phòng và toàn bộ nước đi bị **xoá ngay**; mã phòng không dùng được nữa ("Không tìm thấy phòng").
- **AC6** Given một người mất kết nối (mất mạng, tắt app, hoặc app ở nền; kể cả chủ phòng đang ở màn chờ đối thủ và người đang nghe điện thoại giữa ván) **liên tục quá 60 giây**, Then người đó bị tính là rời phòng. Sai số cho phép của mốc 60 giây: mất kết nối **dưới 60 giây** thì không bao giờ bị tính rời; **quá 64 giây** thì chắc chắn bị tính rời; từ 60 đến 64 giây có thể chưa bị tính (tuỳ lần liên lạc cuối với server). Hệ quả: nếu ván đang chơi thì đối thủ thắng và thấy "Đối thủ đã rời phòng" không muộn hơn 75 giây kể từ lúc mất kết nối (60 giây + tối đa 15 giây phát hiện như AC1). Nếu là chủ phòng đang chờ đối thủ thì phòng bị xoá theo AC5. Nếu cả 2 cùng mất kết nối quá 60 giây thì cả 2 bị tính rời và phòng bị xoá theo AC5.
- **AC7** Given tôi mất kết nối hoặc đưa app xuống nền **dưới 60 giây** (luôn an toàn, xem sai số ở AC6), When kết nối lại / mở lại app (app chưa bị tắt), Then vẫn ở trong ván, thấy đúng trạng thái bàn hiện tại và chơi tiếp.
- **AC8** Given tôi đã bị tính rời phòng do mất kết nối quá 60 giây, When app của tôi kết nối lại hoặc quay lại từ nền, Then thấy thông báo "Bạn đã rời phòng do mất kết nối quá 60 giây" và về màn hình chính. Nếu app đã bị tắt, mở lại app luôn ở màn hình chính.

### FR-011 — Chơi lại online
- **AC1** Given ván online đã kết thúc, When cả 2 người bấm "Chơi lại", Then ván mới bắt đầu trong cùng phòng và **người thua ván trước đi trước** (cầm X).
- **AC2** Given chỉ 1 người bấm, Then người đó thấy "Đang chờ đối thủ đồng ý".
- **AC3** Given ván trước hòa (chỉ có ở 3×3), Then người đi sau ván trước sẽ đi trước.
- **AC4** Given ván đã kết thúc và đối thủ đã rời phòng (trước khi tôi bấm "Chơi lại", hoặc trong lúc tôi đang chờ đối thủ đồng ý), Then nút "Chơi lại" bị ẩn, tôi thấy "Đối thủ đã rời phòng" và chỉ còn nút "Rời phòng".

### FR-012 — Âm thanh
- **AC1** Given âm thanh đang bật, When một quân được đặt thành công (của mình, của máy, hoặc của đối thủ online), Then phát tiếng **đặt quân** đúng 1 lần. *(Kiểm tra tay: tiếng ngắn kiểu quân cờ gỗ gõ lên bàn, giống các app đánh cờ; bắt đầu trong ≤ 100 ms.)*
- **AC2** Given đặt quân không hợp lệ, Then không phát âm thanh.
- **AC3** Given ván kết thúc và **tôi thắng** (đấu máy, online), Then phát âm thanh **thắng**, file dài 1–2 giây. Ở chế độ 2 người cùng máy, ai thắng cũng phát âm thanh thắng. Ở online, thắng vì đối thủ đầu hàng hoặc rời phòng (bấm nút hay mất kết nối quá 60 giây) cũng phát âm thanh thắng như thường. *(Kiểm tra tay: nghe vui vẻ.)*
- **AC4** Given ván kết thúc và **tôi thua** (đấu máy, online), Then phát âm thanh **thua**, file dài 1–2 giây. Ở online: bấm "Đầu hàng" và xác nhận → phát âm thua; bấm "Rời phòng" hoặc quay lại và xác nhận khi ván đang chơi → phát âm thua rồi về màn hình chính; bị tính rời do mất kết nối quá 60 giây (FR-010 AC6) → **không** phát âm thanh, chỉ hiện thông báo của FR-010 AC8. *(Kiểm tra tay: nghe buồn.)*
- **AC5** Given ván hòa, Then **cả 2 người chơi** nghe cùng một âm thanh **hòa**, file dài **0,8–1,2 giây**, khác file thắng và thua. *(Kiểm tra tay: nghe trung tính.)*
- **AC6** Given máy đang ở chế độ im lặng (iOS) / âm lượng 0, Then app không ép phát tiếng. Test tự động kiểm tra app dùng chế độ âm thanh tôn trọng nút im lặng; *(kiểm tra tay: gạt nút im lặng trên iPhone thật thì không nghe tiếng)*.
- **AC7** Không có hiệu ứng rung.
- **AC8** File âm thanh là loại miễn phí bản quyền (CC0 hoặc tương đương), ghi rõ nguồn và giấy phép trong tài liệu dự án.
- **AC9** Given nước đi cuối làm ván kết thúc, Then phát tiếng đặt quân trước, âm kết quả (thắng/thua/hòa) ngay sau đó, không phát chồng lên nhau.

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
- **AC2** Mở được từ màn hình chính và từ trong ván (không làm mất ván đang chơi; ở chế độ online không tính là rời phòng).
- **AC3** Given đang ở trong một phòng online, When đổi tên hiển thị trong Cài đặt, Then tên mới chỉ áp dụng cho phòng tạo/vào sau; tên trong phòng hiện tại không đổi.

## 5. Yêu cầu phi chức năng

| Mã | Yêu cầu |
|---|---|
| NFR-001 | Chạy được trên iOS Simulator và Android Emulator; thiết bị thật tối thiểu Android 8.0 (API 26), iOS 15 |
| NFR-002 | Chế độ đấu máy và 2 người cùng máy hoạt động hoàn toàn không cần mạng |
| NFR-003 | Chi phí hạ tầng = 0đ, chỉ dùng công cụ/dịch vụ miễn phí |
| NFR-004 | Không commit secret; cấu hình backend lấy từ file môi trường không đưa lên git |
| NFR-005 | Cuộn/phóng bàn vô hạn có 300 quân giữ được ≥ 50 khung hình/giây trên **máy ảo chuẩn** (Pixel 6, Android 14 / API 34, 4 GB RAM, bật tăng tốc phần cứng, chạy trên máy Mac của Mon) |
| NFR-006 | Luật chơi và AI tách khỏi giao diện, kiểm thử được độc lập không cần chạy app |
| NFR-007 | Mọi input từ người dùng và từ mạng đều được kiểm tra hợp lệ (constitution mục 5) |
| NFR-008 | Mọi tính năng có test tự động: mỗi AC ≥ 1 test; Mon (QA) duyệt bộ test trước khi implement (bước 7). **Ngoại lệ kiểm tra tay** (chỉ các phần ghi "kiểm tra tay" ở FR-012): cảm nhận âm thanh của AC1, AC3, AC4, AC5; độ trễ ≤ 100 ms của AC1; nút im lặng iOS của AC6. Mon nghe thử 1 lần trên máy thật và ghi kết quả vào báo cáo Converge. Phần đo được của các AC này (âm nào được gọi, độ dài file, công tắc, chế độ âm thanh) vẫn có test tự động |
| NFR-009 | Chỉ hỗ trợ màn hình dọc (khoá xoay ngang); máy tính bảng chạy giống điện thoại |

## 6. Ngoài phạm vi

- Tài khoản đăng nhập email/mạng xã hội, bảng xếp hạng, chat, ghép trận ngẫu nhiên, quảng cáo, phát hành store, đa ngôn ngữ.
- Rung (haptic).
- Đi lại (undo): quân đã đặt không đi lại được ở mọi chế độ.
- Lưu lịch sử, đếm tỉ số: chỉ hiển thị kết quả của ván vừa đấu.
- Hẹn giờ mỗi nước, ở mọi chế độ.
- Luật "chặn 2 đầu" kiểu caro Việt Nam (để dành, có thể làm sau như một tuỳ chọn).
- **Vào lại phòng online** sau khi đã rời (kể cả rời do tắt app hoặc mất kết nối quá 60 giây).
- Khôi phục ván offline sau khi tắt app.
- Màn hình ngang và giao diện riêng cho máy tính bảng.
- Thông báo khi **chính mình** mất kết nối lúc app đang mở (ngoài lúc gửi nước đi, FR-009 AC5): app tự thử liên lạc lại im lặng, không hiện dòng trạng thái.

## 7. Câu hỏi còn mở

> Không còn câu hỏi mở. C1–C10, B1–B16 (checklist lần 1) và D1–D8, E1–E5 (checklist lần 2) đã trả lời và chuyển xuống mục 8.

## 8. Clarifications

### 2026-12-08 (v1.0)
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

### 2026-12-08 (v1.1, sau checklist bước 4 — Mon trả lời với vai QA)
- **H:** C1 "Thoát màn ván" gồm những thao tác nào? → **Đ:** Mọi cách rời màn ván đều tính là rời phòng → thua, kể cả tắt app; bỏ vào lại phòng. Đưa app xuống nền quá 60 giây cũng tính là rời; dưới 60 giây vẫn chơi tiếp. Mở Cài đặt không tính là rời (ảnh hưởng: thuật ngữ, mục 1.2b, FR-001 AC3, FR-010 AC2/AC4/AC6/AC7/AC8, FR-015 AC2, mục 6)
- **H:** C2 Người vào phòng có phải chọn loại bàn không? → **Đ:** Không, dùng loại bàn của phòng; màn ván hiện loại bàn (ảnh hưởng: FR-001 AC2)
- **H:** C3 Đối thủ đã rời (trước hoặc trong lúc chờ "Chơi lại") thì sao? → **Đ:** Ẩn "Chơi lại", hiện "Đối thủ đã rời phòng", chỉ còn nút Rời phòng (ảnh hưởng: FR-011 AC4)
- **H:** C4 Đối thủ mất kết nối: bao lâu thì hiện, ván chờ đến bao giờ? → **Đ:** Hiện "Đối thủ đang offline" trong ≤ 15 giây; mất kết nối quá 60 giây (tắt app, mất mạng, ở nền) tính là rời phòng → đối thủ thắng (ảnh hưởng: FR-010 AC1, AC6)
- **H:** C5 "Máy ảo Android tầm trung" là cấu hình nào? → **Đ:** Pixel 6, Android 14 (API 34), 4 GB RAM, bật tăng tốc phần cứng, chạy trên Mac (ảnh hưởng: thuật ngữ "Máy ảo chuẩn", NFR-005, FR-007 AC6)
- **H:** C6 "Mạng bình thường" là gì? → **Đ:** Wi-Fi ổn định tới server kiểm thử; đo 20 lần, đạt nếu ≥ 19/20 lần trong ngưỡng (ảnh hưởng: thuật ngữ "Mạng chuẩn", FR-008 AC2, FR-009 AC1)
- **H:** C7 Chấp nhận kiểm tra tay cho phần cảm nhận âm thanh và nút im lặng iOS? → **Đ:** Có; phần đo được vẫn test tự động, phần cảm nhận, trễ ≤ 100 ms và nút im lặng Mon nghe tay 1 lần, ghi vào báo cáo Converge (ảnh hưởng: mục 1, NFR-008, FR-012 AC1, AC3–AC6)
- **H:** C8 Cách đo AI vô hạn? → **Đ:** a) tỉ lệ AC5 đo ở độ sâu cố định, giới hạn thời gian test riêng; b) thế "phải chặn" đúng nếu là một trong các nước chặn được; c) "50%" = 200 lần có seed, nhận 35–65%; d) "ba thoáng" = 3 quân liền, 2 đầu trống, không tính ba gãy (ảnh hưởng: FR-007 AC3, AC4, AC5, AC6)
- **H:** C9 Chữ lỗi vào phòng và kết quả online? → **Đ:** "Không tìm thấy phòng" / "Phòng đã đủ người" / "Phòng đã kết thúc"; online "Bạn thắng" / "Bạn thua" / "Hòa" (ảnh hưởng: FR-008 AC3, FR-004 AC1)
- **H:** C10 AI vô hạn đi trước trên bàn trống đặt ở đâu? → **Đ:** Mọi mức đặt ở (0,0) (ảnh hưởng: FR-007 AC3, AC8)
- **H:** B1–B16 trường hợp biên? → **Đ:** Đồng ý cả nhóm theo đề xuất mặc định của checklist. Ghi vào thân spec: B1 → FR-008 AC5, AC8; B2 → FR-008 AC6; B3 → FR-004 AC1; B4 → FR-008 AC3; B5 → FR-004 AC2; B6 → FR-004 AC5; B7 → FR-004 AC6, mục 6; B8 → FR-012 AC9; B9 → FR-003 AC9; B10 → mục 1.2b, FR-003 AC8; B11 → NFR-009, mục 6; B12 → FR-009 AC5; B13 → FR-015 AC3; B14 → FR-008 AC9; B15 → FR-001 AC3, FR-010 AC3; B16 → FR-008 AC10
- **Suy ra khi ghi thân spec (Mon (PO) xác nhận khi duyệt v1.1, 2026-12-08):** (1) FR-010 AC6: đối thủ thấy kết quả không muộn hơn 75 giây kể từ lúc mất kết nối (60 giây + 15 giây phát hiện, cùng sai số với AC1), để có ngưỡng test được. (2) FR-010 AC6: cả 2 cùng mất kết nối quá 60 giây thì phòng bị xoá như phòng trống, không hiển thị kết quả cho ai. (3) FR-010 AC8: người bị tính rời do mất kết nối thấy thông báo "Bạn đã rời phòng do mất kết nối quá 60 giây" rồi về màn chính. (4) Tắt app rồi mở lại trong vòng 60 giây vẫn không vào lại được ván (không có vào lại phòng); người đó bị tính rời khi đủ 60 giây.

### 2026-12-08 (v1.2, sau checklist bước 4 lần 2 — Mon trả lời với vai QA: đồng ý toàn bộ đề xuất)
- **H:** D1 Tắt app rồi mở lại, tạo/vào phòng mới khi server chưa gỡ khỏi phòng cũ (≤ 60 s)? → **Đ:** Từ chối, hiện "Bạn vẫn đang ở trong một phòng khác. Thử lại sau 1 phút."; không tự rời phòng cũ sớm (ảnh hưởng: FR-008 AC9)
- **H:** D2 Sai số của mốc 60 giây? → **Đ:** Dưới 60 s không bao giờ bị tính rời; quá 64 s chắc chắn bị tính rời; 60–64 s có thể chưa; ngưỡng 75 s cho đối thủ thấy kết quả giữ nguyên (ảnh hưởng: thuật ngữ "Rời phòng", FR-010 AC6, AC7)
- **H:** D3 Server đếm độ dài tên gần đúng được không? → **Đ:** Được: app đếm chính xác; server đếm gần đúng, khớp app trên mọi ca của bộ dữ liệu test tên hiển thị (ảnh hưởng: FR-008 AC8)
- **H:** D4 "Âm hòa dài khoảng 1 giây" là bao nhiêu? → **Đ:** 0,8–1,2 giây (ảnh hưởng: FR-012 AC5)
- **H:** D5 Luật 60 s có áp dụng khi chủ phòng đang chờ và khi có cuộc gọi giữa ván? → **Đ:** Có, áp dụng như nhau; chủ phòng ở nền quá 60 s thì phòng bị xoá; nghe điện thoại quá 60 s giữa ván là thua (ảnh hưởng: thuật ngữ "Mất kết nối", FR-010 AC6)
- **H:** D6 Chính mình mất mạng lúc app đang mở thì có thông báo không? → **Đ:** Không; thử liên lạc lại im lặng; ghi vào Ngoài phạm vi (ảnh hưởng: thuật ngữ "Mất kết nối", mục 6)
- **H:** D7 "Đối thủ đang offline" tự ẩn sau bao lâu? → **Đ:** ≤ 15 giây kể từ khi đối thủ kết nối lại (ảnh hưởng: FR-010 AC1)
- **H:** D8 Âm thanh thua khi rời phòng? → **Đ:** Đầu hàng → âm thua; rời bằng nút/quay lại khi đang chơi → âm thua rồi về màn chính; bị tính rời do mất kết nối → không phát âm, chỉ hiện thông báo FR-010 AC8 (ảnh hưởng: FR-012 AC4)
- **H:** E1–E5 trường hợp biên? → **Đ:** Đồng ý cả nhóm theo đề xuất mặc định. Ghi vào thân spec: E1 (chủ phòng quay lại ở màn chờ: hỏi xác nhận, phòng bị xoá, không tính thắng thua) → FR-001 AC3, thuật ngữ "Rời phòng"; E2 (đối thủ offline mà đến lượt mình: vẫn đặt quân được) → FR-010 AC1; E3 (trạng thái offline vẫn hiện khi ván đã kết thúc, quá 60 s chuyển sang "Đối thủ đã rời phòng") → FR-010 AC1; E4 (thắng vì đối thủ rời vẫn có âm thắng) → FR-012 AC3; E5 (nước tới server nhưng mất phản hồi: báo lỗi, bàn tải lại theo server) → FR-009 AC5

### 2026-12-09 (v1.3, sau bước 6 Analyze)
- **H:** Q1 của `analysis.md`: Flutter 3.50.2 (bản dự án ghim) tạo project với iOS deployment target 15.0, spec ghi iOS 13. Giữ 13 hay đổi? → **Đ:** Đổi lên **iOS 15** (Mon chọn 2026-12-09; app không lên store, chỉ chạy Simulator và máy của Mon). Thay câu trả lời Q9 phần iOS (ảnh hưởng: NFR-001)

### 2026-12-10 (v1.4, sau bước 9 Converge phase 1)
- **H:** G1 của `converge-report.md` phase 1: bấm "Ván mới" khi bàn còn trống có hỏi xác nhận không? → **Đ:** Không hỏi, vì không có gì để mất (ảnh hưởng: FR-004 AC3, thuật ngữ "Ván đang dở")
- **H:** G2: bấm quay lại khi ván đã kết thúc hoặc bàn còn trống (offline) có hỏi xác nhận không? → **Đ:** Không hỏi, về màn hình chính ngay (ảnh hưởng: FR-001 AC3). Phần online giữ nguyên theo FR-010

### 2026-12-10 (v1.5, sau bước 9 Converge phase 4)
- **H:** Mục 4 số 3 của `converge-report.md` phase 4: mốc 0,3–0,8 s (FR-006 AC5) và ≤ 1,5 s (FR-007 AC6) tính từ lúc nào, và máy có đặt quân khi hộp xác nhận đang mở không? → **Đ:** Tính từ lúc tới lượt máy (máy tính nước song song với độ trễ). Khi hộp xác nhận Ván mới hoặc rời ván đang mở, máy không đặt quân dưới hộp, kể cả đã quá mốc; chọn "Huỷ" thì máy đặt quân ngay nếu đã tới mốc, chọn "Đồng ý" thì nước bị huỷ như FR-004 AC5 (ảnh hưởng: FR-006 AC5, FR-007 AC6)

## Lịch sử thay đổi

| Version | Ngày | Thay đổi |
|---|---|---|
| 0.1 | 2026-12-08 | Bước 1 Specify: bản nháp đầu |
| 0.2 | 2026-12-08 | Bước 2 Clarify: Q1–Q10 và comment của Mon |
| 0.3 | 2026-12-08 | Bước 2 Clarify: Q11–Q15 |
| 0.4 | 2026-12-08 | Chuyển sang đúng `spec-template.md`; thêm US, bảng FR + ưu tiên, Clarifications; bỏ chi tiết công nghệ khỏi AC; thêm AC lỗi FR-008 AC7–AC8; NFR-005 có con số |
| 1.0 | 2026-12-08 | **Mon (PO) duyệt — spec khoá.** Mọi thay đổi sau này phải quay lại bước 2 và ghi vào bảng này. Bản lưu: `archive/spec-v1.0.md` |
| 1.1 | 2026-12-08 | Bước 2 Clarify lần 2, theo checklist bước 4 (`result: fail`) và câu trả lời C1–C10, B1–B16 của Mon (QA). **Thay đổi lớn:** bỏ vào lại phòng (FR-010 AC2); mất kết nối/ở nền/tắt app quá 60 giây = rời phòng = thua (FR-010 AC6–AC8); trạng thái offline hiện trong ≤ 15 giây (FR-010 AC1). Thêm thuật ngữ Mất kết nối, Rời phòng, Máy ảo chuẩn, Mạng chuẩn; chốt chữ thông báo (FR-004 AC1, FR-008 AC3, AC6); định nghĩa cách đo AI vô hạn (FR-007 AC3–AC6, AC8 mới); ngoại lệ kiểm tra tay âm thanh (NFR-008, FR-012); thêm AC: FR-003 AC9, FR-004 AC5–AC6, FR-008 AC9–AC10, FR-010 AC7–AC8, FR-011 AC4, FR-012 AC9, FR-015 AC3; thêm NFR-009 (chỉ màn dọc); mục 6 thêm 3 dòng; sửa thứ tự dòng 0.4/1.0 trong bảng này. **Mon (PO) duyệt v1.1 ngày 2026-12-08** (kể cả 4 điểm suy ra ở mục 8) |
| 1.2 | 2026-12-08 | Bước 2 Clarify lần 3, theo checklist bước 4 lần 2 (`result: fail` nhỏ: S2, S3, S5) và câu trả lời D1–D8, E1–E5 của Mon (QA). **Chỉ thêm câu làm rõ, không đổi thiết kế, không thêm/bỏ AC:** chữ thông báo khi còn ở phòng cũ (FR-008 AC9); sai số mốc 60 giây, áp dụng cả màn chờ và cuộc gọi (§1.1, FR-010 AC6, AC7); ngưỡng tự ẩn "Đối thủ đang offline" và hành vi khi đối thủ offline (FR-010 AC1); server đếm tên gần đúng (FR-008 AC8); âm hòa 0,8–1,2 giây (FR-012 AC5); âm thắng/thua khi rời phòng (FR-012 AC3, AC4); xác nhận khi rời màn chờ (FR-001 AC3); nước đi mất phản hồi (FR-009 AC5); mục 6 thêm 1 dòng. Bản lưu v1.1: `archive/spec-v1.1.md`. **Mon (PO) duyệt v1.2 ngày 2026-12-08** |
| 1.3 | 2026-12-09 | Theo bước 6 Analyze (Q1): NFR-001 đổi iOS tối thiểu từ 13 lên **15** cho khớp Flutter 3.50.2. Không đổi gì khác. Bản lưu v1.2: `archive/spec-v1.2.md`. **Mon (PO) duyệt ngày 2026-12-09** |
| 1.4 | 2026-12-10 | Theo bước 9 Converge phase 1 (G1, G2): thêm thuật ngữ "Ván đang dở"; FR-001 AC3 và FR-004 AC3 chỉ hỏi xác nhận khi ván đang dở. Chỉ làm rõ chữ, khớp hành vi đã có ở bước 8 phase 1, không thêm AC. Test cho 2 trường hợp mới viết ở `P2-B7`. Bản lưu v1.3: `archive/spec-v1.3.md`. **Mon (PO) duyệt ngày 2026-12-10** |
| 1.5 | 2026-12-10 | Theo bước 9 Converge phase 4 (mục 4 số 3): FR-006 AC5 và FR-007 AC6 ghi rõ mốc thời gian tính từ lúc tới lượt máy, và ngoại lệ máy chờ khi hộp xác nhận Ván mới/rời ván đang mở. Chỉ làm rõ chữ, khớp hành vi Mon chốt ở `P4-B7` và test đã khoá, không thêm AC, không đổi test. Bản lưu v1.4: `archive/spec-v1.4.md`. **Mon (PO) duyệt ngày 2026-12-10** |
