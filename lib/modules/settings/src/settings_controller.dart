// Provider cài đặt (T-202). Thay đổi có hiệu lực ngay, không cần khởi động
// lại (contracts/game-core-api.md §4).

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_settings.dart';
import 'settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => const SharedPrefsSettingsRepository(),
);

/// Cài đặt hiện tại. Bắt đầu bằng mặc định rồi thay bằng giá trị đọc từ máy.
final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  bool _changedBeforeLoad = false;

  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  @override
  AppSettings build() {
    _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final loaded = await _repo.load();
    // Người dùng đã đổi trước khi đọc xong: giữ giá trị mới.
    if (!_changedBeforeLoad && ref.mounted) state = loaded;
  }

  void setSoundOn(bool value) {
    _changedBeforeLoad = true;
    state = state.copyWith(soundOn: value);
    _repo.saveSoundOn(value);
  }

  void setThemePreference(ThemePreference value) {
    _changedBeforeLoad = true;
    state = state.copyWith(themePreference: value);
    _repo.saveThemePreference(value);
  }

  void setDisplayName(String value) {
    if (value == state.displayName) return;
    _changedBeforeLoad = true;
    state = state.copyWith(displayName: value);
    _repo.saveDisplayName(value);
  }
}
