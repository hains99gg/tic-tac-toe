// Màn ván offline: 2 người cùng máy (T-108, T-109) và đấu máy (T-306).
// FR-005 AC1 (hiện lượt), FR-004 AC1–AC3 (kết quả, Ván mới), FR-001 AC3
// (quay lại có xác nhận).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/board_ui/board_ui.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'confirm_dialog.dart';
import 'local_game_controller.dart';
import 'models.dart';

class LocalGameScreen extends ConsumerWidget {
  const LocalGameScreen({
    super.key,
    required this.config,
    required this.onOpenSettings,
  });

  final LocalGameConfig config;

  /// Mở màn Cài đặt (do `app` nối vào).
  final void Function(BuildContext context) onOpenSettings;

  /// Dòng trạng thái. Đấu máy ([humanMark] khác `null`): "Bạn thắng" /
  /// "Máy thắng" / "Hòa" (FR-004 AC1).
  static String statusText(GameResult result, Mark turn, {Mark? humanMark}) =>
      switch (result) {
        Ongoing() => turn == Mark.x ? 'Lượt X' : 'Lượt O',
        Win(:final winner) when humanMark != null =>
          winner == humanMark ? 'Bạn thắng' : 'Máy thắng',
        Win(:final winner) => winner == Mark.x ? 'X thắng' : 'O thắng',
        Draw() => 'Hòa',
      };

  Future<void> _onNewGame(
    BuildContext context,
    LocalGameView view,
    LocalGameController controller,
  ) async {
    if (view.inProgress) {
      final ok = await showConfirmDialog(
        context,
        title: 'Ván mới',
        message: 'Ván đang chơi sẽ bị huỷ. Bắt đầu ván mới?',
      );
      if (!ok) return;
    }
    controller.newGame();
  }

  Future<void> _onBack(
    BuildContext context,
    LocalGameController controller,
  ) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Rời ván?',
      message: 'Ván đang chơi sẽ không được lưu.',
    );
    if (!ok || !context.mounted) return;
    // Bỏ nước máy ngay, không đợi màn đóng xong (FR-004 AC5).
    controller.cancelPendingAi();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = localGameControllerProvider(config);
    final view = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final game = view.state;
    final winLine = switch (game.result) {
      Win(:final line) => line,
      _ => const <Cell>[],
    };
    final humanMark = config.mode == GameMode.vsAi ? config.humanMark : null;

    return PopScope(
      // Chỉ hỏi khi ván đang dở; bàn trống hoặc ván đã xong thì quay lại luôn.
      canPop: !view.inProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          controller.cancelPendingAi();
        } else {
          _onBack(context, controller);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bàn 3×3'),
          actions: [
            // Mở Cài đặt giữa ván: không hỏi, không mất ván (FR-015 AC2).
            IconButton(
              tooltip: 'Cài đặt',
              icon: const Icon(Icons.settings),
              onPressed: () => onOpenSettings(context),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  statusText(game.result, game.turn, humanMark: humanMark),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (humanMark != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    humanMark == Mark.x ? 'Bạn: X · Máy: O' : 'Bạn: O · Máy: X',
                  ),
                ],
                const SizedBox(height: 24),
                Board3x3(
                  cells: game.cells,
                  winLine: winLine,
                  onCellTap: controller.tapCell,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => _onNewGame(context, view, controller),
                  child: const Text('Ván mới'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
