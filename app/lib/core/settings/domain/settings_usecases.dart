import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/domain/settings_repo.dart';

final class LoadSettingsUseCase {
  final SettingsRepo _repo;
  const LoadSettingsUseCase(this._repo);

  Future<AppSettingsEntity> call() => _repo.load();
}

final class ChangeThemePreferenceUseCase {
  final SettingsRepo _repo;
  const ChangeThemePreferenceUseCase(this._repo);

  Future<void> call(ThemePreference value) => _repo.saveThemePreference(value);
}

final class ChangeLanguageUseCase {
  final SettingsRepo _repo;
  const ChangeLanguageUseCase(this._repo);

  /// [languageCode] must be one of [SupportedLanguages.codes] or `null` (system language).
  Future<void> call(String? languageCode) {
    if (languageCode != null && !SupportedLanguages.codes.contains(languageCode)) {
      throw ArgumentError.value(languageCode, 'languageCode', 'Unsupported language');
    }
    return _repo.saveLanguageCode(languageCode);
  }
}

final class ChangeJavaPathUseCase {
  final SettingsRepo _repo;
  const ChangeJavaPathUseCase(this._repo);

  /// Blank or `null` switches back to automatic detection.
  Future<String?> call(String? javaPath) async {
    final value = javaPath == null || javaPath.trim().isEmpty ? null : javaPath.trim();
    await _repo.saveJavaPath(value);
    return value;
  }
}
