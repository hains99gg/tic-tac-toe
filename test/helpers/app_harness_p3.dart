// Hàm dùng chung cho widget test phase 3: dựng app với AI, nguồn ngẫu nhiên
// và bộ chạy AI thay được; đi tới ván đấu máy 3×3; chờ máy đi.
// Quy ước cắm vào app: test/helpers/ui_hooks_p3.dart.

import 'dart:async';
import 'dart:math';
import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tic_tac_toe/app/app.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/local_play/local_play.dart'
    show aiFactoryProvider, aiRandomProvider, aiRunnerProvider;
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'app_harness.dart';
import 'sound_fake.dart';
import 'ui_hooks.dart';
import 'ui_hooks_p3.dart';

/// Thời gian chờ tối đa của máy (FR-006 AC5).
const Duration kAiMaxDelay = Duration(milliseconds: 800);

/// AI giả: đi ô trống đầu tiên trong [script]; hết kịch bản thì đi ô trống
/// đầu tiên theo hàng. Ghi lại số lần được hỏi.
class ScriptedAi implements AiPlayer {
  ScriptedAi(this.script);

  final List<List<int>> script;
  int calls = 0;

  @override
  Cell chooseMove(GameState state) {
    calls++;
    for (final c in script) {
      final cell = (x: c[0], y: c[1]);
      if (!state.cells.containsKey(cell)) return cell;
    }
    for (var y = 0; y < 3; y++) {
      for (var x = 0; x < 3; x++) {
        if (!state.cells.containsKey((x: x, y: y))) return (x: x, y: y);
      }
    }
    throw StateError('bàn đầy');
  }
}

/// Nhà máy AI ghi lại (loại bàn, mức) của mỗi lần app tạo AI. [build] trả AI
/// sẽ dùng; `null` = AI thật (`createAi`).
class RecordingAiFactory {
  RecordingAiFactory([this.build]);

  final AiPlayer Function()? build;
  final List<(BoardType, Difficulty)> created = [];

  AiPlayer call(BoardType type, Difficulty level, {required Random random}) {
    created.add((type, level));
    return build?.call() ?? createAi(type, level, random: random);
  }
}

/// Bộ chạy AI do test điều khiển: mỗi lần app gọi thì tạo một yêu cầu đang
/// chờ; test quyết định khi nào trả kết quả.
class ControlledAiRunner {
  final List<({AiPlayer ai, GameState state, Completer<Cell> done})> pending =
      [];

  Future<Cell> call(AiPlayer ai, GameState state) {
    final done = Completer<Cell>();
    pending.add((ai: ai, state: state, done: done));
    return done.future;
  }

  /// Trả kết quả cho mọi yêu cầu đang chờ (AI chọn như bình thường).
  void completeAll() {
    for (final p in pending) {
      if (!p.done.isCompleted) p.done.complete(p.ai.chooseMove(p.state));
    }
  }
}

/// `Random` cố định: luôn trả giá trị nhỏ nhất (`high = false`) hoặc lớn nhất
/// (`high = true`) có thể. Dùng để thử 2 đầu khoảng trễ 0,3–0,8 s.
class ExtremeRandom implements Random {
  ExtremeRandom({required this.high});

  final bool high;

  @override
  int nextInt(int max) => high ? max - 1 : 0;

  @override
  double nextDouble() => high ? 0.9999999 : 0.0;

  @override
  bool nextBool() => high;
}

/// AI chạy ngay trong zone của test (thay cho Isolate).
Future<Cell> inlineAiRunner(AiPlayer ai, GameState state) async =>
    ai.chooseMove(state);

/// Dựng app trên màn hình điện thoại dọc với các điểm tiêm của phase 3.
Future<RecordingSoundPlayer> pumpAppP3(
  WidgetTester tester, {
  Map<String, Object>? prefs = const {},
  RecordingSoundPlayer? sound,
  RecordingAiFactory? aiFactory,
  Random? random,
  Future<Cell> Function(AiPlayer ai, GameState state)? runner,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  if (prefs != null) {
    SharedPreferences.setMockInitialValues(prefs);
  }
  final player = sound ?? RecordingSoundPlayer();
  final factory = aiFactory ?? RecordingAiFactory();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        soundOutputProvider.overrideWithValue(player),
        aiFactoryProvider.overrideWithValue(factory.call),
        aiRandomProvider.overrideWithValue(random ?? Random(7)),
        aiRunnerProvider.overrideWithValue(runner ?? inlineAiRunner),
      ],
      child: const TicTacToeApp(),
    ),
  );
  await tester.pumpAndSettle();
  return player;
}

