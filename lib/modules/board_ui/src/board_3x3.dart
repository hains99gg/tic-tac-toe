// Bàn 3×3 (T-105): chạm ô → callback, tô nổi bật đường thắng (FR-004 AC1).

import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

/// Key của ô (x, y): `cell-x-y`. Chạm vào widget mang key này là đặt quân.
Key boardCellKey(int x, int y) => ValueKey<String>('cell-$x-$y');

/// Key của lớp tô nổi bật trong ô thuộc đường thắng: `win-x-y`.
Key boardWinCellKey(int x, int y) => ValueKey<String>('win-$x-$y');

class Board3x3 extends StatelessWidget {
  const Board3x3({
    super.key,
    required this.cells,
    this.winLine = const [],
    this.onCellTap,
  });

  final Map<Cell, Mark> cells;

  /// Các ô thuộc đường thắng, tô nổi bật. Rỗng khi chưa thắng hoặc hòa.
  final List<Cell> winLine;

  /// Gọi khi chạm một ô. `null` = bàn không nhận chạm.
  final ValueChanged<Cell>? onCellTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final win = winLine.toSet();
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        color: scheme.outlineVariant,
        padding: const EdgeInsets.all(2),
        child: Column(
          children: [
            for (var y = 0; y < 3; y++)
              Expanded(
                child: Row(
                  children: [
                    for (var x = 0; x < 3; x++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: _CellView(
                            key: boardCellKey(x, y),
                            cell: (x: x, y: y),
                            mark: cells[(x: x, y: y)],
                            inWinLine: win.contains((x: x, y: y)),
                            onTap: onCellTap,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CellView extends StatelessWidget {
  const _CellView({
    super.key,
    required this.cell,
    required this.mark,
    required this.inWinLine,
    required this.onTap,
  });

  final Cell cell;
  final Mark? mark;
  final bool inWinLine;
  final ValueChanged<Cell>? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = switch (mark) {
      Mark.x => 'X',
      Mark.o => 'O',
      null => null,
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null ? null : () => onTap!(cell),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: scheme.surface),
          if (inWinLine)
            ColoredBox(
              key: boardWinCellKey(cell.x, cell.y),
              color: scheme.primaryContainer,
            ),
          if (text != null)
            Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      color: mark == Mark.x ? scheme.primary : scheme.tertiary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
