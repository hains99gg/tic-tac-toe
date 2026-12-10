// Màn Cài đặt (T-203, FR-015 AC1, FR-013, FR-014 AC1).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_settings.dart';
import 'settings_controller.dart';

/// Mở màn Cài đặt chồng lên màn hiện tại; quay lại thì về đúng màn cũ, ván
/// đang chơi giữ nguyên (FR-015 AC2).
Future<void> openSettings(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _name;
  late final SettingsController _controller;

  // Tên được lưu ngay khi gõ và khi bấm Xong (không cần nút Lưu), nên rời
  // màn là đã lưu.

  @override
  void initState() {
    super.initState();
    _controller = ref.read(settingsProvider.notifier);
    _name = TextEditingController(text: ref.read(settingsProvider).displayName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _saveName() => _controller.setDisplayName(_name.text.trim());

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final textTheme = Theme.of(context).textTheme;
    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(title, style: textTheme.titleMedium),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: SafeArea(
        child: ListView(
          children: [
            section('Âm thanh'),
            SwitchListTile(
              title: const Text('Hiệu ứng âm thanh'),
              value: settings.soundOn,
              onChanged: _controller.setSoundOn,
            ),
            section('Giao diện'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<ThemePreference>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemePreference.system,
                    label: Text('Theo hệ thống'),
                  ),
                  ButtonSegment(
                    value: ThemePreference.light,
                    label: Text('Sáng'),
                  ),
                  ButtonSegment(
                    value: ThemePreference.dark,
                    label: Text('Tối'),
                  ),
                ],
                selected: {settings.themePreference},
                onSelectionChanged: (s) =>
                    _controller.setThemePreference(s.first),
              ),
            ),
            section('Tên hiển thị'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _name,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Tên dùng khi chơi online',
                ),
                onChanged: (_) => _saveName(),
                onSubmitted: (_) => _saveName(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
