/// User's theme choice (domain-level; mapped to Flutter's `ThemeMode` in the presentation layer).
enum ThemePreference { system, light, dark }

/// Languages the UI is translated into.
abstract final class SupportedLanguages {
  static const codes = ['en', 'de'];
}

/// App-wide settings (not tied to a workspace).
final class AppSettingsEntity {
  final ThemePreference themePreference;

  /// ISO 639-1 code from [SupportedLanguages.codes], or `null` to follow the system language.
  final String? languageCode;

  const AppSettingsEntity({this.themePreference = ThemePreference.system, this.languageCode});

  static const defaults = AppSettingsEntity();

  AppSettingsEntity withThemePreference(ThemePreference value) =>
      AppSettingsEntity(themePreference: value, languageCode: languageCode);

  AppSettingsEntity withLanguageCode(String? value) =>
      AppSettingsEntity(themePreference: themePreference, languageCode: value);

  @override
  bool operator ==(Object other) =>
      other is AppSettingsEntity && other.themePreference == themePreference && other.languageCode == languageCode;

  @override
  int get hashCode => Object.hash(themePreference, languageCode);
}
