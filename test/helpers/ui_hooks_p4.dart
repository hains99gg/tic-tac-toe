// Điểm bám cho test phase 4 (bước 7): bàn vô hạn và đấu máy trên bàn vô hạn.
//
// Bổ sung cho `ui_hooks.dart` (phase 1), `ui_hooks_p2.dart` (phase 2) và
// `ui_hooks_p3.dart` (phase 3); ba file đó đã khoá, không sửa. spec.md,
// contracts/ và data-model.md chưa nêu cách widget test tìm bàn vô hạn, đổi
// toạ độ ô sang toạ độ màn hình, hay đọc quân trên một bàn vẽ bằng
// `CustomPainter`. Các quy ước dưới đây do bước 7 phase 4 đề xuất, có hiệu
// lực khi Mon (QA + Tech lead) duyệt PR test phase 4. Bước 8 phải dựng code
// khớp các quy ước này; không sửa file này.
//
// Chữ hiển thị lấy nguyên văn từ spec ở mọi chỗ spec có ghi chữ.

// ---------------------------------------------------------------------------
// Widget bàn vô hạn (FR-003)
// ---------------------------------------------------------------------------
//
// `package:tic_tac_toe/modules/board_ui/board_ui.dart` export thêm:
//
//   class InfiniteBoard extends StatefulWidget (hoặc StatelessWidget) {
//     final Map<Cell, Mark> cells;   // quân đang hiện trên bàn
//     final List<Cell> winLine;      // ô thuộc đường thắng, tô nổi bật
//     final Cell? lastMove;          // nước cuối, dùng cho "Về nước cuối"
//     ...
//   }
//
// - Màn ván bàn vô hạn có **đúng một** `InfiniteBoard`, và không có ô
//   `cellKey(x, y)` của bàn 3×3. Ba trường trên là public, tên đúng như trên;
//   test đọc chúng bằng `tester.widget<InfiniteBoard>(...)` để biết bàn đang
//   hiện những quân nào. Phần vẽ được kiểm tra riêng bằng ảnh chụp (dưới).
// - Bên trong `InfiniteBoard` có **đúng một** `InteractiveViewer` (thường
//   hoặc `.builder`) với `transformationController` khác `null`. Toạ độ
//   "cảnh" (scene, toạ độ con của `InteractiveViewer`):
//     ô (x, y) chiếm hình vuông
//       left = (x + 10000) * kInfiniteCellExtent,
//       top  = (y + 10000) * kInfiniteCellExtent,
//       cạnh = kInfiniteCellExtent;
//     toàn cảnh = 20 001 × 20 001 ô (−10 000 … 10 000, tính cả biên).
//   Ma trận của `transformationController` đổi toạ độ cảnh sang toạ độ cục
//   bộ của render box `InteractiveViewer` (vùng nhìn thấy = cả render box
//   đó). Cỡ ô đang hiện = kInfiniteCellExtent × hệ số phóng của ma trận.
// - Chạm (tap) vào vùng ô trống là đặt quân vào ô đó (FR-003 AC6: vuốt thì
//   không). Quân vẽ ra trong ô của nó, nền ô tô màu đồng nhất (lưới mảnh ở mép
//   ô được), ô thuộc `winLine` có màu nền khác ô thường. Quân phủ dưới một nửa
//   diện tích ô.
// - Bàn vô hạn nằm trong một `RepaintBoundary` nào đó phía trên (route của
//   Navigator đã có sẵn), để test chụp ảnh bằng `toImage`.
//
// Kích thước vùng bàn trên màn điện thoại dọc 360 × 800 điểm ảnh logic phải
// đủ để thấy trọn các ô −3 … 3 quanh (0,0) theo cả 2 chiều khi mở ván.

/// Cạnh một ô theo toạ độ cảnh (plan §3.4: ô gốc 40 px).
const double kInfiniteCellExtent = 40;

/// Biên toạ độ (FR-003 AC8).
const int kInfiniteMaxCoord = 10000;

// ---------------------------------------------------------------------------
// Màn ván bàn vô hạn
// ---------------------------------------------------------------------------
//
// Dùng lại điểm bám phase 1–3: dòng lượt `kTurnX`/`kTurnO` (FR-005 AC1), kết
// quả `kXWins`/`kOWins` (2 người) và `kYouWin`/`kAiWins` (đấu máy), nút
// `kNewGame`, hộp xác nhận `kConfirm`/`kCancel`, nút `kSettings`, quay lại
// bằng nút back hệ thống. Bàn vô hạn không có "Hòa".
//
// Nút "Về nước cuối" (FR-003 AC7, AC9): widget bấm được có chữ đúng
// `kGoToLastMove` hoặc tooltip đúng `kGoToLastMove` (`find.text` hoặc
// `find.byTooltip` tìm thấy đúng 1). Khi bàn chưa có quân: hoặc không có nút
// này, hoặc nút ở trạng thái tắt (semantics `hasEnabledState` = true và
// `isEnabled` = false, như nút Material có `onPressed: null`). Khi bàn đã có
// quân: nút có mặt và bật. Bấm nút: bàn cuộn (có thể có hiệu ứng) tới khi ô
// `lastMove` nằm trọn trong vùng nhìn thấy.
//
// Ván mới (FR-004 AC2) và khi vào ván (FR-003 AC1): ma trận được đặt lại sao
// cho tâm ô (0,0) trùng tâm vùng nhìn thấy.

