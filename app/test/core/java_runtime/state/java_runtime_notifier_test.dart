import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/java_runtime/state/java_runtime_provider.dart';
import 'package:seclous_jdecompiler/core/settings/data/settings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';

import '../../../helpers/fake_java_runtime_repo.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeJavaRuntimeRepo java;
  late ProviderContainer container;

  Future<void> setUpContainer([Map<String, Object> prefs = const {}]) async {
    java = FakeJavaRuntimeRepo();
    // No automatic retries: a failing detection must surface as an error right away.
    container = ProviderContainer.test(overrides: await defaultTestOverrides(prefs, java), retry: (_, _) => null);
    container.listen(javaRuntimeProvider, (_, _) {});
  }

  test('detects with the configured Java path', () async {
    await setUpContainer({SettingsRepoImpl.javaPathKey: '/opt/jdk-21'});
    expect((await container.read(javaRuntimeProvider.future)).feature, 21);
    expect(java.requestedPaths, ['/opt/jdk-21']);
  });

  test('re-detects when the configured path changes', () async {
    await setUpContainer();
    await container.read(javaRuntimeProvider.future);
    await container.read(settingsProvider.notifier).changeJavaPath('/opt/jdk-17');
    await Future<void>.delayed(Duration.zero);
    await container.read(javaRuntimeProvider.future);
    expect(java.requestedPaths, [null, '/opt/jdk-17']);
  });

  test('errors become AsyncError; refresh invalidates and detects again', () async {
    await setUpContainer();
    java.failure = const JavaTooOld(foundVersion: 11, requiredVersion: 17);
    await expectLater(container.read(javaRuntimeProvider.future), throwsA(isA<JavaTooOld>()));

    java.failure = null;
    await container.read(javaRuntimeProvider.notifier).refresh();
    expect(container.read(javaRuntimeProvider).value?.version, '21.0.5');
    expect(java.invalidations, 1);
  });
}
