// Điểm bám cho test phase 3 (bước 7): đấu với máy trên bàn 3×3.
//
// Bổ sung cho `ui_hooks.dart` (phase 1) và `ui_hooks_p2.dart` (phase 2); hai
// file đó đã khoá, không sửa. spec.md, contracts/ và data-model.md chưa nêu
// cách test tìm lựa chọn mức/bên đi trước, hay cách thay AI, nguồn ngẫu nhiên
// và Isolate bằng bản chạy được trong fake time của widget test. Các quy ước
// dưới đây do bước 7 phase 3 đề xuất, có hiệu lực khi Mon (QA + Tech lead)
// duyệt PR test phase 3. Bước 8 phải dựng code khớp các quy ước này; không
// sửa file này.
//
// Chữ hiển thị lấy nguyên văn từ spec ở mọi chỗ spec có ghi chữ.

// ---------------------------------------------------------------------------
// Module `ai` (contracts/game-core-api.md §2)
// ---------------------------------------------------------------------------
//
// `package:tic_tac_toe/modules/ai/ai.dart` export: `AiPlayer`, `createAi`,
// `AiLimits` (đúng chữ ký contracts §2) và `Difficulty` (enum `easy`,
// `medium`, `hard`, data-model §1.3). `ai` không được phụ thuộc `local_play`
// (plan §3.1), nên `Difficulty` khai báo ở `ai` (hoặc `game_core`);
// `local_play` export lại đúng enum đó, không khai báo enum thứ hai.

// ---------------------------------------------------------------------------
// Màn thiết lập đấu máy (FR-006 AC1)
// ---------------------------------------------------------------------------
//
// Đường đi: màn chính → `kModeVsAi` → chạm lựa chọn `kBoard3x3` → (cùng màn
// hoặc màn kế tiếp) các lựa chọn mức và bên đi trước → nút `kStart` → màn ván.
// Bàn cờ (`cellKey`) chưa xuất hiện khi chưa bấm `kStart`.
//
// - Mỗi lựa chọn là một widget bấm được có **đúng** chữ dưới đây
//   (`find.text` tìm thấy đúng 1).
// - Lựa chọn đang chọn có cờ semantics `selected` hoặc `checked` = true
//   (`ChoiceChip`, `RadioListTile`, `SegmentedButton`… đều có sẵn); lựa chọn
//   không được chọn thì cả hai cờ đều không bật. Mỗi nhóm có đúng 1 lựa chọn
//   đang chọn.
// - Mặc định khi vào màn: `kLevelMedium` và `kSideFirst` (FR-006 AC1).

const String kLevelEasy = 'Dễ';
const String kLevelMedium = 'Trung bình';
const String kLevelHard = 'Khó';

/// Người chơi đi trước, cầm X.
const String kSideFirst = 'Đi trước (X)';

/// Người chơi đi sau, cầm O; máy cầm X và đi nước đầu.
const String kSideSecond = 'Đi sau (O)';

/// Nút vào ván.
const String kStart = 'Bắt đầu';

// ---------------------------------------------------------------------------
// Màn ván đấu máy
// ---------------------------------------------------------------------------
//
// Dùng lại điểm bám phase 1: `cellKey`, `winCellKey`, quân `X`/`O`, nút
// `kNewGame`, hộp xác nhận `kConfirm`/`kCancel`, quay lại bằng nút back hệ
// thống. Kết quả: `kYouWin` / `kAiWins` / `kDraw` (FR-004 AC1); màn đấu máy
// không hiện "X thắng" / "O thắng".

// ---------------------------------------------------------------------------
// Điểm tiêm cho test (Riverpod), export từ
// `package:tic_tac_toe/modules/local_play/local_play.dart`
// ---------------------------------------------------------------------------
//
//   typedef AiFactory = AiPlayer Function(
//       BoardType type, Difficulty level, {required Random random});
//   final aiFactoryProvider = Provider<AiFactory>(...);   // bản thật: createAi
//
//   typedef AiRunner = Future<Cell> Function(AiPlayer ai, GameState state);
//   final aiRunnerProvider = Provider<AiRunner>(...);     // bản thật: Isolate
//
//   final aiRandomProvider = Provider<Random>(...);       // bản thật: Random()
//
// Quy ước hành vi:
// - Controller đấu máy lấy AI bằng `ref.read(aiFactoryProvider)(boardType,
//   difficulty, random: ref.read(aiRandomProvider))`, đúng mức người chơi đã
//   chọn. Gọi lại khi Ván mới hay không là tự do, nhưng mọi lần gọi đều mang
//   đúng loại bàn và mức của ván.
// - Mỗi nước của máy đi qua đúng 1 lần gọi `ref.read(aiRunnerProvider)(ai,
//   state)`; ô trả về được đặt lên bàn (nếu ván chưa bị huỷ).
// - Độ trễ 0,3–0,8 s lấy từ `aiRandomProvider` (contracts §3). Thời điểm
//   "đến lượt máy" (FR-006 AC5) tính từ khung hình đầu tiên sau khi: người
//   chơi chạm ô hợp lệ; bấm `kStart` khi người chơi đi sau; bấm Ván mới (và
//   đồng ý nếu có hỏi) khi người chơi đi sau. Máy phải đặt quân không sớm hơn
//   300 ms và không muộn hơn 800 ms sau thời điểm đó (fake time của widget
//   test, AI chạy qua `aiRunnerProvider` bản test trả kết quả ngay).
// - Trong lúc chờ máy, chạm ô trống không đặt quân, không phát âm thanh.
// - Huỷ nước máy (FR-004 AC5): sau khi người chơi đồng ý Ván mới hoặc rời
//   ván, kết quả của mọi lần gọi `aiRunnerProvider` đã bắt đầu trước đó (kể
//   cả trả về muộn) và mọi hẹn giờ trễ đang chờ đều bị bỏ: không đặt quân lên
//   bàn nào, không phát âm thanh, không ném lỗi.
