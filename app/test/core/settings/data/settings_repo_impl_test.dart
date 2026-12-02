import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/settings/data/settings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/services/storage/key_value_store_service.dart';

import '../../../helpers/pump_app.dart';

void main() {
  Future<SettingsRepoImpl> createRepo([Map<String, Object> values = const {}]) async =>
      SettingsRepoImpl(KeyValueStoreService(await fakeSharedPreferences(values)));

  test('load returns defaults when nothing is stored', () async {
    expect(await (await createRepo()).load(), AppSettingsEntity.defaults);
  });

  test('load reads stored values', () async {
    final repo = await createRepo({
      SettingsRepoImpl.themePreferenceKey: 'dark',
      SettingsRepoImpl.languageCodeKey: 'de',
    });
    expect(await repo.load(), const AppSettingsEntity(themePreference: ThemePreference.dark, languageCode: 'de'));
  });

  test('load falls back to defaults for unknown stored values', () async {
    final repo = await createRepo({
      SettingsRepoImpl.themePreferenceKey: 'neon',
      SettingsRepoImpl.languageCodeKey: 'xx',
    });
    expect(await repo.load(), AppSettingsEntity.defaults);
  });

  test('save + load round trip', () async {
    final repo = await createRepo();
    await repo.saveThemePreference(ThemePreference.light);
    await repo.saveLanguageCode('en');
    expect(await repo.load(), const AppSettingsEntity(themePreference: ThemePreference.light, languageCode: 'en'));

    await repo.saveLanguageCode(null);
    expect((await repo.load()).languageCode, isNull);
  });

  test('the Java path is stored, loaded and removed', () async {
    final repo = await createRepo({SettingsRepoImpl.javaPathKey: '/opt/jdk-17'});
    expect((await repo.load()).javaPath, '/opt/jdk-17');

    await repo.saveJavaPath('/opt/jdk-21');
    expect((await repo.load()).javaPath, '/opt/jdk-21');

    await repo.saveJavaPath(null);
    expect((await repo.load()).javaPath, isNull);
  });
}
