import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';

abstract interface class SettingsRepo {
  Future<AppSettingsEntity> load();

  Future<void> saveThemePreference(ThemePreference value);

  /// `null` means "follow the system language".
  Future<void> saveLanguageCode(String? value);

  /// `null` means "detect Java automatically".
  Future<void> saveJavaPath(String? value);
}
