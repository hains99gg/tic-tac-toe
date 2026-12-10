// Kiểm tra tên hiển thị (FR-008 AC8, contracts/game-core-api.md §4).

import 'package:flutter/widgets.dart' show StringCharacters;

enum NameError { empty, tooLong }

/// Số ký tự người đọc thấy (grapheme): một emoji = 1.
int displayNameLength(String trimmed) => trimmed.characters.length;

/// Cắt khoảng trắng 2 đầu rồi kiểm tra; `null` = hợp lệ.
NameError? validateDisplayName(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return NameError.empty;
  if (displayNameLength(t) > 20) return NameError.tooLong;
  return null;
}
