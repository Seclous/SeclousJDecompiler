import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/app.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/error_reporter.dart';
import 'package:seclous_jdecompiler/core/settings/data/settings_repo_impl.dart';

import 'helpers/pump_app.dart';

void main() {
  Future<ProviderContainer> pumpApp(WidgetTester tester, [Map<String, Object> prefs = const {}]) async {
    final container = ProviderContainer.test(overrides: await defaultTestOverrides(prefs));
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const SeclousJDecompilerApp()));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('starts on the home screen and navigates to settings', (tester) async {
    await pumpApp(tester, {SettingsRepoImpl.languageCodeKey: 'en'});

    expect(find.text('No workspace open'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('applies persisted theme and language', (tester) async {
    await pumpApp(tester, {SettingsRepoImpl.themePreferenceKey: 'dark', SettingsRepoImpl.languageCodeKey: 'de'});

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(find.text('Kein Arbeitsbereich geöffnet'), findsOneWidget);
  });

  testWidgets('globally reported errors are shown as a localized SnackBar', (tester) async {
    final container = await pumpApp(tester, {SettingsRepoImpl.languageCodeKey: 'en'});

    container.read(errorReporterProvider).report(const StorageFull(), StackTrace.current);
    await tester.pumpAndSettle();

    expect(find.text('There is not enough free disk space.'), findsOneWidget);
  });
}
