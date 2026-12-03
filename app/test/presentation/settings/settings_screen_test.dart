import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/layout/data/pane_layout_repo_impl.dart';
import 'package:seclous_jdecompiler/core/layout/state/pane_layout_provider.dart';
import 'package:seclous_jdecompiler/core/settings/data/settings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/settings/settings_screen.dart';

import '../../helpers/fake_java_runtime_repo.dart';
import '../../helpers/fake_path_picker.dart';
import '../../helpers/overlay_semantics.dart';
import '../../helpers/pump_app.dart';

void main() {
  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('renders in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        await tester.pumpScreen(
          const SettingsScreen(),
          overrides: await defaultTestOverrides(),
          themeMode: themeMode,
          locale: locale,
        );

        expect(find.byKey(const Key('settings.theme')), findsOneWidget);
        expect(find.byKey(const Key('settings.language')), findsOneWidget);
        expect(find.text(locale.languageCode == 'de' ? 'Darstellung' : 'Appearance'), findsOneWidget);
        await tester.expectOverlayPortalsOwnSemanticsNodes();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('selecting "Dark" updates the settings state', (tester) async {
    await tester.pumpScreen(const SettingsScreen(), overrides: await defaultTestOverrides());

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
    expect(container.read(settingsProvider).value?.themePreference, ThemePreference.dark);
  });

  testWidgets('selecting "Deutsch" updates the language', (tester) async {
    await tester.pumpScreen(const SettingsScreen(), overrides: await defaultTestOverrides());

    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
    expect(container.read(settingsProvider).value?.languageCode, 'de');
  });

  group('layout', () {
    OutlinedButton resetButton(WidgetTester tester) =>
        tester.widget<OutlinedButton>(find.byKey(const Key('settings.layout.reset')));

    testWidgets('reset is disabled while no pane width is saved', (tester) async {
      await tester.pumpScreen(const SettingsScreen(), overrides: await defaultTestOverrides());

      expect(resetButton(tester).onPressed, isNull);
    });

    testWidgets('reset forgets all saved pane widths', (tester) async {
      await tester.pumpScreen(
        const SettingsScreen(),
        overrides: await defaultTestOverrides({PaneLayoutRepoImpl.widthsKey: '{"classView.tree": 400}'}),
      );
      expect(resetButton(tester).onPressed, isNotNull);

      await tester.ensureVisible(find.byKey(const Key('settings.layout.reset')));
      await tester.tap(find.byKey(const Key('settings.layout.reset')));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
      expect(container.read(paneLayoutProvider).value, isEmpty);
      expect(await container.read(paneLayoutRepoProvider).load(), isEmpty);
      expect(find.text('Layout reset'), findsOneWidget);
      expect(resetButton(tester).onPressed, isNull);
    });
  });

  group('Java (F4.1)', () {
    Future<(FakeJavaRuntimeRepo, ProviderContainer)> pumpJava(
      WidgetTester tester, {
      FakeJavaRuntimeRepo? java,
      FakePathPicker? picker,
      Map<String, Object> prefs = const {},
    }) async {
      final repo = java ?? FakeJavaRuntimeRepo();
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpScreen(
        const SettingsScreen(),
        overrides: [
          ...await defaultTestOverrides(prefs, repo),
          pathPickerProvider.overrideWithValue(picker ?? FakePathPicker()),
        ],
      );
      return (repo, ProviderScope.containerOf(tester.element(find.byType(SettingsScreen))));
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('shows the detected Java; a JRE has no bytecode view', (tester) async {
      await pumpJava(
        tester,
        java: FakeJavaRuntimeRepo(
          runtime: const JavaRuntimeEntity(
            executable: '/opt/jre-17/bin/java',
            home: '/opt/jre-17',
            version: '17.0.9',
            feature: 17,
            hasJavap: false,
            source: JavaRuntimeSource.javaHome,
          ),
        ),
      );
      expect(find.byKey(const Key('settings.java.found')), findsOneWidget);
      expect(find.textContaining('17.0.9'), findsOneWidget);
      expect(find.text('/opt/jre-17/bin/java'), findsOneWidget);
      expect(find.textContaining('No javap found'), findsOneWidget);
      expect(find.byKey(const Key('settings.java.error')), findsNothing);
    });

    testWidgets('Java older than 17 is shown as an error', (tester) async {
      await pumpJava(
        tester,
        java: FakeJavaRuntimeRepo(failure: const JavaTooOld(foundVersion: 11, requiredVersion: 17)),
      );
      expect(find.byKey(const Key('settings.java.error')), findsOneWidget);
      expect(find.textContaining('11'), findsWidgets);
    });

    testWidgets('apply, browse and reset change the configured path; detect again refreshes', (tester) async {
      final (java, container) = await pumpJava(tester, picker: FakePathPicker(directories: ['/opt/jdk-21']));
      final reset = find.byKey(const Key('settings.java.reset'));
      expect(tester.widget<TextButton>(reset).onPressed, isNull);

      await tester.enterText(find.byKey(const Key('settings.java.path')), '/opt/jdk-17');
      await tap(tester, find.byKey(const Key('settings.java.apply')));
      expect(container.read(settingsProvider).value?.javaPath, '/opt/jdk-17');
      expect(java.requestedPaths.last, '/opt/jdk-17');

      await tap(tester, find.byKey(const Key('settings.java.browse')));
      expect(container.read(settingsProvider).value?.javaPath, '/opt/jdk-21');
      expect(tester.widget<TextField>(find.byKey(const Key('settings.java.path'))).controller!.text, '/opt/jdk-21');

      await tap(tester, reset);
      expect(container.read(settingsProvider).value?.javaPath, isNull);
      expect(java.requestedPaths.last, isNull);

      await tap(tester, find.byKey(const Key('settings.java.redetect')));
      expect(java.invalidations, 1);
    });

    testWidgets('a cancelled browse dialog changes nothing', (tester) async {
      final (_, container) = await pumpJava(tester, prefs: {SettingsRepoImpl.javaPathKey: '/opt/jdk-17'});
      await tap(tester, find.byKey(const Key('settings.java.browse')));
      expect(container.read(settingsProvider).value?.javaPath, '/opt/jdk-17');
    });
  });
}
