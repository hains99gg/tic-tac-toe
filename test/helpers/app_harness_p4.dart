// Hàm dùng chung cho widget test phase 4: đi tới ván bàn vô hạn, đổi toạ độ
// ô ↔ màn hình, chạm/vuốt/chụm trên bàn, đọc quân và chụp ảnh bàn.
// Quy ước cắm vào app: test/helpers/ui_hooks_p4.dart.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/board_ui/board_ui.dart' show InfiniteBoard;
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'app_harness_p3.dart';
import 'ui_hooks.dart';
import 'ui_hooks_p4.dart';

// ---------------------------------------------------------------------------
// Đi tới màn ván
// ---------------------------------------------------------------------------

/// Màn chính → 2 người cùng máy → Vô hạn → màn ván.
Future<void> openTwoPlayerInfinite(WidgetTester tester) async {
  await tester.tap(find.text(kModeTwoPlayer));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining(kBoardInfinite));
  await tester.pumpAndSettle();
}

/// Màn chính → Đấu với máy → Vô hạn → màn thiết lập. Không bấm Bắt đầu.
Future<void> openVsAiInfiniteSetup(WidgetTester tester) async {
  await tester.tap(find.text(kModeVsAi));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining(kBoardInfinite));
  await tester.pumpAndSettle();
}

/// Vào ván đấu máy bàn vô hạn; nếu máy đi trước thì chờ máy đi nước đầu.
Future<void> openVsAiInfinite(
  WidgetTester tester, {
  String? level,
  String? side,
}) async {
  await openVsAiInfiniteSetup(tester);
  if (level != null) await tapOption(tester, level);
  if (side != null) await tapOption(tester, side);
  await pressStart(tester);
  await waitForAi(tester);
}

// ---------------------------------------------------------------------------
// Đọc bàn
// ---------------------------------------------------------------------------

final Finder infiniteBoardFinder = find.byType(InfiniteBoard);

Finder get _viewerFinder => find.descendant(
  of: infiniteBoardFinder,
  matching: find.byType(InteractiveViewer),
);

/// Có đúng 1 bàn vô hạn đang hiện, và không có ô của bàn 3×3.
void expectInfiniteBoardShown() {
  expect(infiniteBoardFinder, findsOneWidget, reason: 'phải có bàn vô hạn');
  expect(
    _viewerFinder,
    findsOneWidget,
    reason: 'bàn phải có InteractiveViewer',
  );
  expect(find.byKey(cellKey(0, 0)), findsNothing, reason: 'không có ô 3×3');
}

InfiniteBoard infiniteBoard(WidgetTester tester) =>
    tester.widget<InfiniteBoard>(infiniteBoardFinder);

/// Quân đang hiện trên bàn vô hạn.
Map<Cell, Mark> infCells(WidgetTester tester) => infiniteBoard(tester).cells;

Mark? infMarkAt(WidgetTester tester, int x, int y) =>
    infCells(tester)[(x: x, y: y)];

TransformationController _controller(WidgetTester tester) {
  final v = tester.widget<InteractiveViewer>(_viewerFinder);
  expect(
    v.transformationController,
    isNotNull,
    reason: 'InteractiveViewer phải có transformationController',
  );
  return v.transformationController!;
}

/// Ma trận cảnh → vùng nhìn thấy (bản sao).
Matrix4 boardMatrix(WidgetTester tester) => _controller(tester).value.clone();

RenderBox _viewerBox(WidgetTester tester) =>
    tester.renderObject<RenderBox>(_viewerFinder);

