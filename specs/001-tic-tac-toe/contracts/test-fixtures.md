# Contract: Bộ dữ liệu test dùng chung

> Cập nhật theo spec v1.1, đã đối chiếu với spec v1.2 (không đổi định dạng). Bản theo spec v1.0 lưu ở `archive/plan-v1.0/contracts/test-fixtures.md`.

Các file JSON trong `test/fixtures/` là nguồn sự thật chung, để luật thắng ở Dart (`game_core`) và PL/pgSQL (`make_move`) không lệch nhau, và để test AI lặp lại được. Các file này thuộc bộ test nên bị **khoá** ở bước 7 cùng với test.

## 1. `win_cases.json`

```json
[
  {
    "id": "inf_diag_6_in_row",
    "board_type": "infinite",
    "moves": [[0,0],[0,1],[1,1],[1,2],[2,2],[2,3],[3,3],[3,4],[5,5],[5,6],[4,4]],
    "expect": {"result": "X", "win_line_len": 6, "ends_at_move": 11}
  }
]
```

| Trường | Ý nghĩa |
|---|---|
| `id` | tên ngắn, duy nhất; tên test chứa `id` và mã FR |
| `board_type` | `classic3x3` hoặc `infinite` |
| `moves` | danh sách `[x, y]` theo thứ tự; X đi trước, luân phiên |
| `expect.result` | `X`, `O`, `draw`, hoặc `ongoing` |
| `expect.win_line_len` | độ dài đường thắng (khi có người thắng) |
| `expect.ends_at_move` | số thứ tự nước kết thúc ván; các nước sau đó (nếu có) phải bị từ chối với `gameOver` / `GAME_NOT_PLAYING` |
| `expect.reject_at` (tuỳ chọn) | `{ "index": n, "reason": "occupied" \| "outOfBounds" }` — nước thứ n phải bị từ chối |

Yêu cầu tối thiểu về nội dung: đủ 8 đường thắng 3×3, hòa 3×3, 4 hướng ở bàn vô hạn với 4 / 5 / 6 quân, đường thắng ở sát biên ±10 000, nước ngoài biên.

Cách dùng:
- Dart: `replay` từng ván qua `GameState.play`, so `result`, `line.length`.
- Server: 2 client ẩn danh tạo/vào phòng rồi gọi `make_move` lần lượt, so `room_state.result`, `len(win_line)` và mã lỗi.

## 2. `infinite_puzzles.json` (FR-007 AC5)

```json
[
  {
    "id": "block_open_three",
    "to_move": "O",
    "moves": [[0,0],[5,5],[1,0],[5,6],[2,0]],
    "kind": "must_block",
    "accept": [[-1,0],[3,0]]
  }
]
```

| Trường | Ý nghĩa |
|---|---|
| `to_move` | quân của máy |
| `moves` | thế cờ dựng bằng chuỗi nước (X đi trước) |
| `kind` | `win_in_1`, `win_in_2`, `win_in_3`, `must_block` |
| `accept` | các ô được coi là trả lời đúng |

≥ 20 thế cờ; mức Khó (chạy với `AiLimits.depth(n)` lấy từ `ai_config.json`) phải trả lời đúng ≥ 90%. Thế `must_block` tính là đúng nếu nước của máy thuộc `accept`, và `accept` phải liệt kê **mọi** ô chặn được (FR-007 AC5).

## 3. `input_cases.json` (FR-008 AC6, AC8; NFR-007)

Giữ quy tắc kiểm tra tên và mã phòng ở Dart (`validateDisplayName`, `normalizeRoomCode` + `isValidRoomCode`) và ở SQL (`display_name_length`, `normalize_room_code`) giống nhau, như `win_cases.json` làm cho luật thắng.

```json
{
  "names": [
    {"id": "spaces_only", "raw": "   ", "expect": "empty"},
    {"id": "emoji_zwj_family_x20", "raw": "👨‍👩‍👧…(20 lần)", "expect": "ok"},
    {"id": "ascii_21", "raw": "abcdefghijklmnopqrstu", "expect": "tooLong"}
  ],
  "codes": [
    {"id": "lower_with_hyphen", "raw": "k7m-2qx", "normalized": "K7M2QX", "expect": "ok"},
    {"id": "has_zero", "raw": "K7M2Q0", "expect": "invalid"},
    {"id": "has_symbol", "raw": "K7M2Q!", "expect": "invalid"},
    {"id": "len_7", "raw": "K7M2QXA", "expect": "invalid"}
  ]
}
```

Yêu cầu tối thiểu: tên rỗng, toàn dấu cách, cắt 2 đầu, đúng 20 và 21 ký tự ASCII, tiếng Việt dựng sẵn (NFC) và tổ hợp (NFD), emoji đơn, emoji ZWJ, emoji có màu da, cờ quốc gia; mã chữ thường, có dấu cách, có `-`, có `0 O 1 I`, có ký tự lạ, dài 5 và 7. Dart chạy trên cả 2 hàm; test server gọi `create_room` / `join_room` và so mã lỗi `INVALID_NAME` / `INVALID_CODE`.

## 4. `ai_config.json`

```json
{ "hard_test_depth": 4, "self_play_games": 50, "easy_block_runs": 200, "easy_block_range": [0.35, 0.65], "seed": 20261208 }
```

Tham số chạy test AI vô hạn (FR-007 AC3, AC5). `hard_test_depth` là giá trị khởi đầu; bước 7 chốt và khoá cùng bộ test.

## Lịch sử thay đổi

| Ngày | Thay đổi | Lý do |
|---|---|---|
| 2026-12-08 | Bản đầu (theo spec v1.0): `win_cases.json`, `infinite_puzzles.json` | Bước 3 lần 1 |
| 2026-12-08 | Thêm `input_cases.json` (tên theo grapheme, chuẩn hoá mã) và `ai_config.json` (độ sâu cố định, 200 lần seed, 35–65%); `accept` của `must_block` phải đủ mọi ô chặn | Spec v1.1: FR-007 AC3, AC5, FR-008 AC6, AC8 |
| 2026-12-08 | Đối chiếu spec v1.2: không đổi file nào. `input_cases.json` là "bộ dữ liệu test tên hiển thị" mà FR-008 AC8 nhắc tới | Spec v1.2: FR-008 AC8 (D3) |
