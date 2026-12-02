import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_screen.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_tab.dart';
import 'package:seclous_jdecompiler/presentation/settings/settings_screen.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<void> pumpDashboard(WidgetTester tester, {ThemeMode themeMode = ThemeMode.light, Locale? locale}) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(
      const DashboardScreen(),
      overrides: await defaultTestOverrides(),
      themeMode: themeMode,
      locale: locale ?? const Locale('en'),
      routes: {Routes.settings: (context) => const SettingsScreen()},
    );
  }

  bool isPageVisible(WidgetTester tester, DashboardTab tab) {
    final stack = find.byType(IndexedStack);
    final page = find.descendant(of: stack, matching: find.byKey(Key('dashboard.page.${tab.name}')));
    return page.evaluate().isNotEmpty && tester.widget<IndexedStack>(stack).index == tab.index;
  }

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('renders the frame in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        await pumpDashboard(tester, themeMode: themeMode, locale: locale);

        final de = locale.languageCode == 'de';
        for (final tab in DashboardTab.values) {
          expect(find.byKey(Key('dashboard.tab.${tab.name}')), findsOneWidget);
        }
        expect(find.byKey(const Key('dashboard.workspaceSwitcher')), findsOneWidget);
        expect(find.byKey(const Key('dashboard.search')), findsOneWidget);
        expect(find.text('Offline'), findsOneWidget);
        expect(find.text(de ? 'Kein Arbeitsbereich' : 'No workspace'), findsOneWidget);
        expect(find.text(de ? 'Übersicht' : 'Overview'), findsNWidgets(2)); // tab + page header
        expect(isPageVisible(tester, DashboardTab.overview), isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('selecting a tab shows its page', (tester) async {
    await pumpDashboard(tester);

    final findingsTab = find.byKey(const Key('dashboard.tab.findings'));
    await tester.ensureVisible(findingsTab); // the tab strip scrolls when the window is narrow
    await tester.pumpAndSettle();
    await tester.tap(findingsTab);
    await tester.pumpAndSettle();

    expect(isPageVisible(tester, DashboardTab.findings), isTrue);
    expect(isPageVisible(tester, DashboardTab.overview), isFalse);
  });

  testWidgets('workspace switcher and search are disabled without a workspace', (tester) async {
    await pumpDashboard(tester);

    final switcher = tester.widget<TextButton>(find.byKey(const Key('dashboard.workspaceSwitcher')));
    expect(switcher.onPressed, isNull);
    expect(tester.widget<TextField>(find.byKey(const Key('dashboard.search'))).enabled, isFalse);
    expect(find.byTooltip('Open a workspace to search.'), findsOneWidget);
    expect(find.text('No workspace open'), findsWidgets);
  });

  testWidgets('the settings button opens the settings', (tester) async {
    await pumpDashboard(tester);

    await tester.tap(find.byTooltip('Settings (Ctrl+,)'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('Ctrl+, opens the settings', (tester) async {
    await pumpDashboard(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
  });
}
