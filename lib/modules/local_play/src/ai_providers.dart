// Điểm tiêm AI cho đấu máy (T-304). Test thay bằng bản chạy trong fake time
// (test/helpers/ui_hooks_p3.dart).

import 'dart:isolate';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

/// Tạo AI cho loại bàn và mức của ván.
typedef AiFactory = AiPlayer Function(
  BoardType type,
  Difficulty level, {
  required Random random,
});

/// Chạy một lần chọn nước của AI.
typedef AiRunner = Future<Cell> Function(AiPlayer ai, GameState state);

final aiFactoryProvider = Provider<AiFactory>((ref) => createAi);

/// Bản thật: tính trong Isolate để UI không giật (plan §3.5).
final aiRunnerProvider = Provider<AiRunner>(
  (ref) =>
      (ai, state) => Isolate.run(() => ai.chooseMove(state)),
);

/// Nguồn ngẫu nhiên cho độ trễ của máy và cho AI.
final aiRandomProvider = Provider<Random>((ref) => Random());
