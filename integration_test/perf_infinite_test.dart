// Phase 4 — đo hiệu năng trên **máy ảo chuẩn** (spec §1.1: Pixel 6, Android
// 14 / API 34, 4 GB RAM, tăng tốc phần cứng, trên Mac của Mon).
// Yêu cầu: NFR-005 (cuộn/phóng bàn vô hạn 300 quân ≥ 50 khung hình/giây),
// FR-007 AC6 (máy mức Khó trả nước ≤ 1,5 s, chạy qua Isolate như app thật).
// Tag `perf`: CI không chạy; chạy tay trên máy ảo chuẩn:
//   flutter test integration_test/perf_infinite_test.dart -d <emulator> --tags perf
// Kết quả ngoài máy ảo chuẩn chỉ để tham khảo (spec §1.1).

@Tags(['perf'])
library;

import 'dart:isolate';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tic_tac_toe/app/app.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import '../test/helpers/app_harness_p4.dart';

/// 50 khung hình/giây ⇔ mỗi khung hình ≤ 20 ms.
const double kFrameBudgetMs = 20;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('test_NFR_005_ban_300_quan_cuon_phong_it_nhat_50_fps', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TicTacToeApp()));
    await tester.pumpAndSettle();
    await openTwoPlayerInfinite(tester);
    // 300 quân theo mẫu không có quá 2 quân liền (ván không kết thúc).
    final xs = <List<int>>[], os = <List<int>>[];
    for (var y = -7; y < 8; y++) {
      for (var x = -10; x < 10; x++) {
        ((x + 2 * y) % 4 < 2 ? xs : os).add([x, y]);
      }
    }
    final moves = [
      for (var i = 0; i < xs.length || i < os.length; i++) ...[
        if (i < xs.length) xs[i],
        if (i < os.length) os[i],
      ],
    ];
    await playInfMoves(tester, moves);
    expect(infCells(tester).length, 300);

    await binding.watchPerformance(() async {
      for (var round = 0; round < 3; round++) {
        for (final d in const [
          Offset(-300, 0),
          Offset(0, -300),
          Offset(300, 0),
          Offset(0, 300),
        ]) {
          await tester.dragFrom(viewportRect(tester).center, d);
          await tester.pumpAndSettle();
        }
        await pinchBoard(tester, -150);
        await pinchBoard(tester, 250);
      }
    }, reportKey: 'nfr_005_infinite_board');

    final r = binding.reportData!['nfr_005_infinite_board'] as Map;
    expect(
      (r['90th_percentile_frame_build_time_millis'] as num).toDouble(),
      lessThanOrEqualTo(kFrameBudgetMs),
      reason: 'build: $r',
    );
    expect(
      (r['90th_percentile_frame_rasterizer_time_millis'] as num).toDouble(),
      lessThanOrEqualTo(kFrameBudgetMs),
      reason: 'raster: $r',
    );
  });

  testWidgets('test_FR_007_AC6_kho_qua_isolate_tra_nuoc_trong_1_5_s', (
    tester,
  ) async {
    // Giữa ván, nhiều ứng viên.
    var s = GameState.initial(BoardType.infinite);
    final xs = <List<int>>[], os = <List<int>>[];
    for (var y = -3; y < 3; y++) {
      for (var x = -2; x < 2; x++) {
        ((x + 2 * y) % 4 < 2 ? xs : os).add([x, y]);
      }
    }
    for (var i = 0; i < xs.length; i++) {
      for (final m in [xs[i], if (i < os.length) os[i]]) {
        s = (s.play((x: m[0], y: m[1])) as Accepted).next;
      }
    }
    final state = s;
    final times = <int>[];
    for (var run = 0; run < 5; run++) {
      final sw = Stopwatch()..start();
      final cell = await Isolate.run(
        () => createAi(
          BoardType.infinite,
          Difficulty.hard,
          random: Random(run),
        ).chooseMove(state),
      );
      sw.stop();
      times.add(sw.elapsedMilliseconds);
      expect(state.cells.containsKey(cell), isFalse);
    }
    expect(times.reduce(max), lessThanOrEqualTo(1500), reason: 'ms: $times');
  });
}
