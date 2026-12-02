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

  /// Java the decompiler uses (F4.1): a Java home, its `bin` folder or the `java` executable; `null` to
  /// detect it automatically (`JAVA_HOME`, then `PATH`).
  final String? javaPath;

  const AppSettingsEntity({this.themePreference = ThemePreference.system, this.languageCode, this.javaPath});

  static const defaults = AppSettingsEntity();

  AppSettingsEntity withThemePreference(ThemePreference value) =>
      AppSettingsEntity(themePreference: value, languageCode: languageCode, javaPath: javaPath);

  AppSettingsEntity withLanguageCode(String? value) =>
      AppSettingsEntity(themePreference: themePreference, languageCode: value, javaPath: javaPath);

  AppSettingsEntity withJavaPath(String? value) =>
      AppSettingsEntity(themePreference: themePreference, languageCode: languageCode, javaPath: value);

  @override
  bool operator ==(Object other) =>
      other is AppSettingsEntity &&
      other.themePreference == themePreference &&
      other.languageCode == languageCode &&
      other.javaPath == javaPath;

  @override
  int get hashCode => Object.hash(themePreference, languageCode, javaPath);
}
