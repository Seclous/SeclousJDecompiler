import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/presentation/settings/settings_screen.dart';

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
}
