import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/settings/data/settings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/domain/settings_usecases.dart';

/// ViewModel for app-wide settings (theme, language, Java path).
final class SettingsNotifier extends AsyncNotifier<AppSettingsEntity> {
  @override
  FutureOr<AppSettingsEntity> build() => LoadSettingsUseCase(ref.read(settingsRepoProvider)).call();

  Future<void> changeThemePreference(ThemePreference value) async {
    final changeTheme = ChangeThemePreferenceUseCase(ref.read(settingsRepoProvider));
    final current = state.value ?? AppSettingsEntity.defaults;
    state = await AsyncValue.guard(() async {
      await changeTheme(value);
      return current.withThemePreference(value);
    });
  }

  Future<void> changeLanguage(String? languageCode) async {
    final changeLanguage = ChangeLanguageUseCase(ref.read(settingsRepoProvider));
    final current = state.value ?? AppSettingsEntity.defaults;
    state = await AsyncValue.guard(() async {
      await changeLanguage(languageCode);
      return current.withLanguageCode(languageCode);
    });
  }

  /// [javaPath] blank or `null` → detect Java automatically.
  Future<void> changeJavaPath(String? javaPath) async {
    final changeJavaPath = ChangeJavaPathUseCase(ref.read(settingsRepoProvider));
    final current = state.value ?? AppSettingsEntity.defaults;
    state = await AsyncValue.guard(() async => current.withJavaPath(await changeJavaPath(javaPath)));
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettingsEntity>(SettingsNotifier.new);
