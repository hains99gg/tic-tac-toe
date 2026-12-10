import 'package:material_ui/material_ui.dart';

/// Màn Cài đặt tạm (T-106). Làm thật ở T-203 (phase 2).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: const Center(child: Text('Phần cài đặt sẽ có ở bản sau')),
    );
  }
}
