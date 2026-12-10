// Màn chọn loại bàn (T-107, FR-001 AC2). Dùng chung cho đấu máy, 2 người
// cùng máy và Tạo phòng.

import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'home_screen.dart';
import 'local_game_screen.dart';
import 'models.dart';
import 'vs_ai_setup_screen.dart';

class BoardTypeScreen extends StatelessWidget {
  const BoardTypeScreen({
    super.key,
    required this.mode,
    required this.onOpenSettings,
  });

  final GameMode mode;

  /// Mở màn Cài đặt, chuyển tiếp cho màn ván.
  final void Function(BuildContext context) onOpenSettings;

  void _choose(BuildContext context, BoardType type) {
    // Bản hiện tại có đấu máy và 2 người cùng máy trên bàn 3×3.
    if (mode == GameMode.online || type != BoardType.classic3x3) {
      showComingSoon(context);
      return;
    }
    // Thay màn chọn bàn bằng màn kế tiếp: quay lại từ ván là về màn chính
    // (FR-001 AC3).
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => mode == GameMode.vsAi
            ? VsAiSetupScreen(boardType: type, onOpenSettings: onOpenSettings)
            : LocalGameScreen(
                config: LocalGameConfig(mode: mode, boardType: type),
                onOpenSettings: onOpenSettings,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chọn loại bàn')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: () => _choose(context, BoardType.classic3x3),
                  child: const Text('3×3'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => _choose(context, BoardType.infinite),
                  child: const Text('Vô hạn'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
