import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/settings/data/settings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/domain/settings_repo.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';

import '../../../helpers/pump_app.dart';

final class _FailingSettingsRepo implements SettingsRepo {
  @override
  Future<AppSettingsEntity> load() async => AppSettingsEntity.defaults;

  @override
  Future<void> saveThemePreference(ThemePreference value) async => throw const StorageFull();

  @override
  Future<void> saveLanguageCode(String? value) async => throw const StorageFull();

  @override
  Future<void> saveJavaPath(String? value) async => throw const StorageFull();
}

void main() {
  test('loads settings on first read', () async {
    final container = ProviderContainer.test(
      overrides: await defaultTestOverrides({SettingsRepoImpl.themePreferenceKey: 'dark'}),
    );
    final settings = await container.read(settingsProvider.future);
    expect(settings.themePreference, ThemePreference.dark);
  });

  test('changeThemePreference updates state and persists', () async {
    final container = ProviderContainer.test(overrides: await defaultTestOverrides());
    await container.read(settingsProvider.future);

    await container.read(settingsProvider.notifier).changeThemePreference(ThemePreference.light);

    expect(container.read(settingsProvider).value?.themePreference, ThemePreference.light);
    final reloaded = await container.read(settingsRepoProvider).load();
    expect(reloaded.themePreference, ThemePreference.light);
  });

  test('changeLanguage updates state', () async {
    final container = ProviderContainer.test(overrides: await defaultTestOverrides());
    await container.read(settingsProvider.future);

    await container.read(settingsProvider.notifier).changeLanguage('de');

    expect(container.read(settingsProvider).value?.languageCode, 'de');
  });

  test('changeJavaPath updates state and persists; blank resets to automatic', () async {
    final container = ProviderContainer.test(overrides: await defaultTestOverrides());
    await container.read(settingsProvider.future);

    await container.read(settingsProvider.notifier).changeJavaPath(' /opt/jdk-21 ');
    expect(container.read(settingsProvider).value?.javaPath, '/opt/jdk-21');
    expect((await container.read(settingsRepoProvider).load()).javaPath, '/opt/jdk-21');

    await container.read(settingsProvider.notifier).changeJavaPath('');
    expect(container.read(settingsProvider).value?.javaPath, isNull);
  });

  test('a failing save results in an AsyncError carrying the AppException', () async {
    final container = ProviderContainer.test(
      overrides: [settingsRepoProvider.overrideWithValue(_FailingSettingsRepo())],
    );
    await container.read(settingsProvider.future);

    await container.read(settingsProvider.notifier).changeThemePreference(ThemePreference.dark);

    final state = container.read(settingsProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<StorageFull>());
  });
}
