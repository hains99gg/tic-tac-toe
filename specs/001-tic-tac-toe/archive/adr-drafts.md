# ADR nháp (sẽ tách thành `docs/adr/ADR-00x.md` trong repo)

## ADR-001 — Dùng Flutter cho iOS + Android
- **Bối cảnh:** 1 người, cần 1 codebase cho 2 nền tảng, mục đích học tập, chi phí 0đ.
- **Quyết định:** Flutter stable, Dart.
- **Phương án khác:** React Native (Mon đã biết JS, nhưng Mon chọn Flutter để học); native Swift + Kotlin (gấp đôi công).
- **Hệ quả:** phải học Dart (lộ trình trong tasks.md Phase 0); vẽ bàn vô hạn bằng `CustomPainter` thuận tiện.

## ADR-002 — Modular monolith, lõi Dart thuần, Riverpod
- **Quyết định:** chia `lib/modules/` theo nghiệp vụ (game_core, ai, local_play, online, board_ui, settings). `game_core` và `ai` không import Flutter. State bằng `flutter_riverpod` không codegen.
- **Lý do:** đúng constitution mục 2; luật và AI test bằng unit test nhanh, chạy được trong Isolate; Riverpod giúp thay repository thật bằng giả khi test.
- **Phương án khác:** `setState` + Provider (đơn giản hơn nhưng khó test online controller), Bloc (nhiều boilerplate).

## ADR-003 — Supabase Free làm backend online
- **Quyết định:** Supabase (PostgreSQL + Realtime + Anonymous Auth).
- **Lý do:** khớp PostgreSQL và yêu cầu migration/rollback của constitution; hàm SQL chạy miễn phí để kiểm tra nước đi trên server; Firebase gói Spark không có Cloud Functions.
- **Hệ quả:** project free bị tạm dừng sau 7 ngày không dùng (restore tay); cần viết check thắng bằng PL/pgSQL.

## ADR-004 — Server quyết định nước đi và kết quả online
- **Quyết định:** client không được ghi thẳng vào bảng; mọi thay đổi qua RPC `security definer`, RLS chặn insert/update trực tiếp. Client đặt quân lạc quan rồi đồng bộ theo server.
- **Lý do:** constitution mục 5 (kiểm tra mọi input từ bên ngoài); tránh 2 máy hiển thị kết quả khác nhau.
- **Hệ quả:** logic thắng có 2 bản (Dart + SQL) → khoá bằng test vector chung.

## ADR-005 — Làm việc trên 2 máy qua GitHub
- **Quyết định:** repo GitHub private; push cuối mỗi buổi; cùng phiên bản Flutter (FVM `.fvmrc`); `.gitattributes` ép LF; commit lockfile; `env.json` không lên git.
- **Hệ quả:** phần iOS chỉ kiểm tra được buổi tối trên Mac; lỗi riêng iOS có thể phát hiện chậm 1 buổi.
