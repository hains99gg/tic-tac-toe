# Contract: Bộ dữ liệu test dùng chung

Hai file JSON trong `test/fixtures/` là nguồn sự thật chung, để luật thắng ở Dart (`game_core`) và PL/pgSQL (`make_move`) không lệch nhau, và để test AI lặp lại được. Các file này thuộc bộ test nên bị **khoá** ở bước 7 cùng với test.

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

≥ 20 thế cờ; mức Khó phải trả lời đúng ≥ 90%.
