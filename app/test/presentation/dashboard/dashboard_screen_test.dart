import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/layout/domain/dependency_view_mode.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/presentation/archives/class_view.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_screen.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_tab.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/dashboard_top_bar.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';
import 'package:seclous_jdecompiler/presentation/settings/settings_screen.dart';

import '../../helpers/fake_bytecode_repo.dart';
import '../../helpers/fake_decompilation_repo.dart';
import '../../helpers/fake_extraction_repo.dart';
import '../../helpers/fake_inspection_repo.dart';
import '../../helpers/fake_path_picker.dart';
import '../../helpers/fake_scan_repo.dart';
import '../../helpers/fake_workspace_repo.dart';
import '../../helpers/fake_xref_repo.dart';
import '../../helpers/overlay_semantics.dart';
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
  late FakeScanRepo scanRepo;
  late FakeExtractionRepo extractionRepo;
  late FakeDecompilationRepo decompilationRepo;
  late FakeXrefRepo xrefRepo;
  late FakeBytecodeRepo bytecodeRepo;

  setUp(() {
    bytecodeRepo = FakeBytecodeRepo();
    repo = FakeWorkspaceRepo(workspaces: {_wsPath: _acme()});
    picker = FakePathPicker();
    scanRepo = FakeScanRepo();
    extractionRepo = FakeExtractionRepo();
    decompilationRepo = FakeDecompilationRepo();
    xrefRepo = FakeXrefRepo();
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
        ...await defaultTestOverrides(const {}, null, decompilationRepo, xrefRepo, bytecodeRepo),
        workspaceRepoProvider.overrideWithValue(repo),
        pathPickerProvider.overrideWithValue(picker),
        scanRepoProvider.overrideWithValue(scanRepo),
        extractionRepoProvider.overrideWithValue(extractionRepo),
        inspectionRepoProvider.overrideWithValue(FakeInspectionRepo()),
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
    final stack = find.byType(IndexedStack).first;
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
        expect(find.text('Offline'), findsNothing);
        expect(find.text(de ? 'Kein Arbeitsbereich' : 'No workspace'), findsOneWidget);
        expect(find.text(de ? 'Übersicht' : 'Overview'), findsNWidgets(2)); // tab + page header
        expect(find.text(de ? 'Zuletzt verwendete Arbeitsbereiche' : 'Recent workspaces'), findsOneWidget);
        expect(isPageVisible(tester, DashboardTab.overview), isTrue);
        await tester.expectOverlayPortalsOwnSemanticsNodes();
        expect(tester.takeException(), isNull);
      });

      testWidgets('renders an open workspace in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        await pumpDashboard(tester, themeMode: themeMode, locale: locale);
        await openAcme(tester);

        final de = locale.languageCode == 'de';
        expect(find.text(_inputDir), findsOneWidget);
        expect(find.text(_inputJar), findsOneWidget);
        expect(find.textContaining(de ? '2 Eingaben' : '2 inputs'), findsOneWidget);
        // The test font is wider than real fonts: the German labels collapse to icons (label in the tooltip).
        final addInputs = de ? find.byTooltip('Eingaben hinzufügen') : find.text('Add inputs');
        expect(addInputs, findsOneWidget);
        await tester.expectOverlayPortalsOwnSemanticsNodes();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a narrow window with an open workspace does not overflow', (tester) async {
    await pumpDashboard(tester, size: const Size(640, 480));
    await openAcme(tester);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide window shows every tab inline, no tabs menu, no app title', (tester) async {
    await pumpDashboard(tester);

    expect(find.byKey(const Key('dashboard.tabsMenu')), findsNothing);
    expect(find.text('Java Decompiler'), findsNothing);
    // Search and settings are bound to the right edge.
    final barRight = tester.getTopRight(find.byType(DashboardTopBar)).dx;
    expect(tester.getTopRight(find.byTooltip('Settings (Ctrl+,)')).dx, greaterThan(barRight - 60));
    expect(
      tester.getTopRight(find.byKey(const Key('dashboard.search'))).dx,
      greaterThan(tester.getTopLeft(find.byTooltip('Settings (Ctrl+,)')).dx - 20),
    );
  });

  for (final locale in const [Locale('en'), Locale('de')]) {
    testWidgets('a narrow window collapses the tabs into a three-dots menu (${locale.languageCode})', (tester) async {
      await pumpDashboard(tester, size: const Size(640, 480), locale: locale);

      expect(find.byKey(const Key('dashboard.tabsMenu')), findsOneWidget);
      expect(find.byKey(const Key('dashboard.tab.overview')), findsOneWidget); // selected tab stays visible
      expect(find.byKey(const Key('dashboard.tab.findings')), findsNothing);

      await tapAndSettle(tester, find.byKey(const Key('dashboard.tabsMenu')));
      for (final tab in DashboardTab.values) {
        expect(find.byKey(Key('dashboard.tabMenu.${tab.name}')), findsOneWidget);
      }
      await tester.expectOverlayPortalsOwnSemanticsNodes(); // menu open
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tabMenu.findings')));

      expect(isPageVisible(tester, DashboardTab.findings), isTrue);
      expect(find.byKey(const Key('dashboard.tab.findings')), findsOneWidget);
      expect(find.byKey(const Key('dashboard.tab.overview')), findsNothing);
      await tester.expectOverlayPortalsOwnSemanticsNodes();
      expect(tester.takeException(), isNull);
    });
  }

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
    await tester.expectOverlayPortalsOwnSemanticsNodes(); // menu open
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

  group('scan', () {
    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final locale in const [Locale('en'), Locale('de')]) {
        testWidgets('renders scan results in ${themeMode.name} / ${locale.languageCode}', (tester) async {
          scanRepo.summary = FakeScanRepo.scannedSummary();
          await pumpDashboard(tester, themeMode: themeMode, locale: locale);
          await openAcme(tester);

          final de = locale.languageCode == 'de';
          expect(find.text(de ? '4.812' : '4,812'), findsOneWidget);
          expect(find.text(de ? '1.203 eindeutig (SHA-256)' : '1,203 unique (SHA-256)'), findsOneWidget);
          expect(find.text(de ? '912.405' : '912,405'), findsOneWidget);
          expect(find.text(de ? 'Grenze 10' : 'limit 10'), findsOneWidget);
          expect(find.text('23'), findsOneWidget);
          expect(find.text(de ? 'Erneut scannen' : 'Rescan'), findsOneWidget);
          expect(find.textContaining(de ? 'letzter Scan' : 'last scan'), findsOneWidget);
          expect(find.text('java.base.jmod'), findsOneWidget);
          expect(find.text('billing-core.jar'), findsOneWidget);
          expect(find.text('17–21'), findsOneWidget);
          expect(find.text(de ? '25 MB' : '25 MB'), findsOneWidget);
          for (final major in [52, 55, 61, 65, 69]) {
            expect(find.byKey(Key('javaVersionChart.bar.$major')), findsOneWidget);
          }
          await tester.scrollUntilVisible(
            find.text(de ? 'Fehler' : 'Error'),
            200,
            scrollable: find.descendant(
              of: find.byKey(const Key('overview.scroll')),
              matching: find.byType(Scrollable),
            ),
          );
          expect(find.text(de ? 'Fehler' : 'Error'), findsOneWidget);
          expect(find.text(de ? 'Warnung' : 'Warning'), findsOneWidget);
          expect(
            find.text(
              de
                  ? 'Das Archiv /opt/legacy-utils.jar ist beschädigt oder unvollständig.'
                  : 'The archive /opt/legacy-utils.jar is corrupt or truncated.',
            ),
            findsOneWidget,
          );
          expect(find.text(_inputDir), findsOneWidget);
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('scan results fit a narrow window', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester, size: const Size(640, 480));
      await openAcme(tester);
      await tester.drag(find.byKey(const Key('overview.scroll')), const Offset(0, -2000));
      await tester.pumpAndSettle();
      await tester.expectOverlayPortalsOwnSemanticsNodes();
      expect(tester.takeException(), isNull);
    });

    testWidgets('before the first scan: hint card and a Scan button', (tester) async {
      await pumpDashboard(tester);
      await openAcme(tester);

      expect(find.byKey(const Key('overview.notScanned')), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('scan.start'))).onPressed, isNotNull);
    });

    testWidgets('a running scan shows progress and can be cancelled', (tester) async {
      scanRepo.release = Completer<void>();
      await pumpDashboard(tester);
      await openAcme(tester);

      await tester.tap(find.byKey(const Key('scan.start')));
      await tester.pump();

      expect(find.byKey(const Key('scanJob')), findsOneWidget);
      expect(find.textContaining('1 / 4 files · 3 archives'), findsOneWidget);
      expect(find.text('/data/app.ear!/web.war'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('scan.start'))).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('workspace.addInputs'))).onPressed, isNull);

      await tester.tap(find.byKey(const Key('scanJob.cancel')));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('scanJob')), findsNothing);
      expect(find.text('The scan was cancelled. The previous results are unchanged.'), findsOneWidget);
      expect(find.byKey(const Key('overview.notScanned')), findsOneWidget);
    });

    testWidgets('largest archives open the Archives tab; drill-down resets on a rescan', (tester) async {
      scanRepo.summary = ScanSummaryEntity(
        lastScanAt: FakeScanRepo.scannedAt,
        archiveCount: 4,
        uniqueArchiveCount: 3,
        classCount: 4,
        largestArchives: const [
          ArchiveSummaryEntity(
            sha256: FakeInspectionRepo.coreSha,
            kind: 'jar',
            size: 3000,
            classCount: 3,
            path: FakeInspectionRepo.corePath,
            locationCount: 2,
          ),
        ],
      );
      await pumpDashboard(tester);
      await openAcme(tester);

      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      expect(isPageVisible(tester, DashboardTab.archives), isTrue);
      expect(find.byKey(const Key('archive.gav')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.overview')));
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.showAll')));
      expect(isPageVisible(tester, DashboardTab.archives), isTrue);
      expect(find.byKey(const Key('archives.list')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const Key('archives.row.1')));
      expect(find.byKey(const Key('archive.tab.overview')), findsOneWidget);

      // A rescan replaces the inventory: the drill-down goes back to the list.
      scanRepo.nextSummary = ScanSummaryEntity(lastScanAt: DateTime.utc(2026, 12, 3), archiveCount: 4);
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.overview')));
      await tapAndSettle(tester, find.byKey(const Key('scan.start')));
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.archives')));
      expect(find.byKey(const Key('archives.list')), findsOneWidget);
    });

    testWidgets('a finished scan shows its results', (tester) async {
      await pumpDashboard(tester);
      await openAcme(tester);

      await tapAndSettle(tester, find.byKey(const Key('scan.start')));

      expect(scanRepo.calls, contains('scan'));
      expect(find.text('4,812'), findsOneWidget);
      expect(find.byKey(const Key('overview.notScanned')), findsNothing);

      // The Findings tab lists the findings now.
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.findings')));
      expect(find.byKey(const Key('findings.table')), findsOneWidget);
      expect(find.text('This view fills once the workspace inputs have been scanned.'), findsNothing);
    });

    testWidgets('there is no Classes tab', (tester) async {
      await pumpDashboard(tester);
      expect(DashboardTab.values.map((t) => t.name), ['overview', 'archives', 'connections', 'findings']);
      expect(find.byKey(const Key('dashboard.tab.classes')), findsNothing);
    });

    testWidgets('Latest findings → Show all opens the Findings tab; a finding opens its class', (tester) async {
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('scan.start')));

      await tester.scrollUntilVisible(
        find.byKey(const Key('latestFindings.showAll')),
        200,
        scrollable: find.descendant(of: find.byKey(const Key('overview.scroll')), matching: find.byType(Scrollable)),
      );
      await tapAndSettle(tester, find.byKey(const Key('latestFindings.showAll')));
      expect(isPageVisible(tester, DashboardTab.findings), isTrue);

      await tapAndSettle(tester, find.byKey(const Key('findings.row.4')));
      await tapAndSettle(tester, find.byKey(const Key('findings.openClass')));
      expect(isPageVisible(tester, DashboardTab.archives), isTrue);
      expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('dashboard.back')));
      expect(isPageVisible(tester, DashboardTab.findings), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Connections: a chain class opens in the Archives tab; back restores the search', (tester) async {
      xrefRepo = FakeXrefRepo.indexed();
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('scan.start')));
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.connections')));
      expect(isPageVisible(tester, DashboardTab.connections), isTrue);

      for (final field in ['connections.from', 'connections.to']) {
        await tapAndSettle(tester, find.byKey(Key(field)));
        await tester.enterText(find.byKey(const Key('searchEverywhere.field')), 'Invoice');
        await tester.pump(SearchEverywhereDialog.debounce);
        await tester.pumpAndSettle();
        await tapAndSettle(tester, find.byKey(const Key('searchEverywhere.hit.0')));
      }
      await tapAndSettle(tester, find.byKey(const Key('connections.find')));
      expect(find.byKey(const Key('connections.graph')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('connections.graph.node.1')));
      expect(isPageVisible(tester, DashboardTab.archives), isTrue);

      await tapAndSettle(tester, find.byKey(const Key('dashboard.back')));
      expect(isPageVisible(tester, DashboardTab.connections), isTrue);
      expect(find.byKey(const Key('connections.graph')), findsOneWidget);

      // Back steps through the search's inputs too.
      await tapAndSettle(tester, find.byKey(const Key('dashboard.back')));
      expect(find.byKey(const Key('connections.graph')), findsNothing);
      expect(find.byKey(const Key('connections.find')), findsOneWidget);
    });

    testWidgets('a failing scan is shown as a SnackBar', (tester) async {
      await pumpDashboard(tester);
      await openAcme(tester);

      scanRepo.failNext = const StorageFull();
      await tapAndSettle(tester, find.byKey(const Key('scan.start')));

      expect(find.text('There is not enough free disk space.'), findsOneWidget);
    });

    testWidgets('a failing summary shows an inline error with retry', (tester) async {
      scanRepo.failSummary = const StorageFull();
      await pumpDashboard(tester);
      await openAcme(tester);

      expect(find.text('There is not enough free disk space.'), findsOneWidget);
      scanRepo.failSummary = null;
      await tapAndSettle(tester, find.text('Retry'));
      expect(find.byKey(const Key('overview.notScanned')), findsOneWidget);
    });

    testWidgets('without inputs the Scan button is disabled with a reason', (tester) async {
      repo.workspaces['/empty'] = WorkspaceEntity(
        path: '/empty',
        name: 'empty',
        createdAt: FakeWorkspaceRepo.createdAt,
      );
      await pumpDashboard(tester);
      picker.directories.add('/empty');
      await tapAndSettle(tester, find.byKey(const Key('workspace.open')).first);

      expect(tester.widget<FilledButton>(find.byKey(const Key('scan.start'))).onPressed, isNull);
      expect(find.byTooltip('Add inputs to scan.'), findsOneWidget);
    });
  });

  group('extraction', () {
    VoidCallback? extractPressed(WidgetTester tester) =>
        tester.widget<OutlinedButton>(find.byKey(const Key('extract.start'))).onPressed;

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final locale in const [Locale('en'), Locale('de')]) {
        testWidgets('renders the extraction state in ${themeMode.name} / ${locale.languageCode}', (tester) async {
          scanRepo.summary = FakeScanRepo.scannedSummary();
          extractionRepo.summary = FakeExtractionRepo.doneSummary;
          await pumpDashboard(tester, themeMode: themeMode, locale: locale);
          await openAcme(tester);

          final de = locale.languageCode == 'de';
          expect(find.byKey(const Key('overview.extraction')), findsOneWidget);
          expect(
            find.text(
              de ? '1.203 von 1.203 eindeutigen Archiven entpackt' : '1,203 of 1,203 unique archives extracted',
            ),
            findsOneWidget,
          );
          expect(find.text(de ? '912.405 Dateien · 3 GB' : '912,405 files · 3 GB'), findsOneWidget);
          expect(find.textContaining(de ? '2 Einträge wurden übersprungen' : '2 entries were skipped'), findsOneWidget);
          expect(find.text(FakeExtractionRepo.directory), findsOneWidget);
          expect(extractPressed(tester), isNull);
          expect(find.byTooltip(de ? 'Alle Archive sind entpackt.' : 'All archives are extracted.'), findsOneWidget);
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('before the first scan, Extract is disabled with a reason', (tester) async {
      extractionRepo.summary = const ExtractionSummaryEntity(directory: FakeExtractionRepo.directory);
      await pumpDashboard(tester);
      await openAcme(tester);

      expect(extractPressed(tester), isNull);
      expect(find.byTooltip('Scan the inputs before extracting.'), findsOneWidget);
      expect(find.byKey(const Key('overview.extraction')), findsNothing);
    });

    testWidgets('after a scan, the card explains extraction and Extract is enabled', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);

      expect(find.textContaining('Extract the archives to look inside them'), findsOneWidget);
      expect(extractPressed(tester), isNotNull);
    });

    testWidgets('a running extraction shows progress, blocks Scan and can be cancelled', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      extractionRepo.release = Completer<void>();
      await pumpDashboard(tester);
      await openAcme(tester);

      await tester.tap(find.byKey(const Key('extract.start')));
      await tester.pump();

      expect(find.byKey(const Key('extractionJob')), findsOneWidget);
      expect(find.textContaining('2 / 8 archives · 1,500 files · 3 MB'), findsOneWidget);
      expect(find.text('/data/app.ear!/lib/core.jar'), findsOneWidget);
      expect(find.byKey(const Key('overview.extraction')), findsNothing);
      expect(extractPressed(tester), isNull);
      expect(tester.widget<FilledButton>(find.byKey(const Key('scan.start'))).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('workspace.addInputs'))).onPressed, isNull);

      await tester.tap(find.byKey(const Key('extractionJob.cancel')));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('extractionJob')), findsNothing);
      expect(find.text('The extraction was cancelled. Archives extracted so far are kept.'), findsOneWidget);
    });

    testWidgets('a finished extraction updates the card', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);

      await tapAndSettle(tester, find.byKey(const Key('extract.start')));

      expect(extractionRepo.calls, contains('extract'));
      expect(find.text('1,203 of 1,203 unique archives extracted'), findsOneWidget);
      expect(extractPressed(tester), isNull);
    });

    testWidgets('a failing extraction is shown as a SnackBar', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);

      extractionRepo.failNext = const StorageFull();
      await tapAndSettle(tester, find.byKey(const Key('extract.start')));

      expect(find.text('There is not enough free disk space.'), findsOneWidget);
    });

    testWidgets('the extraction card fits a narrow window', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      extractionRepo.summary = FakeExtractionRepo.doneSummary;
      await pumpDashboard(tester, size: const Size(640, 480));
      await openAcme(tester);
      await tester.drag(find.byKey(const Key('overview.scroll')), const Offset(0, -2000));
      await tester.pumpAndSettle();
      await tester.expectOverlayPortalsOwnSemanticsNodes();
      expect(tester.takeException(), isNull);
    });
  });

  group('decompilation (F4.3)', () {
    VoidCallback? decompilePressed(WidgetTester tester) =>
        tester.widget<OutlinedButton>(find.byKey(const Key('decompile.start'))).onPressed;

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final locale in const [Locale('en'), Locale('de')]) {
        testWidgets('renders the decompilation state in ${themeMode.name} / ${locale.languageCode}', (tester) async {
          scanRepo.summary = FakeScanRepo.scannedSummary();
          decompilationRepo.summary = FakeDecompilationRepo.doneSummary;
          await pumpDashboard(tester, themeMode: themeMode, locale: locale);
          await openAcme(tester);

          final de = locale.languageCode == 'de';
          await tester.ensureVisible(find.byKey(const Key('overview.decompilation')));
          expect(find.byKey(const Key('overview.decompilation')), findsOneWidget);
          expect(find.textContaining(de ? '4 von 4' : '4 of 4'), findsOneWidget);
          expect(decompilePressed(tester), isNull);
          expect(
            find.byTooltip(de ? 'Alle Archive sind dekompiliert.' : 'All archives are decompiled.'),
            findsOneWidget,
          );
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('before the first scan, Decompile is disabled with a reason', (tester) async {
      await pumpDashboard(tester);
      await openAcme(tester);
      expect(decompilePressed(tester), isNull);
      expect(find.byTooltip('Scan the inputs before decompiling.'), findsOneWidget);
      expect(find.byKey(const Key('overview.decompilation')), findsNothing);
    });

    testWidgets('after a scan, the card explains decompilation and Decompile is enabled', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      expect(find.textContaining('Classes are decompiled when you open them'), findsOneWidget);
      expect(decompilePressed(tester), isNotNull);
    });

    testWidgets('a running decompilation shows progress, blocks Scan and Extract, and can be cancelled', (
      tester,
    ) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      decompilationRepo.release = Completer<void>();
      await pumpDashboard(tester);
      await openAcme(tester);

      await tester.tap(find.byKey(const Key('decompile.start')));
      await tester.pump();

      expect(find.byKey(const Key('decompileJob')), findsOneWidget);
      expect(find.textContaining('120 / 480 classes · 1 / 4 archives · 1 failed'), findsOneWidget);
      expect(find.byKey(const Key('overview.decompilation')), findsNothing);
      expect(decompilePressed(tester), isNull);
      expect(tester.widget<FilledButton>(find.byKey(const Key('scan.start'))).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('extract.start'))).onPressed, isNull);

      await tester.tap(find.byKey(const Key('decompileJob.cancel')));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('decompileJob')), findsNothing);
      expect(find.text('The decompilation was cancelled. Classes decompiled so far are kept.'), findsOneWidget);
    });

    testWidgets('a finished decompilation updates the card', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);

      await tapAndSettle(tester, find.byKey(const Key('decompile.start')));

      expect(decompilationRepo.calls, contains('batch:all'));
      expect(find.text('4 of 4 archives completely decompiled'), findsOneWidget);
      expect(find.textContaining('300 classes cached · 3 via CFR'), findsOneWidget);
      expect(find.textContaining('2 classes could not be decompiled'), findsOneWidget);
    });

    testWidgets('missing Java is shown as a SnackBar', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);

      decompilationRepo.failure = const JavaNotFound();
      await tapAndSettle(tester, find.byKey(const Key('decompile.start')));
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('the decompilation card fits a narrow window', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      decompilationRepo.summary = FakeDecompilationRepo.doneSummary;
      await pumpDashboard(tester, size: const Size(640, 480));
      await openAcme(tester);
      await tester.drag(find.byKey(const Key('overview.scroll')), const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.expectOverlayPortalsOwnSemanticsNodes();
      expect(tester.takeException(), isNull);
    });
  });

  group('cross-reference index (F6)', () {
    VoidCallback? indexPressed(WidgetTester tester) =>
        tester.widget<OutlinedButton>(find.byKey(const Key('xref.start'))).onPressed;

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      for (final locale in const [Locale('en'), Locale('de')]) {
        testWidgets('renders the index state in ${themeMode.name} / ${locale.languageCode}', (tester) async {
          scanRepo.summary = FakeScanRepo.scannedSummary();
          xrefRepo = FakeXrefRepo.indexed();
          await pumpDashboard(tester, themeMode: themeMode, locale: locale);
          await openAcme(tester);

          final de = locale.languageCode == 'de';
          await tester.ensureVisible(find.byKey(const Key('overview.xref')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('overview.xref')), findsOneWidget);
          expect(indexPressed(tester), isNull);
          expect(find.byTooltip(de ? 'Alle Archive sind indiziert.' : 'Every archive is indexed.'), findsOneWidget);
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('before the first scan, Index is disabled with a reason', (tester) async {
      await pumpDashboard(tester);
      await openAcme(tester);
      expect(indexPressed(tester), isNull);
      expect(find.byTooltip('Scan the inputs first.'), findsOneWidget);
      expect(find.byKey(const Key('overview.xref')), findsNothing);
    });

    testWidgets('after a scan, the card explains the index and Index is enabled', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      await tester.ensureVisible(find.byKey(const Key('overview.xref')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Not built yet.'), findsOneWidget);
      expect(indexPressed(tester), isNotNull);
    });

    testWidgets('a running index shows progress, blocks the other jobs and can be cancelled', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      xrefRepo.release = Completer<void>();
      await pumpDashboard(tester);
      await openAcme(tester);

      await tester.tap(find.byKey(const Key('xref.start')));
      await tester.pump();

      expect(find.byKey(const Key('xrefJob')), findsOneWidget);
      expect(find.text('/data/app.ear!/web.war'), findsOneWidget);
      expect(find.byKey(const Key('overview.xref')), findsNothing);
      expect(indexPressed(tester), isNull);
      expect(tester.widget<FilledButton>(find.byKey(const Key('scan.start'))).onPressed, isNull);

      await tester.tap(find.byKey(const Key('xrefJob.cancel')));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('xrefJob')), findsNothing);
      expect(find.text('Indexing was cancelled. Archives indexed so far are kept.'), findsOneWidget);
    });

    testWidgets('a finished index updates the card', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);

      await tapAndSettle(tester, find.byKey(const Key('xref.start')));
      expect(find.text('5 of 5 archives indexed'), findsOneWidget);

      // The top bar has no Dependencies tab: dependencies live in the archive detail.
      expect(find.byKey(const Key('dashboard.tab.dependencies')), findsNothing);
    });

    testWidgets('a failing index is shown as a SnackBar', (tester) async {
      scanRepo.summary = FakeScanRepo.scannedSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      xrefRepo.failNext = const StorageFull();
      await tapAndSettle(tester, find.byKey(const Key('xref.start')));
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('navigation history', () {
    bool enabled(WidgetTester tester, String key) =>
        tester
            .widget<IconButton>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(IconButton)))
            .onPressed !=
        null;

    Future<void> mouseButton(WidgetTester tester, int button) async {
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse, buttons: button);
      await gesture.down(tester.getCenter(find.byKey(const Key('dashboard.page.overview'), skipOffstage: false).first));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    bool tabSelected(WidgetTester tester, int entryIndex) {
      final tab = find.ancestor(of: find.byKey(Key('classView.tab.$entryIndex')), matching: find.byType(Semantics));
      return tester.widget<Semantics>(tab.first).properties.selected ?? false;
    }

    testWidgets('tabs: back / forward via buttons, Alt+arrows and mouse buttons 4 / 5', (tester) async {
      await pumpDashboard(tester);
      expect(enabled(tester, 'dashboard.back'), isFalse);
      expect(enabled(tester, 'dashboard.forward'), isFalse);

      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.findings')));
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.archives')));
      expect(enabled(tester, 'dashboard.back'), isTrue);

      await tapAndSettle(tester, find.byKey(const Key('dashboard.back')));
      expect(isPageVisible(tester, DashboardTab.findings), isTrue);
      expect(enabled(tester, 'dashboard.forward'), isTrue);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(isPageVisible(tester, DashboardTab.overview), isTrue);
      expect(enabled(tester, 'dashboard.back'), isFalse);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(isPageVisible(tester, DashboardTab.findings), isTrue);

      await mouseButton(tester, kForwardMouseButton);
      expect(isPageVisible(tester, DashboardTab.archives), isTrue);
      await mouseButton(tester, kBackMouseButton);
      await mouseButton(tester, kBackMouseButton);
      expect(isPageVisible(tester, DashboardTab.overview), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('archives drill-down: classes, sub-tabs and archive tabs are restored', (tester) async {
      scanRepo.summary = ScanSummaryEntity(
        lastScanAt: FakeScanRepo.scannedAt,
        archiveCount: 4,
        uniqueArchiveCount: 3,
        classCount: 4,
        largestArchives: const [
          ArchiveSummaryEntity(
            sha256: FakeInspectionRepo.coreSha,
            kind: 'jar',
            size: 3000,
            classCount: 3,
            path: FakeInspectionRepo.corePath,
            locationCount: 2,
          ),
        ],
      );
      await pumpDashboard(tester);
      await openAcme(tester);

      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
      expect(tabSelected(tester, 3), isTrue);

      // Another class of the archive (tree, tab strip or a link) and another sub-tab are navigations.
      await tapAndSettle(tester, find.byKey(const Key('classView.tree.e:4')));
      await tapAndSettle(tester, find.byKey(const Key('classView.sub.source')));
      expect(tabSelected(tester, 4), isTrue);
      expect(find.byKey(const Key('source.text')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('dashboard.back')));
      expect(tabSelected(tester, 4), isTrue);
      expect(find.byKey(const Key('classView.outline')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const Key('dashboard.back')));
      expect(tabSelected(tester, 3), isTrue);
      expect(find.byKey(const Key('classView.tab.4')), findsOneWidget); // stays open
      expect(find.byKey(const Key('classView.outline')), findsOneWidget);

      await mouseButton(tester, kForwardMouseButton);
      await mouseButton(tester, kForwardMouseButton);
      expect(tabSelected(tester, 4), isTrue);
      expect(find.byKey(const Key('source.text')), findsOneWidget);

      // Back to the archive detail on the Classes tab, then its Overview tab, then the dashboard overview.
      await mouseButton(tester, kBackMouseButton);
      await mouseButton(tester, kBackMouseButton);
      await mouseButton(tester, kBackMouseButton);
      expect(find.byType(ClassView), findsNothing);
      expect(find.byKey(const Key('archive.classes.list')), findsOneWidget);
      await mouseButton(tester, kBackMouseButton);
      expect(find.byKey(const Key('archive.packages.card.com.acme.billing')), findsOneWidget); // detail Overview tab
      await mouseButton(tester, kBackMouseButton);
      expect(isPageVisible(tester, DashboardTab.overview), isTrue);

      // Forward three times: the class view is rebuilt with its first class.
      await mouseButton(tester, kForwardMouseButton);
      await mouseButton(tester, kForwardMouseButton);
      await mouseButton(tester, kForwardMouseButton);
      expect(tabSelected(tester, 3), isTrue);
      expect(find.byKey(const Key('classView.tab.4')), findsNothing);

      // A new navigation drops the forward entries.
      await tapAndSettle(tester, find.byKey(const Key('breadcrumb.2'))); // the jar's detail
      expect(enabled(tester, 'dashboard.forward'), isFalse);
      expect(find.byKey(const Key('archive.classes.list')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('archives list: the breadcrumb root and a click on the selected Archives tab', (tester) async {
      scanRepo.summary = ScanSummaryEntity(
        lastScanAt: FakeScanRepo.scannedAt,
        archiveCount: 4,
        uniqueArchiveCount: 3,
        classCount: 4,
        largestArchives: const [
          ArchiveSummaryEntity(
            sha256: FakeInspectionRepo.coreSha,
            kind: 'jar',
            size: 3000,
            classCount: 3,
            path: FakeInspectionRepo.corePath,
            locationCount: 2,
          ),
        ],
      );
      await pumpDashboard(tester);
      await openAcme(tester);

      Future<void> openClass() async {
        await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
        await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
        await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
        await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
        expect(find.byType(ClassView), findsOneWidget);
      }

      // "All archives" opens the list; back returns to the class.
      await openClass();
      await tapAndSettle(tester, find.byKey(const Key('breadcrumb.root')));
      expect(find.byKey(const Key('archives.list')), findsOneWidget);
      await mouseButton(tester, kBackMouseButton);
      expect(find.byType(ClassView), findsOneWidget);

      // Clicking the already selected Archives tab does the same.
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.archives')));
      expect(find.byKey(const Key('archives.list')), findsOneWidget);
      await mouseButton(tester, kBackMouseButton);
      expect(find.byType(ClassView), findsOneWidget);

      // On the list itself it changes nothing (no extra history entry).
      await tapAndSettle(tester, find.byKey(const Key('breadcrumb.root')));
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.archives')));
      await mouseButton(tester, kBackMouseButton);
      expect(find.byType(ClassView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('source: a jump to a declaration is a navigation; back returns to the use', (tester) async {
      scanRepo.summary = ScanSummaryEntity(
        lastScanAt: FakeScanRepo.scannedAt,
        archiveCount: 4,
        uniqueArchiveCount: 3,
        classCount: 4,
        largestArchives: const [
          ArchiveSummaryEntity(
            sha256: FakeInspectionRepo.coreSha,
            kind: 'jar',
            size: 3000,
            classCount: 3,
            path: FakeInspectionRepo.corePath,
            locationCount: 2,
          ),
        ],
      );
      decompilationRepo.source = DecompiledSourceEntity(
        entryName: 'com/acme/billing/InvoiceService.class',
        engine: DecompilerEngine.vineflower,
        source: [
          'package com.acme.billing;',
          'public class InvoiceService {',
          '   private Invoice finalize(long id) {',
          '      return null;',
          '   }',
          for (var i = 0; i < 300; i++) '   // filler $i',
          '   void run() {',
          '      this.finalize(1L);',
          '   }',
          '}',
        ].join('\n'),
        decompiledAt: DateTime.utc(2026, 12, 3),
      );
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
      await tapAndSettle(tester, find.byKey(const Key('classView.sub.source')));

      ScrollController controller() =>
          tester.widget<SingleChildScrollView>(find.byKey(const Key('source.scroll'))).controller!;
      controller().jumpTo(controller().position.maxScrollExtent);
      await tester.pumpAndSettle();
      final bottom = controller().offset;
      expect(bottom, greaterThan(1000));

      final call = (tester.widget<Text>(find.byKey(const Key('source.text'))).textSpan! as TextSpan).children!
          .cast<TextSpan>()
          .where((s) => s.text == 'finalize' && s.recognizer != null)
          .last;
      (call.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
      await tester.pumpAndSettle();
      expect(controller().offset, lessThan(100));
      expect(enabled(tester, 'dashboard.back'), isTrue);

      // Back: the use again (scrolled to and flashed); forward: the declaration.
      controller().jumpTo(500); // wherever the user scrolled meanwhile
      await mouseButton(tester, kBackMouseButton);
      expect(controller().offset, greaterThan(bottom - 400));
      expect(find.byKey(const Key('source.text')), findsOneWidget);
      await mouseButton(tester, kForwardMouseButton);
      expect(controller().offset, lessThan(100));
      expect(tester.takeException(), isNull);
    });

    testWidgets('an info-panel member opens its declaration as a navigation; back / forward flash it again', (
      tester,
    ) async {
      scanRepo.summary = ScanSummaryEntity(
        lastScanAt: FakeScanRepo.scannedAt,
        archiveCount: 4,
        uniqueArchiveCount: 3,
        classCount: 4,
        largestArchives: const [
          ArchiveSummaryEntity(
            sha256: FakeInspectionRepo.coreSha,
            kind: 'jar',
            size: 3000,
            classCount: 3,
            path: FakeInspectionRepo.corePath,
            locationCount: 2,
          ),
        ],
      );
      decompilationRepo.source = DecompiledSourceEntity(
        entryName: 'com/acme/billing/InvoiceService.class',
        engine: DecompilerEngine.vineflower,
        source: [
          'package com.acme.billing;',
          'public class InvoiceService {',
          '   public InvoiceService(InvoiceRepository repository) {',
          '   }',
          for (var i = 0; i < 300; i++) '   // filler $i',
          '   public Invoice finalize(long id) {',
          '      return null;',
          '   }',
          '}',
        ].join('\n'),
        decompiledAt: DateTime.utc(2026, 12, 16),
      );
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
      expect(find.byKey(const Key('classView.outline')), findsOneWidget);

      ScrollController controller() =>
          tester.widget<SingleChildScrollView>(find.byKey(const Key('source.scroll'))).controller!;
      await tapAndSettle(tester, find.byKey(const Key(r'classView.member.finalize(J)Lcom/acme/billing/Invoice;')));
      expect(controller().offset, greaterThan(1000));
      // Already on the Source tab: finding the constructor is a step of its own.
      await tapAndSettle(
        tester,
        find.byKey(const Key(r'classView.member.<init>(Lcom/acme/billing/InvoiceRepository;)V')),
      );
      expect(controller().offset, lessThan(100));

      await mouseButton(tester, kBackMouseButton);
      expect(controller().offset, greaterThan(1000));
      await mouseButton(tester, kBackMouseButton);
      expect(find.byKey(const Key('classView.outline')), findsOneWidget);
      await mouseButton(tester, kForwardMouseButton);
      expect(controller().offset, greaterThan(1000));
      await mouseButton(tester, kForwardMouseButton);
      expect(controller().offset, lessThan(100));
      expect(tester.takeException(), isNull);
    });

    for (final (tab, scrollKey) in const [('source', 'source.scroll'), ('bytecode', 'bytecode.scroll')]) {
      testWidgets('$tab: Ctrl+G jumps to a line as a navigation; back returns to where the view was', (tester) async {
        final lines = [for (var i = 1; i <= 400; i++) '   // line $i'].join('\n');
        decompilationRepo.source = DecompiledSourceEntity(
          entryName: 'com/acme/billing/InvoiceService.class',
          engine: DecompilerEngine.vineflower,
          source: lines,
          decompiledAt: DateTime.utc(2026, 12, 4),
        );
        bytecodeRepo.output = lines;
        scanRepo.summary = ScanSummaryEntity(
          lastScanAt: FakeScanRepo.scannedAt,
          archiveCount: 4,
          uniqueArchiveCount: 3,
          classCount: 4,
          largestArchives: const [
            ArchiveSummaryEntity(
              sha256: FakeInspectionRepo.coreSha,
              kind: 'jar',
              size: 3000,
              classCount: 3,
              path: FakeInspectionRepo.corePath,
              locationCount: 2,
            ),
          ],
        );
        await pumpDashboard(tester);
        await openAcme(tester);
        await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
        await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
        await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
        await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
        await tapAndSettle(tester, find.byKey(Key('classView.sub.$tab')));
        // Both code tabs name their shortcuts.
        expect(find.byTooltip('Find: Ctrl+F · Go to line: Ctrl+G'), findsNWidgets(2));
        await tester.expectOverlayPortalsOwnSemanticsNodes();

        ScrollController controller() => tester.widget<SingleChildScrollView>(find.byKey(Key(scrollKey))).controller!;
        final textKey = Key(tab == 'source' ? 'source.text' : 'bytecode.text');
        // The code takes focus on click, so Ctrl+G reaches it.
        await tester.tapAt(tester.getTopLeft(find.byKey(textKey)) + const Offset(20, 10));
        await tester.pumpAndSettle();
        expect(controller().offset, 0);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('codeView.goToLine.field')), '300');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('codeView.reveal')), findsOneWidget);
        await tester.pumpAndSettle();
        final jumped = controller().offset;
        expect(jumped, greaterThan(1000));
        expect(enabled(tester, 'dashboard.back'), isTrue);

        // Back: the line the view was at (the top); forward: line 300 again, flashed.
        await mouseButton(tester, kBackMouseButton);
        expect(controller().offset, lessThan(100));
        expect(find.byKey(textKey), findsOneWidget);
        await mouseButton(tester, kForwardMouseButton);
        expect(controller().offset, closeTo(jumped, 1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('stepping through the uses of a member is a navigation; back returns to the previous use', (
      tester,
    ) async {
      xrefRepo = FakeXrefRepo.indexed()
        ..indexedArchives.add(FakeInspectionRepo.coreSha)
        ..memberUsageList = const [
          ClassUsageEntity(
            archiveSha256: FakeInspectionRepo.coreSha,
            archivePath: FakeInspectionRepo.corePath,
            entryName: 'com/acme/billing/Invoice.class',
            className: 'com/acme/billing/Invoice',
            useCount: 3,
          ),
        ];
      scanRepo.summary = ScanSummaryEntity(
        lastScanAt: FakeScanRepo.scannedAt,
        archiveCount: 4,
        uniqueArchiveCount: 3,
        classCount: 4,
        largestArchives: const [
          ArchiveSummaryEntity(
            sha256: FakeInspectionRepo.coreSha,
            kind: 'jar',
            size: 3000,
            classCount: 3,
            path: FakeInspectionRepo.corePath,
            locationCount: 2,
          ),
        ],
      );
      decompilationRepo.source = DecompiledSourceEntity(
        entryName: 'com/acme/billing/Invoice.class',
        engine: DecompilerEngine.vineflower,
        source: [
          'package com.acme.billing;',
          'class Invoice {',
          '   void a(InvoiceService s) { s.finalize(1L); }',
          '   void b(InvoiceService s) { s.finalize(2L); }',
          '   void c(InvoiceService s) { s.finalize(3L); }',
          '}',
        ].join('\n'),
        decompiledAt: DateTime.utc(2026, 12, 3),
      );
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
      await tapAndSettle(tester, find.byKey(const Key('classView.sub.usages')));
      await tapAndSettle(tester, find.byKey(const Key('usages.target')));
      await tapAndSettle(tester, find.byKey(const Key('usages.target.4')).last);
      // Not ensureVisible: it would page the class view's TabBarView.
      await tester.tap(find.byKey(const Key('dependencyView.list')), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byKey(const Key('usages.usedBy.0.expand')));
      await tapAndSettle(tester, find.byKey(const Key('usages.usedBy.0.site.0')));

      String label() => tester.widget<Text>(find.byKey(const Key('source.uses.label'))).data!;
      expect(label(), 'Use 1 of 3 · finalize');
      await tapAndSettle(tester, find.byKey(const Key('source.uses.next')));
      await tapAndSettle(tester, find.byKey(const Key('source.uses.next')));
      expect(label(), 'Use 3 of 3 · finalize');

      await mouseButton(tester, kBackMouseButton);
      expect(label(), 'Use 2 of 3 · finalize');
      await mouseButton(tester, kBackMouseButton);
      expect(label(), 'Use 1 of 3 · finalize');
      await mouseButton(tester, kForwardMouseButton);
      expect(label(), 'Use 2 of 3 · finalize');
      expect(tester.takeException(), isNull);
    });

    ScanSummaryEntity coreSummary() => ScanSummaryEntity(
      lastScanAt: FakeScanRepo.scannedAt,
      archiveCount: 4,
      uniqueArchiveCount: 3,
      classCount: 4,
      largestArchives: const [
        ArchiveSummaryEntity(
          sha256: FakeInspectionRepo.coreSha,
          kind: 'jar',
          size: 3000,
          classCount: 3,
          path: FakeInspectionRepo.corePath,
          locationCount: 2,
        ),
      ],
    );

    Future<void> back(WidgetTester tester) => tapAndSettle(tester, find.byKey(const Key('dashboard.back')));

    Future<void> forward(WidgetTester tester) => tapAndSettle(tester, find.byKey(const Key('dashboard.forward')));

    testWidgets('archive detail: sub-tabs and an opened package are navigations', (tester) async {
      scanRepo.summary = coreSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));

      // A package of the overview card: the Classes tab with the package expanded.
      await tapAndSettle(tester, find.byKey(const Key('archive.packages.card.com.acme.billing')));
      expect(find.byKey(const Key('archive.classes.e:3')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.files')));
      expect(find.byKey(const Key('archive.files.list')), findsOneWidget);

      await back(tester);
      expect(find.byKey(const Key('archive.classes.e:3')), findsOneWidget); // package revealed again
      await back(tester);
      expect(find.byKey(const Key('archive.packages.card.com.acme.billing')), findsOneWidget);
      await back(tester);
      expect(isPageVisible(tester, DashboardTab.overview), isTrue);

      await forward(tester);
      await forward(tester);
      await forward(tester);
      expect(find.byKey(const Key('archive.files.list')), findsOneWidget);
      expect(enabled(tester, 'dashboard.forward'), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('archives list: filters and sort are navigations, a run of typing is one; nested / flat is not', (
      tester,
    ) async {
      scanRepo.summary = coreSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.archives')));

      String filterText() => tester.widget<TextField>(find.byKey(const Key('archives.filter'))).controller!.text;
      bool flat() => tester.widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>)).selected.single == false;

      await tester.enterText(find.byKey(const Key('archives.filter')), 'co');
      await tester.enterText(find.byKey(const Key('archives.filter')), 'core');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byKey(const Key('archives.mode.flat')));
      await tapAndSettle(tester, find.byKey(const Key('archives.sort.classes')));
      expect(flat(), isTrue);

      // Opening an archive and coming back keeps the list as it was.
      await tapAndSettle(tester, find.byKey(const Key('archives.row.3')));
      expect(find.byKey(const Key('archive.tab.overview')), findsOneWidget);
      await back(tester);
      expect(filterText(), 'core');
      expect(flat(), isTrue);

      await back(tester); // before sorting
      expect(flat(), isTrue);
      expect(filterText(), 'core'); // the flat mode was no entry of its own
      await back(tester); // before typing: both keystrokes are one entry; the mode stays flat
      expect(filterText(), '');
      expect(flat(), isTrue);
      await back(tester);
      expect(isPageVisible(tester, DashboardTab.overview), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('entry view: hex / text is a navigation', (tester) async {
      scanRepo.summary = coreSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.files')));
      await tapAndSettle(tester, find.byKey(const Key('archive.files.d:META-INF/')));
      await tapAndSettle(tester, find.byKey(const Key('archive.files.e:1')));
      expect(find.byKey(const Key('entry.textView')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('entry.hex')));
      expect(find.byKey(const Key('entry.textView')), findsNothing);
      await back(tester);
      expect(find.byKey(const Key('entry.textView')), findsOneWidget);
      await forward(tester);
      expect(find.byKey(const Key('entry.textView')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('class view: closing a class tab is a navigation', (tester) async {
      scanRepo.summary = coreSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
      await tapAndSettle(tester, find.byKey(const Key('classView.tree.e:4')));

      await tapAndSettle(tester, find.byKey(const Key('classView.close.4')));
      expect(find.byKey(const Key('classView.tab.4')), findsNothing);
      await back(tester);
      expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);
      expect(tabSelected(tester, 4), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('findings: filters and the selected finding are navigations', (tester) async {
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('scan.start')));
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.findings')));

      bool chipSelected(String key) => tester.widget<ChoiceChip>(find.byKey(Key(key))).selected;
      bool rowShown(int id) => find.byKey(Key('findings.row.$id')).evaluate().isNotEmpty;

      await tapAndSettle(tester, find.byKey(const Key('findings.row.4')));
      expect(find.byKey(const Key('findings.detail.hint')), findsNothing);
      await tapAndSettle(tester, find.byKey(const Key('findings.severity.error')));
      expect(chipSelected('findings.severity.error'), isTrue);

      await back(tester);
      expect(chipSelected('findings.severity.all'), isTrue);
      expect(rowShown(4), isTrue);
      expect(find.byKey(const Key('findings.detail.hint')), findsNothing);
      await back(tester);
      expect(find.byKey(const Key('findings.detail.hint')), findsOneWidget); // nothing selected
      await forward(tester);
      await forward(tester);
      expect(chipSelected('findings.severity.error'), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dependency views: Graph / List is no navigation and back / forward keep it', (tester) async {
      xrefRepo = FakeXrefRepo.indexed()..indexedArchives.add(FakeInspectionRepo.coreSha);
      scanRepo.summary = coreSummary();
      await pumpDashboard(tester);
      await openAcme(tester);
      await tapAndSettle(tester, find.byKey(const Key('largestArchives.${FakeInspectionRepo.coreSha}')));
      await tapAndSettle(tester, find.byKey(const Key('archive.tab.classes')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
      await tapAndSettle(tester, find.byKey(const Key('archive.classes.e:3')));
      await tapAndSettle(tester, find.byKey(const Key('classView.sub.usages')));

      bool graph() =>
          tester
              .widget<SegmentedButton<DependencyViewMode>>(find.byType(SegmentedButton<DependencyViewMode>))
              .selected
              .single ==
          DependencyViewMode.graph;

      expect(graph(), isTrue);
      // Not ensureVisible: it would page the class view's TabBarView.
      await tester.tap(find.byKey(const Key('dependencyView.list')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(graph(), isFalse);

      // Back returns to the step before (the Outline sub-tab), forward to Usages: the mode stays List.
      await back(tester);
      expect(find.byKey(const Key('classView.outline')), findsOneWidget);
      await forward(tester);
      expect(graph(), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('switching the workspace clears the history', (tester) async {
      await pumpDashboard(tester);
      await tapAndSettle(tester, find.byKey(const Key('dashboard.tab.findings')));
      expect(enabled(tester, 'dashboard.back'), isTrue);
      await openAcme(tester);
      expect(enabled(tester, 'dashboard.back'), isFalse);
    });
  });
}
