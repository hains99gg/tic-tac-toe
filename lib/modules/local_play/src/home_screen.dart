// Màn hình chính (T-106, FR-001 AC1).

import 'package:material_ui/material_ui.dart';

import 'board_type_screen.dart';
import 'models.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenSettings});

  /// Mở màn Cài đặt (do `app` nối vào).
  final void Function(BuildContext context) onOpenSettings;

  void _openBoardType(BuildContext context, GameMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BoardTypeScreen(mode: mode, onOpenSettings: onOpenSettings),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tic-tac-toe'),
        actions: [
          IconButton(
            tooltip: 'Cài đặt',
            icon: const Icon(Icons.settings),
            onPressed: () => onOpenSettings(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: () => _openBoardType(context, GameMode.vsAi),
                  child: const Text('Đấu với máy'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () =>
                      _openBoardType(context, GameMode.localTwoPlayer),
                  child: const Text('2 người cùng máy'),
                ),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () => showComingSoon(context),
                  child: const Text('Chơi online'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Báo phần chưa làm ở bản hiện tại (đấu máy, bàn vô hạn, online).
void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text('Chế độ này sẽ có ở bản sau')));
}
