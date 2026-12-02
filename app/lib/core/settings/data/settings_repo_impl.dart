import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/domain/settings_repo.dart';
import 'package:seclous_jdecompiler/services/storage/key_value_store_service.dart';

final class SettingsRepoImpl implements SettingsRepo {
  static const themePreferenceKey = 'settings.themePreference';
  static const languageCodeKey = 'settings.languageCode';
  static const javaPathKey = 'settings.javaPath';

  final KeyValueStoreService _store;
  const SettingsRepoImpl(this._store);

  @override
  Future<AppSettingsEntity> load() => guardExceptions(() async {
    return AppSettingsEntity(
      themePreference: _parseThemePreference(_store.getString(themePreferenceKey)),
      languageCode: _parseLanguageCode(_store.getString(languageCodeKey)),
      javaPath: _store.getString(javaPathKey),
    );
  });

  @override
  Future<void> saveThemePreference(ThemePreference value) =>
      guardExceptions(() => _store.setString(themePreferenceKey, value.name));

  @override
  Future<void> saveLanguageCode(String? value) => guardExceptions(() async {
    if (value == null) {
      await _store.remove(languageCodeKey);
    } else {
      await _store.setString(languageCodeKey, value);
    }
  });

  @override
  Future<void> saveJavaPath(String? value) => guardExceptions(() async {
    if (value == null) {
      await _store.remove(javaPathKey);
    } else {
      await _store.setString(javaPathKey, value);
    }
  });

  /// Unknown or missing values fall back to the default instead of failing.
  static ThemePreference _parseThemePreference(String? raw) =>
      ThemePreference.values.where((p) => p.name == raw).firstOrNull ?? ThemePreference.system;

  static String? _parseLanguageCode(String? raw) => SupportedLanguages.codes.contains(raw) ? raw : null;
}

final settingsRepoProvider = Provider<SettingsRepo>((Ref ref) {
  final store = ref.watch(keyValueStoreServiceProvider);
  return SettingsRepoImpl(store);
});
