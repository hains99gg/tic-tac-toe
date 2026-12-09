# ADR-0002: Modular monolith, lõi Dart thuần, Riverpod

- **Trạng thái:** accepted
- **Ngày:** 2026-12-08
- **Người quyết định:** Mon (Tech lead)
- **Liên quan:** specs/001-tic-tac-toe

## Bối cảnh

Constitution mục 2 mặc định modular monolith, module không đọc dữ liệu của nhau. NFR-006 yêu cầu luật chơi và AI tách khỏi giao diện, test được độc lập. Online cần thay backend thật bằng bản giả khi test (NFR-008). AI vô hạn phải chạy không làm giật UI (FR-007 AC6).

## Các phương án

1. **`setState` + truyền tham số thủ công** — ưu: đơn giản nhất, không dependency; nhược: controller online khó tách và khó thay bằng bản giả trong test, phải tự viết cơ chế tiêm phụ thuộc.
2. **Riverpod (`flutter_riverpod`, không codegen)** — ưu: tiêm phụ thuộc + ghi đè provider trong test, không cần `BuildContext`; nhược: thêm khái niệm cho người mới.
3. **Bloc** — ưu: cấu trúc chặt; nhược: nhiều boilerplate (event, state class) cho app nhỏ.

## Quyết định

Chia `lib/modules/` theo nghiệp vụ: `game_core`, `ai` (Dart thuần, không import Flutter), `settings`, `sound`, `board_ui`, `local_play`, `online`. Module chỉ gọi nhau qua file export công khai. State và tiêm phụ thuộc bằng `flutter_riverpod` dạng `Notifier`, không codegen.

## Lý do

Đúng constitution mục 2 và NFR-006. Riverpod là cách ít code nhất để thay `OnlineRepository`, `SoundPlayer`, `SettingsRepository` bằng bản giả trong test. Đã được Mon duyệt (Q10).

## Hệ quả

- Tích cực: luật và AI test bằng unit test nhanh; AI chạy được trong Isolate vì không dính Flutter.
- Đánh đổi: thêm một thư viện phải học; 7 module là nhiều so với app nhỏ.
- Khi nào cần xem lại: module nào chỉ còn 1 file và không có test riêng thì gộp; nếu cần chia sẻ `game_core` với server Dart (ADR-0004 bị thay) thì tách thành package riêng.
