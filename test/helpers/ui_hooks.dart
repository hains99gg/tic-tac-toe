// Điểm bám UI cho widget test (bước 7, phase 1).
//
// spec.md, contracts/ và data-model.md chưa nêu cách widget test tìm ô cờ,
// dòng báo lượt hay hộp xác nhận. Các quy ước dưới đây do bước 7 đề xuất và
// được Mon (QA + Tech lead) duyệt khi merge PR test phase 1. Bước 8 phải dựng
// UI khớp các quy ước này; không sửa file này (test đã khoá).
//
// Chữ hiển thị lấy nguyên văn từ spec ở mọi chỗ spec có ghi chữ.

import 'package:flutter/widgets.dart';

/// Ô (x, y) của bàn 3×3 có `ValueKey('cell-x-y')`; chạm vào widget này là đặt
/// quân. `x` theo cột, `y` theo hàng, (0,0) góc trên trái (data-model §1.1).
Key cellKey(int x, int y) => ValueKey<String>('cell-$x-$y');

/// Ô thuộc đường thắng đang được tô nổi bật có thêm một widget con mang
/// `ValueKey('win-x-y')` (FR-004 AC1). Ô không thuộc đường thắng không có key
/// này.
Key winCellKey(int x, int y) => ValueKey<String>('win-$x-$y');

/// Quân trong ô hiển thị bằng một `Text` có đúng chữ `X` hoặc `O`, nằm bên
/// trong widget `cellKey(x, y)`.
const String kMarkX = 'X';
const String kMarkO = 'O';

/// Dòng báo lượt khi ván đang chơi (FR-005 AC1): đúng chữ "Lượt X" / "Lượt O".
const String kTurnX = 'Lượt X';
const String kTurnO = 'Lượt O';

// Chữ trên màn hình chính (FR-001 AC1, nguyên văn spec).
const String kModeVsAi = 'Đấu với máy';
const String kModeTwoPlayer = '2 người cùng máy';
const String kModeOnline = 'Chơi online';

/// Nút Cài đặt: có chữ "Cài đặt" hoặc là nút biểu tượng có tooltip "Cài đặt".
const String kSettings = 'Cài đặt';

// Lựa chọn loại bàn (FR-001 AC2): mỗi lựa chọn là một widget bấm được có chữ
// chứa "3×3" (dấu nhân U+00D7) hoặc "Vô hạn".
const String kBoard3x3 = '3×3';
const String kBoardInfinite = 'Vô hạn';

// Kết quả ván (FR-004 AC1, nguyên văn spec).
const String kXWins = 'X thắng';
const String kOWins = 'O thắng';
const String kDraw = 'Hòa';
const String kYouWin = 'Bạn thắng';
const String kAiWins = 'Máy thắng';
const String kYouLose = 'Bạn thua';

/// Nút "Ván mới" (FR-004 AC2, AC3).
const String kNewGame = 'Ván mới';

/// Hộp xác nhận (FR-001 AC3, FR-004 AC3): có đúng 2 nút chữ "Đồng ý" và "Huỷ".
const String kConfirm = 'Đồng ý';
const String kCancel = 'Huỷ';
