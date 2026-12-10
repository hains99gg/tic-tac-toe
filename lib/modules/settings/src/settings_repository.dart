// Lưu cài đặt bằng shared_preferences (T-201, data-model §1.4).

import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

const String kPrefSoundOn = 'settings.sound_on';
const String kPrefTheme = 'settings.theme';
const String kPrefDisplayName = 'settings.display_name';

abstract interface class SettingsRepository {
  /// Đọc cài đặt. Lỗi hoặc giá trị sai kiểu → mặc định (FR-013 AC1,
  /// FR-014 AC1).
  Future<AppSettings> load();

  /// Ghi cả 3 khoá.
  Future<void> save(AppSettings settings);

  Future<void> saveSoundOn(bool value);
  Future<void> saveThemePreference(ThemePreference value);
  Future<void> saveDisplayName(String value);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  const SharedPrefsSettingsRepository();

  static T? _read<T>(SharedPreferences p, String key) {
    try {
      final v = p.get(key);
      return v is T ? v : null;
    } catch (_) {
      return null;
    }
  }

  static ThemePreference _parseTheme(String? raw) => ThemePreference.values
      .firstWhere((t) => t.name == raw, orElse: () => ThemePreference.system);

  @override
  Future<AppSettings> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      return AppSettings(
        soundOn: _read<bool>(p, kPrefSoundOn) ?? true,
        themePreference: _parseTheme(_read<String>(p, kPrefTheme)),
        displayName: _read<String>(p, kPrefDisplayName) ?? '',
      );
    } catch (e) {
      developer.log('Đọc cài đặt lỗi, dùng mặc định: $e', name: 'settings');
      return const AppSettings();
    }
  }

  Future<void> _write(Future<bool> Function(SharedPreferences p) op) async {
    try {
      await op(await SharedPreferences.getInstance());
    } catch (e) {
      developer.log('Ghi cài đặt lỗi: $e', name: 'settings');
    }
  }

  @override
  Future<void> save(AppSettings s) async {
    await saveSoundOn(s.soundOn);
    await saveThemePreference(s.themePreference);
    await saveDisplayName(s.displayName);
  }

  @override
  Future<void> saveSoundOn(bool value) =>
      _write((p) => p.setBool(kPrefSoundOn, value));

  @override
  Future<void> saveThemePreference(ThemePreference value) =>
      _write((p) => p.setString(kPrefTheme, value.name));

  @override
  Future<void> saveDisplayName(String value) =>
      _write((p) => p.setString(kPrefDisplayName, value));
}
