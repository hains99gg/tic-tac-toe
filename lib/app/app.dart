import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tic_tac_toe/modules/local_play/local_play.dart';
import 'package:tic_tac_toe/modules/online/online.dart' show openOnlineLobby;
import 'package:tic_tac_toe/modules/settings/settings.dart';

import 'theme.dart';

/// Chỉ màn dọc (NFR-009).
const List<DeviceOrientation> kSupportedOrientations = [
  DeviceOrientation.portraitUp,
];

/// Widget gốc của app. Giao diện sáng/tối theo cài đặt (T-202, FR-014).
class TicTacToeApp extends ConsumerWidget {
  const TicTacToeApp({super.key});

  static ThemeMode themeModeOf(ThemePreference p) => switch (p) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pref = ref.watch(settingsProvider.select((s) => s.themePreference));
    return MaterialApp(
      title: 'Tic-tac-toe',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: themeModeOf(pref),
      home: HomeScreen(
        onOpenSettings: openSettings,
        onOpenOnline: (c) => openOnlineLobby(c, openSettings),
      ),
    );
  }
}
