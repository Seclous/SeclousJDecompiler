import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_screen.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_tab.dart';
import 'package:seclous_jdecompiler/presentation/settings/settings_screen.dart';

import '../../helpers/fake_path_picker.dart';
import '../../helpers/fake_workspace_repo.dart';
import '../../helpers/pump_app.dart';

const _wsPath = '/analysis/acme-prod';
const _inputDir = '/data/inputs';
const _inputJar = '/data/app.ear';

WorkspaceEntity _acme() => WorkspaceEntity(
  path: _wsPath,
  name: 'acme-prod',
  createdAt: FakeWorkspaceRepo.createdAt,
  inputs: [FakeWorkspaceRepo.input(_inputDir), FakeWorkspaceRepo.input(_inputJar)],
);

void main() {
  late FakeWorkspaceRepo repo;
  late FakePathPicker picker;

  setUp(() {
    repo = FakeWorkspaceRepo(workspaces: {_wsPath: _acme()});
    picker = FakePathPicker();
  });

  Future<void> pumpDashboard(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
    Locale? locale,
    Size size = const Size(1400, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(
      const DashboardScreen(),
      overrides: [
        ...await defaultTestOverrides(),
        workspaceRepoProvider.overrideWithValue(repo),
        pathPickerProvider.overrideWithValue(picker),
      ],
      themeMode: themeMode,
      locale: locale ?? const Locale('en'),
      routes: {Routes.settings: (context) => const SettingsScreen()},
    );
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openAcme(WidgetTester tester) async {
    picker.directories.add(_wsPath);
    await tapAndSettle(tester, find.byKey(const Key('workspace.open')).first);
  }

  bool isPageVisible(WidgetTester tester, DashboardTab tab) {
    final stack = find.byType(IndexedStack);
    final page = find.descendant(of: stack, matching: find.byKey(Key('dashboard.page.${tab.name}')));
    return page.evaluate().isNotEmpty && tester.widget<IndexedStack>(stack).index == tab.index;
  }

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('renders the frame in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        repo.recent.add(const RecentWorkspaceEntity(path: _wsPath, name: 'acme-prod'));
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
        expect(find.text(de ? 'Zuletzt verwendete Arbeitsbereiche' : 'Recent workspaces'), findsOneWidget);
        expect(isPageVisible(tester, DashboardTab.overview), isTrue);
        expect(tester.takeException(), isNull);
      });

      testWidgets('renders an open workspace in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        await pumpDashboard(tester, themeMode: themeMode, locale: locale);
        await openAcme(tester);

        final de = locale.languageCode == 'de';
        expect(find.text(_inputDir), findsOneWidget);
        expect(find.text(_inputJar), findsOneWidget);
        expect(find.textContaining(de ? '2 Eingaben' : '2 inputs'), findsOneWidget);
        expect(find.text(de ? 'Eingaben hinzufügen' : 'Add inputs'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a narrow window with an open workspace does not overflow', (tester) async {
    await pumpDashboard(tester, size: const Size(640, 480));
    await openAcme(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selecting a tab shows its page', (tester) async {
    await pumpDashboard(tester);

    await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.findings')));

    expect(isPageVisible(tester, DashboardTab.findings), isTrue);
    expect(isPageVisible(tester, DashboardTab.overview), isFalse);
  });

  testWidgets('without a workspace: New/Open actions, search disabled with a reason', (tester) async {
    await pumpDashboard(tester);

    expect(find.byKey(const Key('workspace.new')), findsWidgets);
    expect(find.byKey(const Key('workspace.open')), findsWidgets);
    expect(tester.widget<TextField>(find.byKey(const Key('dashboard.search'))).enabled, isFalse);
    expect(find.byTooltip('Open a workspace to search.'), findsOneWidget);
    expect(find.text('No workspace open'), findsWidgets);
  });

  testWidgets('opening a workspace shows it in the switcher, overview and status bar', (tester) async {
    await pumpDashboard(tester);

    await openAcme(tester);

    expect(repo.calls, ['open $_wsPath']);
    expect(
      find.descendant(of: find.byKey(const Key('dashboard.workspaceSwitcher')), matching: find.text('acme-prod')),
      findsOneWidget,
    );
    expect(find.text(_wsPath), findsOneWidget); // status bar
    expect(find.text(_inputDir), findsOneWidget);
    expect(find.byTooltip('Search is available once the workspace has been scanned.'), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.archives')));
    expect(find.text('Nothing to show yet'), findsOneWidget);
  });

  testWidgets('cancelling the folder picker does nothing', (tester) async {
    await pumpDashboard(tester);
    await tapAndSettle(tester, find.byKey(const Key('workspace.open')).first);
    expect(repo.calls, isEmpty);
  });

  testWidgets('a failing open is shown as a SnackBar', (tester) async {
    await pumpDashboard(tester);
    picker.directories.add('/not/a/workspace');

    await tapAndSettle(tester, find.byKey(const Key('workspace.open')).first);

    expect(find.text('/not/a/workspace does not contain a workspace.'), findsOneWidget);
    expect(find.text('No workspace open'), findsWidgets);
  });

  testWidgets('a recent workspace opens on tap and can be removed from the list', (tester) async {
    repo.recent.addAll(const [
      RecentWorkspaceEntity(path: _wsPath, name: 'acme-prod'),
      RecentWorkspaceEntity(path: '/gone', name: 'gone'),
    ]);
    await pumpDashboard(tester);

    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byKey(const Key('workspace.recent./gone')),
        matching: find.byTooltip('Remove from list'),
      ),
    );
    expect(find.byKey(const Key('workspace.recent./gone')), findsNothing);
    expect(repo.recent.map((r) => r.path), [_wsPath]);

    await tapAndSettle(tester, find.byKey(const Key('workspace.recent.$_wsPath')));
    expect(repo.calls, ['open $_wsPath']);
    expect(find.text(_inputDir), findsOneWidget);
  });

  testWidgets('the workspace menu offers new/open/recent and closes the workspace', (tester) async {
    repo.workspaces['/other'] = WorkspaceEntity(path: '/other', name: 'other', createdAt: FakeWorkspaceRepo.createdAt);
    repo.recent.add(const RecentWorkspaceEntity(path: '/other', name: 'other'));
    await pumpDashboard(tester);
    await openAcme(tester);

    await tapAndSettle(tester, find.byKey(const Key('dashboard.workspaceSwitcher')));
    expect(find.byKey(const Key('workspaceMenu.new')), findsOneWidget);
    expect(find.byKey(const Key('workspaceMenu.open')), findsOneWidget);
    expect(find.byKey(const Key('workspaceMenu.recent./other')), findsOneWidget);
    // The open workspace is not offered as "recent".
    expect(find.byKey(const Key('workspaceMenu.recent.$_wsPath')), findsNothing);

    await tapAndSettle(tester, find.byKey(const Key('workspaceMenu.close')));
    expect(repo.calls.last, 'close');
    expect(find.text('No workspace open'), findsWidgets);
  });

  testWidgets('switching to a recent workspace from the menu', (tester) async {
    repo.workspaces['/other'] = WorkspaceEntity(path: '/other', name: 'other', createdAt: FakeWorkspaceRepo.createdAt);
    repo.recent.add(const RecentWorkspaceEntity(path: '/other', name: 'other'));
    await pumpDashboard(tester);
    await openAcme(tester);

    await tapAndSettle(tester, find.byKey(const Key('dashboard.workspaceSwitcher')));
    await tapAndSettle(tester, find.byKey(const Key('workspaceMenu.recent./other')));

    expect(find.text('/other'), findsOneWidget); // status bar
  });

  testWidgets('Ctrl+O opens a workspace, Ctrl+N the create dialog', (tester) async {
    await pumpDashboard(tester);
    picker.directories.add(_wsPath);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyO);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(repo.calls, ['open $_wsPath']);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('inputs can be added from the overview', (tester) async {
    await pumpDashboard(tester);
    await openAcme(tester);

    picker.files.add(['/data/x.jar', '/data/y.war']);
    await tapAndSettle(tester, find.byKey(const Key('workspace.addInputs')));
    await tapAndSettle(tester, find.text('Add files…'));
    expect(find.text('/data/x.jar'), findsOneWidget);

    picker.directories.add('/data/more');
    await tapAndSettle(tester, find.byKey(const Key('workspace.addInputs')));
    await tapAndSettle(tester, find.text('Add folder…'));
    expect(find.text('/data/more'), findsOneWidget);
    expect(find.textContaining('5 inputs'), findsOneWidget);
  });

  testWidgets('a failing add-inputs keeps the workspace and shows the error', (tester) async {
    await pumpDashboard(tester);
    await openAcme(tester);

    repo.failNext = const InputNotFound(inputPath: '/data/x.jar');
    picker.files.add(['/data/x.jar']);
    await tapAndSettle(tester, find.byKey(const Key('workspace.addInputs')));
    await tapAndSettle(tester, find.text('Add files…'));

    expect(find.text('The input /data/x.jar does not exist.'), findsOneWidget);
    expect(find.text(_inputDir), findsOneWidget);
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
