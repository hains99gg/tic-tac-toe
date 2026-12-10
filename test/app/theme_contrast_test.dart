// Phase 2 — mọi chữ đọc rõ ở cả 2 chế độ sáng và tối.
// Yêu cầu: FR-014 AC4 (tương phản chữ ≥ 4.5:1, WCAG 2.x). Phase 2 kiểm tra
// các màn đã có: màn chính, chọn loại bàn, ván 3×3 (đang chơi, đã thắng),
// hộp xác nhận, Cài đặt. Bàn vô hạn: phase 4; màn online: phase 5.
// Cách đo: test/helpers/ui_hooks_p2.dart, mục "Tương phản".

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/app_harness_p2.dart';
import '../helpers/ui_hooks.dart';
import '../helpers/ui_hooks_p2.dart';

double _lin(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

double contrastRatio(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  final hi = math.max(la, lb), lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// Trộn [top] (có độ trong suốt) lên [bottom] đục.
Color _over(Color top, Color bottom) {
  final a = top.a;
  return Color.from(
    alpha: 1,
    red: top.r * a + bottom.r * (1 - a),
    green: top.g * a + bottom.g * (1 - a),
    blue: top.b * a + bottom.b * (1 - a),
  );
}

/// Màu nền của một render object (null nếu nó không tô nền).
Color? _backgroundOf(RenderObject ro) {
  if (ro is RenderPhysicalModel) return ro.color;
  if (ro is RenderPhysicalShape) return ro.color;
  if (ro is RenderDecoratedBox) {
    final d = ro.decoration;
    if (d is BoxDecoration && d.color != null) return d.color;
    if (d is ShapeDecoration && d.color != null) return d.color;
  }
  if (ro.runtimeType.toString() == '_RenderColoredBox') {
    return (ro as dynamic).color as Color;
  }
  return null;
}

/// Nền của các widget anh em vẽ **trước** [child] trong cùng [parent] (ví
/// dụ lớp tô đường thắng nằm dưới chữ trong một `Stack`), có phủ điểm
/// [point]. Lấy lớp vẽ sau cùng (nằm trên cùng).
Color? _siblingBackground(
  RenderObject parent,
  RenderObject child,
  Offset point,
) {
  final before = <RenderObject>[];
  var reached = false;
  parent.visitChildren((c) {
    if (identical(c, child)) reached = true;
    if (!reached) before.add(c);
  });
  if (!reached) return null;
  Color? found;
  void visit(RenderObject ro) {
    final c = _backgroundOf(ro);
    if (c != null && c.a > 0 && ro is RenderBox && ro.hasSize) {
      final rect = ro.localToGlobal(Offset.zero) & ro.size;
      if (rect.contains(point)) found = c;
    }
    ro.visitChildren(visit);
  }

  for (final s in before) {
    visit(s);
  }
  return found;
}

/// Nền thật sau chữ: trộn các lớp nền bao ngoài (và lớp anh em vẽ trước),
/// từ lớp đục gần nhất trở vào.
Color _effectiveBackground(RenderBox start, Color fallback) {
  final point = start.localToGlobal(start.size.center(Offset.zero));
  final layers = <Color>[];
  RenderObject child = start;
  RenderObject? ro = start.parent;
  while (ro != null) {
    final sib = _siblingBackground(ro, child, point);
    if (sib != null) {
      layers.add(sib);
      if (sib.a >= 1) break;
    }
    final c = _backgroundOf(ro);
    if (c != null && c.a > 0) {
      layers.add(c);
      if (c.a >= 1) break;
    }
    child = ro;
    ro = ro.parent;
  }
  var bg = fallback;
  for (final c in layers.reversed) {
    bg = c.a >= 1 ? c : _over(c, bg);
  }
  return bg;
}

/// Độ mờ cộng dồn từ các `Opacity` bao ngoài.
double _opacityOf(RenderObject start) {
  var o = 1.0;
  RenderObject? ro = start.parent;
  while (ro != null) {
    if (ro is RenderOpacity) o *= ro.opacity;
    if (ro is RenderAnimatedOpacity) o *= ro.opacity.value;
    ro = ro.parent;
  }
  return o;
}

/// Mọi đoạn chữ đang hiện và tỉ lệ tương phản của nó.
List<String> lowContrastTexts(WidgetTester tester, {double min = 4.5}) {
  final bad = <String>[];
  const fallback = Color(0xFF000000);
  // Chỉ chữ đang hiện trên màn (bỏ màn bị che phía sau, bỏ chữ trong suốt).
  final paragraphs = find
      .byType(RichText)
      .evaluate()
      .map((e) => e.renderObject)
      .whereType<RenderParagraph>();
  for (final p in paragraphs) {
    if (!p.attached || !p.hasSize || p.size.isEmpty) continue;
    final opacity = _opacityOf(p);
    if (opacity == 0) continue;
    final bg = _effectiveBackground(p, fallback);
    p.text.visitChildren((span) {
      if (span is TextSpan && (span.text?.trim().isNotEmpty ?? false)) {
        final color = span.style?.color;
        if (color == null) return true;
        final fg = _over(color.withValues(alpha: color.a * opacity), bg);
        final ratio = contrastRatio(fg, bg);
        if (ratio < min) {
          bad.add('"${span.text}" ${ratio.toStringAsFixed(2)}:1');
        }
      }
      return true;
    });
  }
  return bad;
}

Future<void> _checkAllScreens(WidgetTester tester, String theme) async {
  await pumpAppP2(tester, prefs: {kPrefTheme: theme});
  final expected = theme == 'dark' ? Brightness.dark : Brightness.light;
  expect(appBrightness(tester), expected);

  void check(String screen) {
    final bad = lowContrastTexts(tester);
    expect(bad, isEmpty, reason: '[$theme] $screen: chữ tương phản < 4.5:1');
  }

  check('màn chính');
  await tester.tap(find.text(kModeTwoPlayer));
  await tester.pumpAndSettle();
  check('chọn loại bàn');
  await tester.tap(find.textContaining(kBoard3x3));
  await tester.pumpAndSettle();
  check('ván 3×3 trống');
  await playMoves(tester, const [
    [1, 1],
    [0, 0],
  ]);
  check('ván 3×3 có X và O');
  await tester.tap(find.text(kNewGame));
  await tester.pumpAndSettle();
  expect(isConfirmDialogOpen(), isTrue);
  check('hộp xác nhận');
  await tester.tap(find.text(kConfirm));
  await tester.pumpAndSettle();
  await playMoves(tester, const [
    [0, 0],
    [0, 1],
    [1, 0],
    [1, 1],
    [2, 0],
  ]);
  expect(find.text(kXWins), findsOneWidget);
  check('ván đã thắng, đường thắng tô nổi bật');
  await tapSettingsButton(tester);
  expect(isOnSettingsScreen(), isTrue);
  check('Cài đặt');
}

void main() {
  test('test_FR_014_AC4_ham_do_tuong_phan_dung_chuan_WCAG', () {
    // Tự kiểm tra công cụ đo: đen/trắng = 21:1, cùng màu = 1:1.
    expect(
      contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21, 0.01),
    );
    expect(
      contrastRatio(const Color(0xFF777777), const Color(0xFF777777)),
      closeTo(1, 0.001),
    );
    // #767676 trên trắng ≈ 4.54:1 (mốc quen thuộc của WCAG).
    expect(
      contrastRatio(const Color(0xFF767676), const Color(0xFFFFFFFF)),
      closeTo(4.54, 0.02),
    );
  });

  testWidgets('test_FR_014_AC4_che_do_sang_moi_man_tuong_phan_tu_4_5', (
    tester,
  ) async {
    await _checkAllScreens(tester, 'light');
  });

  testWidgets('test_FR_014_AC4_che_do_toi_moi_man_tuong_phan_tu_4_5', (
    tester,
  ) async {
    await _checkAllScreens(tester, 'dark');
  });

  testWidgets('test_FR_014_AC4_quan_X_O_khac_mau_nen_o_ca_2_che_do', (
    tester,
  ) async {
    for (final theme in ['light', 'dark']) {
      await pumpAppP2(tester, prefs: {kPrefTheme: theme});
      await openTwoPlayer3x3(tester);
      await playMoves(tester, const [
        [1, 1],
        [0, 0],
      ]);
      for (final (cell, mark) in [
        (cellKey(1, 1), kMarkX),
        (cellKey(0, 0), kMarkO),
      ]) {
        final p = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.byKey(cell), matching: find.text(mark)),
        );
        final bg = _effectiveBackground(p, const Color(0xFF000000));
        final color = (p.text as TextSpan).style!.color!;
        expect(
          contrastRatio(_over(color, bg), bg),
          greaterThanOrEqualTo(4.5),
          reason: '[$theme] quân $mark',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