/// Vùng nhìn thấy của bàn, toạ độ màn hình.
Rect viewportRect(WidgetTester tester) {
  final box = _viewerBox(tester);
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Hệ số phóng hiện tại.
double boardScale(WidgetTester tester) =>
    boardMatrix(tester).getMaxScaleOnAxis();

/// Cỡ một ô đang hiện, điểm ảnh logic (FR-003 AC5).
double displayedCellSize(WidgetTester tester) =>
    kInfiniteCellExtent * boardScale(tester);

Rect sceneRectOfCell(int x, int y) => Rect.fromLTWH(
  (x + kInfiniteMaxCoord) * kInfiniteCellExtent,
  (y + kInfiniteMaxCoord) * kInfiniteCellExtent,
  kInfiniteCellExtent,
  kInfiniteCellExtent,
);

/// Toàn cảnh 20 001 × 20 001 ô.
const Rect kSceneRect = Rect.fromLTWH(
  0,
  0,
  (2 * kInfiniteMaxCoord + 1) * kInfiniteCellExtent,
  (2 * kInfiniteMaxCoord + 1) * kInfiniteCellExtent,
);

/// Ô (x, y) trên màn hình.
Rect cellRectOnScreen(WidgetTester tester, int x, int y) {
  final m = boardMatrix(tester);
  final r = MatrixUtils.transformRect(m, sceneRectOfCell(x, y));
  return r.shift(_viewerBox(tester).localToGlobal(Offset.zero));
}

/// Vùng nhìn thấy, đổi ngược về toạ độ cảnh.
Rect visibleSceneRect(WidgetTester tester) {
  final inv = Matrix4.inverted(boardMatrix(tester));
  return MatrixUtils.transformRect(inv, Offset.zero & _viewerBox(tester).size);
}

bool isCellFullyVisible(WidgetTester tester, int x, int y) {
  final vp = viewportRect(tester).inflate(0.5);
  final r = cellRectOnScreen(tester, x, y);
  return vp.contains(r.topLeft) && vp.contains(r.bottomRight);
}

/// Khoảng cách từ tâm ô (0,0) tới tâm vùng nhìn thấy, điểm ảnh logic.
double originOffsetFromCenter(WidgetTester tester) =>
    (cellRectOnScreen(tester, 0, 0).center - viewportRect(tester).center)
        .distance;

// ---------------------------------------------------------------------------
// Thao tác
// ---------------------------------------------------------------------------

/// Vuốt 1 ngón trên bàn, bắt đầu ở tâm vùng nhìn thấy.
Future<void> dragBoard(WidgetTester tester, Offset by) async {
  await tester.dragFrom(viewportRect(tester).center, by);
  await tester.pumpAndSettle();
}

/// Cuộn bàn tới khi ô (x, y) nằm trọn trong vùng nhìn thấy (vuốt tối đa 8
/// lần). Thất bại nếu không làm được.
Future<void> ensureCellVisible(WidgetTester tester, int x, int y) async {
  for (var i = 0; i < 8 && !isCellFullyVisible(tester, x, y); i++) {
    final delta =
        viewportRect(tester).center - cellRectOnScreen(tester, x, y).center;
    // Vuốt dư một chút để bù đoạn trượt trước khi cử chỉ được nhận.
    final d = delta.distance;
    await dragBoard(tester, delta * ((d + 24) / d));
  }
  expect(
    isCellFullyVisible(tester, x, y),
    isTrue,
    reason: 'không cuộn được tới ô ($x,$y)',
  );
}

/// Chạm ô (x, y) của bàn vô hạn (cuộn tới nếu cần), chờ hết hiệu ứng.
Future<void> tapInfCell(WidgetTester tester, int x, int y) async {
  await ensureCellVisible(tester, x, y);
  await tester.tapAt(cellRectOnScreen(tester, x, y).center);
  await tester.pumpAndSettle();
}

/// Chạm ô đang hiện, chỉ dựng 1 khung hình.
Future<void> rawTapInfCell(WidgetTester tester, int x, int y) async {
  expect(isCellFullyVisible(tester, x, y), isTrue, reason: 'ô ($x,$y) bị che');
  await tester.tapAt(cellRectOnScreen(tester, x, y).center);
  await tester.pump();
}

/// 2 người cùng máy: đặt lần lượt các nước `[x, y]`.
Future<void> playInfMoves(WidgetTester tester, List<List<int>> moves) async {
  for (final m in moves) {
    await tapInfCell(tester, m[0], m[1]);
  }
}

/// Đấu máy: người chạm ô rồi chờ máy đáp.
Future<void> humanInfMove(WidgetTester tester, int x, int y) async {
  await tapInfCell(tester, x, y);
  await waitForAi(tester);
}

/// Chụm/mở 2 ngón quanh tâm bàn: 2 ngón bắt đầu cách nhau 200 điểm ảnh rồi
/// khoảng cách đổi thêm [spread] (> 0: mở, phóng to; < 0: chụm, thu nhỏ; chụm
/// tối đa còn cách nhau 30 điểm ảnh).
Future<void> pinchBoard(WidgetTester tester, double spread) async {
  spread = spread < -170 ? -170 : spread;
  final c = viewportRect(tester).center;
  final g1 = await tester.startGesture(c - const Offset(100, 0), pointer: 11);
  final g2 = await tester.startGesture(c + const Offset(100, 0), pointer: 12);
  await tester.pump();
  const steps = 10;
  final step = Offset(spread / 2 / steps, 0);
  for (var i = 0; i < steps; i++) {
    await g1.moveBy(-step);
    await g2.moveBy(step);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g1.up();
  await g2.up();
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// Nút "Về nước cuối"
// ---------------------------------------------------------------------------

Finder get lastMoveButton {
  final byText = find.text(kGoToLastMove);
  return byText.evaluate().isNotEmpty ? byText : find.byTooltip(kGoToLastMove);
}

/// Nút đang có mặt và bật.
bool isLastMoveButtonEnabled(WidgetTester tester) {
  final f = lastMoveButton;
  if (f.evaluate().isEmpty) return false;
  expect(f, findsOneWidget, reason: 'chỉ được có 1 nút "$kGoToLastMove"');
  final data = tester.getSemantics(f).getSemanticsData();
  return data.flagsCollection.isEnabled != Tristate.isFalse;
}

/// Không có nút, hoặc nút đang tắt (FR-003 AC9).
bool isLastMoveButtonHiddenOrDisabled(WidgetTester tester) {
  final f = lastMoveButton;
  if (f.evaluate().isEmpty) return true;
  expect(f, findsOneWidget, reason: 'chỉ được có 1 nút "$kGoToLastMove"');
  final data = tester.getSemantics(f).getSemanticsData();
  return data.flagsCollection.isEnabled == Tristate.isFalse;
}

// ---------------------------------------------------------------------------
// AI giả cho bàn vô hạn
// ---------------------------------------------------------------------------

/// Đi ô trống đầu tiên trong [script]; hết kịch bản thì đi ô trống gần (0,0)
/// nhất theo vòng xoắn ốc.
class InfScriptedAi implements AiPlayer {
  InfScriptedAi(this.script);

  final List<List<int>> script;
  int calls = 0;

  @override
  Cell chooseMove(GameState state) {
    calls++;
    for (final c in script) {
      final cell = (x: c[0], y: c[1]);
      if (!state.cells.containsKey(cell)) return cell;
    }
    for (var r = 0; r < 50; r++) {
      for (var y = -r; y <= r; y++) {
        for (var x = -r; x <= r; x++) {
          if (math.max(x.abs(), y.abs()) != r) continue;
          if (!state.cells.containsKey((x: x, y: y))) return (x: x, y: y);
        }
      }
    }
    throw StateError('không còn ô');
  }
}

RecordingAiFactory infScripted(List<List<int>> script) =>
    RecordingAiFactory(() => InfScriptedAi(script));

// ---------------------------------------------------------------------------
// Ảnh chụp bàn (kiểm tra phần vẽ, FR-004 AC1, FR-014 AC4)
// ---------------------------------------------------------------------------

/// Ảnh chụp vùng chứa bàn ở tỉ lệ [kShotRatio] điểm ảnh / điểm ảnh logic.
class BoardShot {
  BoardShot._(this._rgba, this._width, this._origin);

  final ByteData _rgba;
  final int _width;

  /// Gốc của ảnh, toạ độ màn hình.
  final Offset _origin;

  static const double kShotRatio = 2;

  Color _px(int px, int py) {
    final i = (py * _width + px) * 4;
    return Color.fromARGB(
      _rgba.getUint8(i + 3),
      _rgba.getUint8(i),
      _rgba.getUint8(i + 1),
      _rgba.getUint8(i + 2),
    );
  }

  /// Mọi điểm ảnh bên trong ô (bỏ 3 điểm ảnh logic ở mỗi mép cho lưới).
  List<Color> _interior(Rect cellOnScreen) {
    final r = cellOnScreen.deflate(3).shift(-_origin);
    final out = <Color>[];
    for (var y = (r.top * kShotRatio).ceil(); y < r.bottom * kShotRatio; y++) {
      for (
        var x = (r.left * kShotRatio).ceil();
        x < r.right * kShotRatio;
        x++
      ) {
        out.add(_px(x, y));
      }
    }
    return out;
  }

  /// Màu nền ô: màu xuất hiện nhiều nhất bên trong ô.
  Color background(Rect cellOnScreen) {
    final count = <int, int>{};
    for (final c in _interior(cellOnScreen)) {
      count[c.toARGB32()] = (count[c.toARGB32()] ?? 0) + 1;
    }
    final best = count.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return Color(best.key);
  }

  /// Màu quân: điểm ảnh tương phản mạnh nhất với nền trong ô; `null` nếu cả ô
  /// một màu.
  Color? markColor(Rect cellOnScreen) {
    final bg = background(cellOnScreen);
    Color? best;
    var bestRatio = 1.0;
    for (final c in _interior(cellOnScreen)) {
      final r = contrastOf(c, bg);
      if (r > bestRatio) {
        bestRatio = r;
        best = c;
      }
    }
    return best;
  }
}

double _lin(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _lum(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

/// Tỉ lệ tương phản WCAG 2.x giữa 2 màu đục.
double contrastOf(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Hai màu khác nhau rõ (ít nhất một kênh lệch > 8/255).
bool clearlyDifferent(Color a, Color b) =>
    ((a.r - b.r).abs() * 255 > 8) ||
    ((a.g - b.g).abs() * 255 > 8) ||
    ((a.b - b.b).abs() * 255 > 8);

/// Chụp ảnh vùng có bàn vô hạn (lớp `RepaintBoundary` gần nhất phía trên).
Future<BoardShot> captureBoard(WidgetTester tester) async {
  RenderObject? ro = tester.renderObject(infiniteBoardFinder);
  while (ro != null && ro is! RenderRepaintBoundary) {
    ro = ro.parent;
  }
  expect(ro, isNotNull, reason: 'không tìm thấy RepaintBoundary');
  final boundary = ro! as RenderRepaintBoundary;
  final origin = boundary.localToGlobal(Offset.zero);
  late ByteData data;
  late int width;
  await tester.runAsync(() async {
    final ui.Image img = await boundary.toImage(
      pixelRatio: BoardShot.kShotRatio,
    );
    width = img.width;
    data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    img.dispose();
  });
  return BoardShot._(data, width, origin);
}
