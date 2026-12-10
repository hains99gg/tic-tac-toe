// Cài đặt app (T-201, data-model §1.4).

/// Lựa chọn Giao diện (FR-014 AC1). Lưu bằng `name`.
enum ThemePreference { system, light, dark }

final class AppSettings {
  const AppSettings({
    this.soundOn = true,
    this.themePreference = ThemePreference.system,
    this.displayName = '',
  });

  final bool soundOn;
  final ThemePreference themePreference;
  final String displayName;

  AppSettings copyWith({
    bool? soundOn,
    ThemePreference? themePreference,
    String? displayName,
  }) => AppSettings(
    soundOn: soundOn ?? this.soundOn,
    themePreference: themePreference ?? this.themePreference,
    displayName: displayName ?? this.displayName,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.soundOn == soundOn &&
      other.themePreference == themePreference &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(soundOn, themePreference, displayName);
}
