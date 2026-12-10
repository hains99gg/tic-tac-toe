// Bàn vô hạn (T-402 – T-405, plan §3.4).
//
// `InteractiveViewer.builder` + `CustomPainter` chỉ vẽ ô đang nhìn thấy; ô gốc
// 40 px, phóng 0,5–2,0; cảnh 20 001 × 20 001 ô (−10 000 … 10 000),
// `boundaryMargin` 0. Chạm (`onTapUp`) đổi toạ độ màn hình → ô bằng ma trận
// nghịch đảo; vuốt không đặt quân. Mở ván / ván mới căn giữa ô (0,0).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

const double _cell = 40;
const int _bound = 10000;
const double _scene = (2 * _bound + 1) * _cell;

Offset _centerOf(Cell c) => Offset(
  (c.x + _bound) * _cell + _cell / 2,
  (c.y + _bound) * _cell + _cell / 2,
);

class InfiniteBoard extends StatefulWidget {
  const InfiniteBoard({
    super.key,
    required this.cells,
    this.winLine = const [],
    this.lastMove,
    this.onCellTap,
  });

  final Map<Cell, Mark> cells;
  final List<Cell> winLine;
  final Cell? lastMove;
  final ValueChanged<Cell>? onCellTap;

  @override
  State<InfiniteBoard> createState() => InfiniteBoardState();
}

class InfiniteBoardState extends State<InfiniteBoard>
    with SingleTickerProviderStateMixin {
  final _tc = TransformationController();
  Size? _size;
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  Animation<Matrix4>? _tween;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      if (_tween != null) _tc.value = _tween!.value;
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _tc.dispose();
    super.dispose();
  }

  Matrix4 _matrixFor(Cell c, double scale) {
    final s = _size!;
    final p = _centerOf(c);
    var tx = s.width / 2 - p.dx * scale;
    var ty = s.height / 2 - p.dy * scale;
    tx = tx.clamp(s.width - _scene * scale, 0.0);
    ty = ty.clamp(s.height - _scene * scale, 0.0);
    return Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void _center() {
    if (_size != null) _tc.value = _matrixFor((x: 0, y: 0), 1);
  }

  void goToLastMove() {
    final c = widget.lastMove;
    if (c == null || _size == null) return;
    _tween = Matrix4Tween(
      begin: _tc.value.clone(),
      end: _matrixFor(c, _tc.value.getMaxScaleOnAxis()),
    ).animate(_anim);
    _anim.forward(from: 0);
  }

  @override
  void didUpdateWidget(InfiniteBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cells.isNotEmpty && widget.cells.isEmpty) _center();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (_size != size) {
          final first = _size == null;
          _size = size;
          if (first) _center();
        }
        return ClipRect(
          child: GestureDetector(
            onTapUp: widget.onCellTap == null
                ? null
                : (d) {
                    final p = _tc.toScene(d.localPosition);
                    final c = (
                      x: (p.dx / _cell).floor() - _bound,
                      y: (p.dy / _cell).floor() - _bound,
                    );
                    widget.onCellTap!(c);
                  },
            child: InteractiveViewer.builder(
              transformationController: _tc,
              boundaryMargin: EdgeInsets.zero,
              minScale: 0.5,
              maxScale: 2.0,
              builder: (context, quad) {
                final xs = [
                  quad.point0.x,
                  quad.point1.x,
                  quad.point2.x,
                  quad.point3.x,
                ];
                final ys = [
                  quad.point0.y,
                  quad.point1.y,
                  quad.point2.y,
                  quad.point3.y,
                ];
                final view = Rect.fromLTRB(
                  xs.reduce(math.min),
                  ys.reduce(math.min),
                  xs.reduce(math.max),
                  ys.reduce(math.max),
                );
                return SizedBox(
                  width: _scene,
                  height: _scene,
                  child: CustomPaint(
                    painter: _Painter(
                      view: view,
                      cells: widget.cells,
                      win: widget.winLine.toSet(),
                      bg: scheme.surface,
                      grid: scheme.outlineVariant,
                      winBg: scheme.primaryContainer,
                      xColor: scheme.primary,
                      oColor: scheme.tertiary,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _Painter extends CustomPainter {
  _Painter({
    required this.view,
    required this.cells,
    required this.win,
    required this.bg,
    required this.grid,
    required this.winBg,
    required this.xColor,
    required this.oColor,
  });

  final Rect view;
  final Map<Cell, Mark> cells;
  final Set<Cell> win;
  final Color bg, grid, winBg, xColor, oColor;

  @override
  void paint(Canvas canvas, Size size) {
    final r = view.intersect(Offset.zero & size);
    canvas.drawRect(r, Paint()..color = bg);
    final x0 = (r.left / _cell).floor(), x1 = (r.right / _cell).ceil();
    final y0 = (r.top / _cell).floor(), y1 = (r.bottom / _cell).ceil();
    for (final c in win) {
      final rr = Rect.fromLTWH(
        (c.x + _bound) * _cell,
        (c.y + _bound) * _cell,
        _cell,
        _cell,
      );
      canvas.drawRect(rr, Paint()..color = winBg);
    }
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = x0; i <= x1; i++) {
      canvas.drawLine(
        Offset(i * _cell, r.top),
        Offset(i * _cell, r.bottom),
        gp,
      );
    }
    for (var j = y0; j <= y1; j++) {
      canvas.drawLine(
        Offset(r.left, j * _cell),
        Offset(r.right, j * _cell),
        gp,
      );
    }
    for (final e in cells.entries) {
      final gx = e.key.x + _bound, gy = e.key.y + _bound;
      if (gx < x0 - 1 || gx > x1 || gy < y0 - 1 || gy > y1) continue;
      final rr = Rect.fromLTWH(gx * _cell, gy * _cell, _cell, _cell).deflate(9);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = e.value == Mark.x ? xColor : oColor;
      if (e.value == Mark.x) {
        canvas.drawLine(rr.topLeft, rr.bottomRight, p);
        canvas.drawLine(rr.topRight, rr.bottomLeft, p);
      } else {
        canvas.drawCircle(rr.center, rr.width / 2, p);
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) => true;
}