/// Từ màn chính: Đấu với máy → 3×3 → màn thiết lập. Không bấm Bắt đầu.
Future<void> openVsAiSetup(WidgetTester tester) async {
  await tester.tap(find.text(kModeVsAi));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining(kBoard3x3));
  await tester.pumpAndSettle();
}

Future<void> tapOption(WidgetTester tester, String label) async {
  final f = find.text(label);
  expect(f, findsOneWidget, reason: 'lựa chọn "$label"');
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Bấm Bắt đầu, chỉ dựng 1 khung hình (máy chưa kịp đi). Thời điểm này là
/// mốc 0 của độ trễ khi máy đi trước.
Future<void> pressStart(WidgetTester tester) async {
  final f = find.text(kStart);
  expect(f, findsOneWidget, reason: 'nút "$kStart"');
  await tester.tap(f);
  await tester.pump();
}

/// Từ màn chính vào ván đấu máy 3×3. [level], [side]: chữ lựa chọn, `null` =
/// giữ mặc định. Khi trả về: màn ván đã dựng xong; nếu máy đi trước thì máy
/// đã đi nước đầu.
Future<void> openVsAi3x3(
  WidgetTester tester, {
  String? level,
  String? side,
}) async {
  await openVsAiSetup(tester);
  if (level != null) await tapOption(tester, level);
  if (side != null) await tapOption(tester, side);
  await pressStart(tester);
  await waitForAi(tester);
}

/// Đủ thời gian cho máy đi (nếu đang đến lượt máy), rồi chờ hết hiệu ứng.
Future<void> waitForAi(WidgetTester tester) async {
  await tester.pump(kAiMaxDelay);
  await tester.pumpAndSettle();
}

/// Người chơi chạm ô (x, y) rồi chờ máy đáp.
Future<void> humanMove(WidgetTester tester, int x, int y) async {
  await tapCell(tester, x, y);
  await waitForAi(tester);
}

Future<void> humanMoves(WidgetTester tester, List<List<int>> moves) async {
  for (final m in moves) {
    await humanMove(tester, m[0], m[1]);
  }
}

/// Chạm ô mà không chờ gì thêm ngoài 1 khung hình; không cảnh báo nếu ô
/// đang bị khoá không nhận chạm.
Future<void> rawTapCell(WidgetTester tester, int x, int y) async {
  await tester.tap(find.byKey(cellKey(x, y)), warnIfMissed: false);
  await tester.pump();
}

/// Số quân đang có trên bàn.
int markCount() => boardSnapshot().replaceAll('.', '').length;

/// Số quân [mark] (`'X'`/`'O'`) trên bàn.
int countOf(String mark) =>
    boardSnapshot().split('').where((c) => c == mark).length;

/// Lựa chọn [label] đang được chọn (semantics `selected` hoặc `checked`).
bool isOptionSelected(WidgetTester tester, String label) {
  final data = tester.getSemantics(find.text(label)).getSemanticsData();
  return data.flagsCollection.isSelected == Tristate.isTrue ||
      data.flagsCollection.isChecked == CheckedState.isTrue;
}

/// Chỉ có đúng một thông báo kết quả [text] trong 3 thông báo của chế độ đấu
/// máy, và không có thông báo của chế độ 2 người.
void expectVsAiResult(String text) {
  for (final t in [kYouWin, kAiWins, kDraw]) {
    expect(
      find.text(t),
      t == text ? findsOneWidget : findsNothing,
      reason: t == text ? 'phải hiện "$t"' : 'không được hiện "$t"',
    );
  }
  expect(find.text(kXWins), findsNothing);
  expect(find.text(kOWins), findsNothing);
}

/// Đường thắng [line] (`[x, y]`) được tô, các ô khác không.
void expectWinLine(List<List<int>> line) {
  for (var y = 0; y < 3; y++) {
    for (var x = 0; x < 3; x++) {
      final inLine = line.any((p) => p[0] == x && p[1] == y);
      expect(
        find.byKey(winCellKey(x, y)),
        inLine ? findsOneWidget : findsNothing,
        reason: 'ô ($x,$y) ${inLine ? "phải" : "không được"} tô nổi bật',
      );
    }
  }
}