const String kGoToLastMove = 'Về nước cuối';

// ---------------------------------------------------------------------------
// Đấu máy trên bàn vô hạn (FR-007)
// ---------------------------------------------------------------------------
//
// Đường đi: màn chính → `kModeVsAi` → `kBoardInfinite` → màn thiết lập (cùng
// lựa chọn mức/bên đi trước như phase 3) → `kStart` → màn ván vô hạn.
//
// Dùng lại điểm tiêm phase 3: `aiFactoryProvider`, `aiRunnerProvider`,
// `aiRandomProvider` (ui_hooks_p3.dart). Quy ước thời gian dưới đây **thay
// thế** cách hiểu cũ "gọi AI sau độ trễ" cho cả 2 loại bàn (Mon chốt
// 2026-12-10, phương án "tính song song, từ lúc tới lượt máy"):
//
// - T0 = thời điểm "đến lượt máy" như ui_hooks_p3.dart định nghĩa.
// - Ngay tại T0 (trong khung hình đầu tiên sau thao tác, trước mọi độ trễ),
//   controller gọi `ref.read(aiRunnerProvider)(ai, state)` đúng 1 lần, với
//   `ai` lấy từ `aiFactoryProvider` đúng loại bàn và mức của ván.
// - Độ trễ d = 300 + random.nextInt(501) ms lấy từ `aiRandomProvider` như
//   phase 3. Gọi R = thời điểm có nước để đặt (xem dưới). Máy đặt quân tại
//   max(T0 + d, R).
// - R là thời điểm sớm nhất trong:
//     (a) bộ chạy trả về một ô;
//     (b) bộ chạy báo lỗi → lấy ngay nước dự phòng;
//     (c) T0 + 1500 ms mà bộ chạy chưa xong → lấy ngay nước dự phòng; kết quả
//         về muộn của bộ chạy bị bỏ (không đặt quân thứ hai, không âm thanh).
//   Vì vậy máy luôn đặt quân trong khoảng [T0 + 300 ms, T0 + 1500 ms].
// - Nước dự phòng tính ngay trên isolate chính, **không** đi qua
//   `aiRunnerProvider`:
//     * Bàn 3×3: gọi `chooseMove` của chính AI đúng mức đã chọn (3×3 tính
//       tức thì), để Khó vẫn không thua và Dễ vẫn ngẫu nhiên. Không tạo AI
//       mức khác.
//     * Bàn vô hạn: AI mức Trung bình lấy từ
//       `ref.read(aiFactoryProvider)(BoardType.infinite, Difficulty.medium,
//       random: ...)` (plan §8.2).
// - Trong lúc chờ máy (từ T0 tới khi máy đặt quân): chạm ô trống không đặt
//   quân; vuốt/chụm vẫn cuộn/phóng bàn và nút "Về nước cuối" vẫn dùng được
//   (FR-007 AC6).
// - Huỷ nước máy (FR-004 AC5) như phase 3, áp dụng cả cho nước dự phòng.
// - Hộp xác nhận đang mở (Ván mới hoặc rời ván, FR-001 AC3, FR-004 AC3):
//   máy **không** đặt quân trong lúc hộp còn mở, kể cả khi đã tới mốc
//   max(T0 + d, R) hay mốc 1500 ms; nước đó được giữ lại. Chọn "Huỷ" → hộp
//   đóng, máy đặt quân ngay (trong khung hình kế tiếp) nếu đã tới mốc, nếu
//   chưa thì đặt đúng mốc. Chọn "Đồng ý" → nước bị huỷ như FR-004 AC5. Đây là
//   ngoại lệ duy nhất của mốc ≤ 1500 ms: người chơi đang đọc hộp xác nhận thì
//   bàn không đổi dưới hộp. (Bộ test khoá phase 3
//   `test_FR_004_AC5_dong_y_van_moi_khi_AI_dang_tinh_ket_qua_ve_sau_bi_bo` mở
//   hộp khi máy đang nghĩ và đóng sau mốc 1500 ms, rồi đòi không có âm của
//   nước máy.)
