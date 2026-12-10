// Controller ván offline (T-104). Âm thanh nối vào ở T-207; đấu máy ở T-304;
// bàn vô hạn và cách tính thời gian máy đi ở T-406, T-414.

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
  bool _held = false;
  void Function()? _retry;

  /// Giữ nước máy khi hộp xác nhận (Ván mới, rời ván) đang mở: máy không đặt
  /// quân dưới hộp (ui_hooks_p4.dart).
  void holdAi() => _held = true;

  /// Hộp xác nhận đóng bằng "Huỷ": đặt nước đang giữ nếu đã tới mốc.
  void releaseAi() {
    _held = false;
    _retry?.call();
  }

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

  /// Gọi AI ngay khi tới lượt máy (T0); đặt quân lúc max(T0 + trễ 0,3–0,8 s,
  /// có nước). Quá 1,5 s từ T0 hoặc AI lỗi → nước dự phòng trên isolate chính:
  /// 3×3 dùng đúng mức đã chọn, bàn vô hạn dùng Trung bình (plan §8.2,
  /// ui_hooks_p4.dart, T-414).
  void _scheduleAi(GameState position) {
    final token = _gameToken;
    final random = ref.read(aiRandomProvider);
    final delay = Duration(milliseconds: 300 + random.nextInt(501));
    final ai = _ai ??= ref.read(aiFactoryProvider)(
      config.boardType,
      config.difficulty,
      random: random,
    );
    var delayDone = false;
    Cell? result;
    var placed = false;
    void tryPlace() {
      if (token != _gameToken || placed) return;
      if (_held) {
        _retry = tryPlace;
        return;
      }
      if (delayDone && result != null) {
        placed = true;
        _timeoutTimer?.cancel();
        _applyAiMove(result!);
      }
    }

    void fallback() {
      if (token != _gameToken || result != null) return;
      try {
        result = config.boardType == BoardType.classic3x3
            ? ai.chooseMove(position)
            : ref
                  .read(aiFactoryProvider)(
                    BoardType.infinite,
                    Difficulty.medium,
                    random: random,
                  )
                  .chooseMove(position);
      } catch (e) {
        developer.log('Dự phòng lỗi', error: e);
        return;
      }
      tryPlace();
    }

    _delayTimer = Timer(delay, () {
      delayDone = true;
      tryPlace();
    });
    _timeoutTimer = Timer(kAiTimeout, fallback);
    ref
        .read(aiRunnerProvider)(ai, position)
        .then(
          (cell) {
            if (token != _gameToken || result != null) return;
            result = cell;
            tryPlace();
          },
          onError: (Object e, StackTrace s) {
            developer.log('AI lỗi, dùng nước dự phòng', error: e);
            fallback();
          },
        );
  }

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
    _held = false;
    _retry = null;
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
