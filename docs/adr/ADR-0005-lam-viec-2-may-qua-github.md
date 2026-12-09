# ADR-0005: Làm việc trên 2 máy qua GitHub

- **Trạng thái:** accepted
- **Ngày:** 2026-12-08
- **Người quyết định:** Mon (Tech lead)
- **Liên quan:** specs/001-tic-tac-toe

## Bối cảnh

Mon làm ban ngày trên Windows (máy công ty, chạy được Android Studio và máy ảo) và buổi tối trên MacBook. Build iOS chỉ làm được trên macOS. Constitution: không commit secret.

## Các phương án

1. **GitHub (public từ 2026-12-09), push cuối mỗi buổi** — ưu: miễn phí, có lịch sử, dùng luôn cho PR của quy trình SDD; nhược: quên push là máy kia thiếu code.
2. **Thư mục đồng bộ đám mây (OneDrive/iCloud)** — ưu: tự động; nhược: đồng bộ cả `build/`, `.dart_tool/`, dễ xung đột, không có PR.

## Quyết định

Repo GitHub **public** (Mon đổi từ private ngày 2026-12-09: gói Free chỉ bật được branch protection cho repo public, cần để CI khoá test thật sự chặn merge; dự án chỉ để học và demo, secret nằm trong `env*.json` không commit). Push cuối mỗi buổi; mỗi phase một nhánh theo quy ước của quy trình. Khoá phiên bản Flutter bằng FVM (`.fvmrc`). `.gitattributes` ép LF. Commit `pubspec.lock` và `ios/Podfile.lock`. `env*.json` không lên git, tạo tay trên mỗi máy.

## Lý do

Quy trình SDD dùng PR cho mỗi bước duyệt, nên GitHub là bắt buộc; miễn phí (NFR-003).

## Hệ quả

- Tích cực: 2 máy cùng phiên bản công cụ; CI chạy test trên GitHub Actions.
- Đánh đổi: lỗi riêng iOS phát hiện chậm tới buổi tối.
- Khi nào cần xem lại: thêm người vào dự án, hoặc cần build iOS trên CI.
