// Màn thiết lập đấu máy (T-305, FR-006 AC1): mức và bên đi trước.

import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/game_core/game_core.dart';

import 'local_game_screen.dart';
import 'models.dart';

class VsAiSetupScreen extends StatefulWidget {
  const VsAiSetupScreen({
    super.key,
    required this.boardType,
    required this.onOpenSettings,
  });

  final BoardType boardType;

  /// Mở màn Cài đặt, chuyển tiếp cho màn ván.
  final void Function(BuildContext context) onOpenSettings;

  @override
  State<VsAiSetupScreen> createState() => _VsAiSetupScreenState();
}

class _VsAiSetupScreenState extends State<VsAiSetupScreen> {
  // Mặc định: Trung bình, người đi trước (FR-006 AC1).
  Difficulty _level = Difficulty.medium;
  Mark _humanMark = Mark.x;

  static const _levels = [
    (Difficulty.easy, 'Dễ'),
    (Difficulty.medium, 'Trung bình'),
    (Difficulty.hard, 'Khó'),
  ];

  static const _sides = [(Mark.x, 'Đi trước (X)'), (Mark.o, 'Đi sau (O)')];

  void _start() {
    // Thay màn thiết lập bằng màn ván: quay lại từ ván là về màn chính
    // (FR-001 AC3).
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LocalGameScreen(
          config: LocalGameConfig(
            mode: GameMode.vsAi,
            boardType: widget.boardType,
            difficulty: _level,
            humanMark: _humanMark,
          ),
          onOpenSettings: widget.onOpenSettings,
        ),
      ),
    );
  }

  Widget _group<T>(
    String title,
    List<(T, String)> options,
    T selected,
    ValueChanged<T> onSelected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, label) in options)
              ChoiceChip(
                label: Text(label),
                selected: value == selected,
                onSelected: (_) => onSelected(value),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thiết lập ván với máy')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _group(
                  'Mức',
                  _levels,
                  _level,
                  (v) => setState(() => _level = v),
                ),
                const SizedBox(height: 24),
                _group(
                  'Bên đi trước',
                  _sides,
                  _humanMark,
                  (v) => setState(() => _humanMark = v),
                ),
                const SizedBox(height: 32),
                FilledButton(onPressed: _start, child: const Text('Bắt đầu')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
