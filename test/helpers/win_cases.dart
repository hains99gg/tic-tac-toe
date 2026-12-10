// Đọc `test/fixtures/win_cases.json` (contracts/test-fixtures.md §1).
//
// Quy ước bổ sung (bước 7 phase 1):
// - `expect.reject_at.index` đếm từ 0 (nước đầu tiên là index 0).
// - `expect.ends_at_move` đếm từ 1 (như ví dụ trong contract).
// - Nước bị từ chối không làm đổi lượt; nước kế tiếp trong danh sách do cùng
//   người đó đi.

import 'dart:convert';
import 'dart:io';

class WinCase {
  WinCase(this.id, this.boardType, this.moves, this.expect);

  final String id;
  final String boardType;
  final List<List<int>> moves;
  final Map<String, dynamic> expect;

  String get result => expect['result'] as String;
  int? get winLineLen => expect['win_line_len'] as int?;
  int? get endsAtMove => expect['ends_at_move'] as int?;
  int? get rejectIndex =>
      (expect['reject_at'] as Map<String, dynamic>?)?['index'] as int?;
  String? get rejectReason =>
      (expect['reject_at'] as Map<String, dynamic>?)?['reason'] as String?;
}

List<WinCase> loadWinCases({required String boardType}) {
  final raw = jsonDecode(
    File('test/fixtures/win_cases.json').readAsStringSync(),
  ) as List<dynamic>;
  return raw
      .cast<Map<String, dynamic>>()
      .where((c) => c['board_type'] == boardType)
      .map(
        (c) => WinCase(
          c['id'] as String,
          c['board_type'] as String,
          (c['moves'] as List<dynamic>)
              .map((m) => (m as List<dynamic>).cast<int>())
              .toList(),
          c['expect'] as Map<String, dynamic>,
        ),
      )
      .toList();
}
