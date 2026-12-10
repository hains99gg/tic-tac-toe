import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/local_play/local_play.dart';
import 'package:tic_tac_toe/modules/settings/settings.dart';

/// Chỉ màn dọc (NFR-009).
const List<DeviceOrientation> kSupportedOrientations = [
  DeviceOrientation.portraitUp,
];

/// Widget gốc của app. Theme sáng/tối làm ở phase 2.
class TicTacToeApp extends StatelessWidget {
  const TicTacToeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tic-tac-toe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: HomeScreen(
        onOpenSettings: (context) => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
      ),
    );
  }
}
