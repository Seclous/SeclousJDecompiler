import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/domain/settings_repo.dart';
import 'package:seclous_jdecompiler/core/settings/domain/settings_usecases.dart';

final class _FakeSettingsRepo implements SettingsRepo {
  AppSettingsEntity stored = AppSettingsEntity.defaults;

  @override
  Future<AppSettingsEntity> load() async => stored;

  @override
  Future<void> saveThemePreference(ThemePreference value) async => stored = stored.withThemePreference(value);

  @override
  Future<void> saveLanguageCode(String? value) async => stored = stored.withLanguageCode(value);

  @override
  Future<void> saveJavaPath(String? value) async => stored = stored.withJavaPath(value);
}

void main() {
  late _FakeSettingsRepo repo;

  setUp(() => repo = _FakeSettingsRepo());

  test('LoadSettingsUseCase returns stored settings', () async {
    repo.stored = const AppSettingsEntity(themePreference: ThemePreference.dark, languageCode: 'de');
    expect(await LoadSettingsUseCase(repo).call(), repo.stored);
  });

  test('ChangeThemePreferenceUseCase persists the preference', () async {
    await ChangeThemePreferenceUseCase(repo).call(ThemePreference.light);
    expect(repo.stored.themePreference, ThemePreference.light);
  });

  test('ChangeLanguageUseCase accepts supported languages and null', () async {
    await ChangeLanguageUseCase(repo).call('de');
    expect(repo.stored.languageCode, 'de');
    await ChangeLanguageUseCase(repo).call(null);
    expect(repo.stored.languageCode, isNull);
  });

  test('ChangeLanguageUseCase rejects unsupported languages', () {
    expect(() => ChangeLanguageUseCase(repo).call('fr'), throwsArgumentError);
  });

  test('ChangeJavaPathUseCase trims the path; blank means automatic detection', () async {
    expect(await ChangeJavaPathUseCase(repo).call('  /opt/jdk-21 '), '/opt/jdk-21');
    expect(repo.stored.javaPath, '/opt/jdk-21');
    expect(await ChangeJavaPathUseCase(repo).call('   '), isNull);
    expect(repo.stored.javaPath, isNull);
    await ChangeJavaPathUseCase(repo).call('/opt/jdk-17');
    expect(await ChangeJavaPathUseCase(repo).call(null), isNull);
    expect(repo.stored.javaPath, isNull);
  });

  test('withJavaPath keeps the other settings', () {
    const settings = AppSettingsEntity(themePreference: ThemePreference.dark, languageCode: 'de');
    final changed = settings.withJavaPath('/jdk');
    expect((changed.themePreference, changed.languageCode, changed.javaPath), (ThemePreference.dark, 'de', '/jdk'));
    expect(changed, isNot(settings));
    expect(changed.withThemePreference(ThemePreference.light).javaPath, '/jdk');
    expect(changed.withLanguageCode('en').javaPath, '/jdk');
  });
}
