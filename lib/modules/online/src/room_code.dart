// Mã phòng (FR-008 AC6).

final _separators = RegExp('[ -]');
final _valid = RegExp(r'^[A-HJ-NP-Z2-9]{6}$');

/// In hoa, bỏ dấu cách và `-`; không bỏ ký tự khác.
String normalizeRoomCode(String raw) =>
    raw.toUpperCase().replaceAll(_separators, '');

bool isValidRoomCode(String code) => _valid.hasMatch(code);
