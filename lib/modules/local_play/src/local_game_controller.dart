// Controller ván offline (T-104). Âm thanh nối vào ở T-207; đấu máy ở T-304.

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tic_tac_toe/modules/ai/ai.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';
import 'package:tic_tac_toe/modules/sound/sound.dart';

import 'ai_providers.dart';
import 'models.dart';

/// Mỗi màn ván có controller riêng; tự huỷ khi rời màn, nên vào lại là ván mới
/// và không có gì được lưu (FR-004 AC6).
final localGameControllerProvider = NotifierProvider.autoDispose
    .family<LocalGameController, LocalGameView, LocalGameConfig>(
      LocalGameController.new,
    );

/// Quá thời gian này mà AI chưa trả nước thì dùng nước mức Trung bình
/// (plan §8, "AI Isolate lỗi hoặc quá giờ").
const Duration kAiTimeout = Duration(milliseconds: 1500);

class LocalGameController extends Notifier<LocalGameView> {
  LocalGameController(this.config);

  final LocalGameConfig config;

  /// Tăng mỗi khi ván bị bỏ (Ván mới, rời ván). Nước máy mang token cũ bị bỏ
  /// (FR-004 AC5).
  int _gameToken = 0;
  Timer? _delayTimer;
  Timer? _timeoutTimer;
  AiPlayer? _ai;

  bool get _vsAi => config.mode == GameMode.vsAi;

  @override
  LocalGameView build() {
    ref.onDispose(cancelPendingAi);
    return _startGame();
  }

  /// Ván trống; nếu máy đi trước thì hẹn nước đầu của máy.
  LocalGameView _startGame() {
    final initial = GameState.initial(config.boardType);
    if (_vsAi && initial.turn != config.humanMark) {
      _scheduleAi(initial);
      return LocalGameView(state: initial, inputLocked: true, aiThinking: true);
    }
    return LocalGameView(state: initial);
  }

  /// Đặt quân của người có lượt. Nước không hợp lệ hoặc bàn đang khoá thì
  /// không đổi gì và không phát âm (FR-002 AC2, AC5, FR-006 AC5, FR-012 AC2).
  void tapCell(Cell cell) {
    if (state.inputLocked) return;
    switch (state.state.play(cell)) {
      case Accepted(:final next):
        final aiTurn = _vsAi && next.result is Ongoing;
        state = LocalGameView(
          state: next,
          inputLocked: aiTurn,
          aiThinking: aiTurn,
        );
        _playMoveSound(next.result);
        if (aiTurn) _scheduleAi(next);
      case Rejected():
        break;
    }
  }

  /// Chờ 0,3–0,8 s rồi hỏi AI (FR-006 AC5, contracts §3).
  void _scheduleAi(GameState position) {
    final token = _gameToken;
    final random = ref.read(aiRandomProvider);
    final delay = Duration(milliseconds: 300 + random.nextInt(501));
    _delayTimer = Timer(delay, () => _runAi(token, position));
  }

  Future<void> _runAi(int token, GameState position) async {
    if (token != _gameToken) return;
    final ai = _ai ??= ref.read(aiFactoryProvider)(
      config.boardType,
      config.difficulty,
      random: ref.read(aiRandomProvider),
    );
    final done = Completer<Cell>();
    _timeoutTimer = Timer(kAiTimeout, () {
      if (!done.isCompleted) done.complete(_fallbackMove(position));
    });
    ref
        .read(aiRunnerProvider)(ai, position)
        .then(
          (cell) {
            if (!done.isCompleted) done.complete(cell);
          },
          onError: (Object e, StackTrace s) {
            developer.log('AI lỗi, dùng nước Trung bình', error: e);
            if (!done.isCompleted) done.complete(_fallbackMove(position));
          },
        );
    final cell = await done.future;
    if (token != _gameToken) return;
    _timeoutTimer?.cancel();
    _applyAiMove(cell);
  }

  Cell _fallbackMove(GameState position) => createAi(
    config.boardType,
    Difficulty.medium,
    random: ref.read(aiRandomProvider),
  ).chooseMove(position);

  void _applyAiMove(Cell cell) {
    switch (state.state.play(cell)) {
      case Accepted(:final next):
        state = LocalGameView(state: next);
        _playMoveSound(next.result);
      case Rejected(:final reason):
        // Không xảy ra với AI đúng hợp đồng; mở bàn để ván không bị kẹt.
        developer.log('AI trả nước không hợp lệ: ${reason.name}');
        state = LocalGameView(state: state.state);
    }
  }

  /// Nước thường → `place`; nước kết thúc ván → `place` rồi âm kết quả, phát
  /// nối tiếp trong một lời gọi (FR-012 AC1, AC9).
  void _playMoveSound(GameResult result) {
    final sound = ref.read(soundPlayerProvider);
    if (result is Ongoing) {
      sound.play(SoundEffect.place);
      return;
    }
    sound.playSequence([
      SoundEffect.place,
      outcomeSound(
        result: result,
        mode: config.mode,
        mySide: config.mode == GameMode.localTwoPlayer
            ? null
            : config.humanMark,
      ),
    ]);
  }

  /// Bỏ nước máy đang chờ hoặc đang tính (FR-004 AC5). Gọi khi rời ván.
  void cancelPendingAi() {
    _gameToken++;
    _delayTimer?.cancel();
    _timeoutTimer?.cancel();
    _delayTimer = null;
    _timeoutTimer = null;
  }

  /// Bắt đầu ván mới cùng chế độ, loại bàn, mức và bên đi trước. UI hỏi xác
  /// nhận trước nếu ván đang dở (FR-004 AC2, AC3, AC5).
  void newGame() {
    cancelPendingAi();
    state = _startGame();
  }
}
