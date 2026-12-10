// Điểm bám cho test phase 2 (bước 7): Cài đặt, giao diện sáng/tối, âm thanh.
//
// Bổ sung cho `ui_hooks.dart` của phase 1 (file đó đã khoá, không sửa).
// spec.md, contracts/ và data-model.md chưa nêu cách test tìm công tắc, ô tên
// hay cách cắm bộ phát âm thanh giả vào app. Các quy ước dưới đây do bước 7
// phase 2 đề xuất, có hiệu lực khi Mon (QA + Tech lead) duyệt PR test phase 2.
// Bước 8 phải dựng code khớp các quy ước này; không sửa file này.
//
// Chữ hiển thị lấy nguyên văn từ spec ở mọi chỗ spec có ghi chữ.

// ---------------------------------------------------------------------------
// Màn Cài đặt (FR-015 AC1)
// ---------------------------------------------------------------------------
//
// Mở bằng nút `kSettings` của phase 1 (chữ "Cài đặt" hoặc tooltip "Cài đặt").
// Màn ván offline cũng có nút này (FR-015 AC2).
//
// Trên màn Cài đặt:
// - Có 3 tiêu đề mục: "Âm thanh", "Giao diện", "Tên hiển thị".
// - Có **đúng một** widget `Switch` (Material, kể cả bên trong
//   `SwitchListTile`): đó là công tắc Âm thanh (FR-013 AC1). `Switch.value`
//   = âm thanh đang bật.
// - 3 lựa chọn giao diện luôn hiện sẵn trên màn (không ẩn trong menu thả
//   xuống), mỗi lựa chọn là một widget bấm được có đúng chữ
//   "Theo hệ thống" / "Sáng" / "Tối" (FR-014 AC1).
// - Có **đúng một** `TextField` (hoặc `TextFormField`): ô Tên hiển thị. Tên
//   được lưu khi gõ, khi bấm Xong trên bàn phím, hoặc khi rời màn Cài đặt;
//   không cần nút Lưu riêng.
// - Không có lựa chọn rung (FR-012 AC7).

const String kSectionSound = 'Âm thanh';
const String kSectionTheme = 'Giao diện';
const String kSectionDisplayName = 'Tên hiển thị';

const String kThemeSystem = 'Theo hệ thống';
const String kThemeLight = 'Sáng';
const String kThemeDark = 'Tối';

// ---------------------------------------------------------------------------
// Khoá shared_preferences (data-model §1.4), đọc/ghi bằng API
// `SharedPreferences` (bản thường, không phải `SharedPreferencesAsync`) để
// `SharedPreferences.setMockInitialValues` trong test có tác dụng.
// ---------------------------------------------------------------------------

const String kPrefSoundOn = 'settings.sound_on'; // bool
const String kPrefTheme = 'settings.theme'; // 'system' | 'light' | 'dark'
const String kPrefDisplayName = 'settings.display_name'; // String

// ---------------------------------------------------------------------------
// Âm thanh trong app (FR-012, FR-013)
// ---------------------------------------------------------------------------
//
// `package:tic_tac_toe/modules/sound/sound.dart` export thêm (ngoài các tên
// đã có trong contracts/game-core-api.md §5):
//
//   final soundOutputProvider = Provider<SoundPlayer>(...);
//
// Đây là **đầu ra thô** (bản thật phát bằng `audioplayers`). Test thay bằng
// `RecordingSoundPlayer` qua `ProviderScope.overrides`. Mọi âm thanh của app
// đi qua lớp kiểm tra công tắc Âm thanh rồi mới tới đầu ra này, và lớp đó
// chuyển **nguyên lời gọi** controller đã gọi: `play(e)` thành `play(e)`,
// `playSequence(l)` thành `playSequence(l)`. Công tắc tắt thì đầu ra không
// nhận gì.
//
// `audioContextForPlatform()` (contracts §5) export từ cùng file, trả
// `AudioContext` của `audioplayers`.

// ---------------------------------------------------------------------------
// File âm thanh (FR-012 AC3–AC5, AC8)
// ---------------------------------------------------------------------------

const String kSoundDir = 'assets/sounds';
const List<String> kSoundFiles = [
  'place.wav',
  'win.wav',
  'lose.wav',
  'draw.wav',
];
const String kSoundCredits = 'assets/sounds/CREDITS.md';

// ---------------------------------------------------------------------------
// Tương phản (FR-014 AC4)
// ---------------------------------------------------------------------------
//
// Test lấy màu chữ từ chính `Text`/`Icon` đang hiển thị và màu nền từ các
// widget nền nằm dưới chữ: widget bao ngoài (`Material`, `Container`/
// `DecoratedBox` có màu, `ColoredBox`) hoặc widget anh em vẽ trước trong cùng
// `Stack` (ví dụ lớp tô đường thắng). Vì vậy nền của ô cờ và của nút phải là
// một trong các widget đó, không tô bằng `Ink` hay vẽ tay bằng `CustomPaint`
// ở phase này.
