import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/presentation/archives/class_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/entry_view.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_screen.dart';
import 'package:seclous_jdecompiler/presentation/search/find_in_files_dialog.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';

import '../../helpers/fake_extraction_repo.dart';
import '../../helpers/fake_inspection_repo.dart';
import '../../helpers/fake_path_picker.dart';
import '../../helpers/fake_scan_repo.dart';
import '../../helpers/fake_search_repo.dart';
import '../../helpers/fake_workspace_repo.dart';
import '../../helpers/fake_xref_repo.dart';
import '../../helpers/overlay_semantics.dart';
import '../../helpers/pump_app.dart';

const _wsPath = '/analysis/acme-prod';

void main() {
  late FakePathPicker picker;
  late FakeSearchRepo searchRepo;

  setUp(() {
    picker = FakePathPicker();
    searchRepo = FakeSearchRepo();
  });

  Future<void> pumpDashboard(WidgetTester tester, {Locale locale = const Locale('en'), bool scanned = true}) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final workspace = WorkspaceEntity(
      path: _wsPath,
      name: 'acme-prod',
      createdAt: FakeWorkspaceRepo.createdAt,
      inputs: [FakeWorkspaceRepo.input('/data/app.ear')],
    );
    await tester.pumpScreen(
      const DashboardScreen(),
      overrides: [
        ...await defaultTestOverrides(const {}, null, null, FakeXrefRepo.indexed(), null, searchRepo),
        workspaceRepoProvider.overrideWithValue(FakeWorkspaceRepo(workspaces: {_wsPath: workspace})),
        pathPickerProvider.overrideWithValue(picker),
        scanRepoProvider.overrideWithValue(FakeScanRepo(summary: scanned ? FakeScanRepo.scannedSummary() : null)),
        extractionRepoProvider.overrideWithValue(FakeExtractionRepo()),
        inspectionRepoProvider.overrideWithValue(FakeInspectionRepo()),
      ],
      locale: locale,
    );
    picker.directories.add(_wsPath);
    await tester.tap(find.byKey(const Key('workspace.open')).first);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, Key field, String text) async {
    await tester.enterText(find.byKey(field), text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> shortcut(WidgetTester tester, LogicalKeyboardKey key, {bool shift = false}) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  for (final locale in const [Locale('en'), Locale('de')]) {
    testWidgets('Go to File (Ctrl+Shift+N) opens a text file (${locale.languageCode})', (tester) async {
      await pumpDashboard(tester, locale: locale);
      await shortcut(tester, LogicalKeyboardKey.keyN, shift: true);
      expect(find.byType(SearchEverywhereDialog), findsOneWidget);
      expect(find.byKey(const Key('searchEverywhere.hint')), findsOneWidget);
      await tester.expectOverlayPortalsOwnSemanticsNodes(within: find.byType(SearchEverywhereDialog));

      await type(tester, const Key('searchEverywhere.field'), 'manif');
      expect(find.byKey(const Key('searchEverywhere.hit.0')), findsOneWidget);
      expect(find.byKey(const Key('searchEverywhere.hit.1')), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(SearchEverywhereDialog), findsNothing);
      expect(find.byType(EntryView), findsOneWidget);
    });
  }

  testWidgets('the top-bar search opens Search Everywhere; a class opens in the class view', (tester) async {
    await pumpDashboard(tester);
    await tester.tap(find.byKey(const Key('dashboard.search')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsOneWidget);

    await type(tester, const Key('searchEverywhere.field'), 'InvSer');
    expect(find.byKey(const Key('searchEverywhere.hit.0')), findsOneWidget);
    // Tab cycles to *Classes*, arrows move the selection.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchEverywhere.hit.0')));
    await tester.pumpAndSettle();
    expect(find.byType(ClassView), findsOneWidget);
  });

  testWidgets('a member hit and an archive hit open their targets', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.members')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'InvoiceService.tot');
    await tester.tap(find.byKey(const Key('searchEverywhere.hit.0')));
    await tester.pumpAndSettle();
    expect(find.byType(ClassView), findsOneWidget);

    await shortcut(tester, LogicalKeyboardKey.keyF);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.archives')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'billing');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(ClassView), findsNothing);
    expect(find.byKey(const Key('archive.find')), findsOneWidget);
  });

  testWidgets('Find in Files (Ctrl+Shift+F) lists matches, previews and opens one', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    expect(find.byType(FindInFilesDialog), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes(within: find.byType(FindInFilesDialog));

    await type(tester, const Key('findInFiles.query'), 'acme');
    expect(find.byKey(const Key('findInFiles.row.0')), findsOneWidget);
    expect(find.byKey(const Key('findInFiles.summary')), findsOneWidget);
    expect(find.byKey(const Key('findInFiles.preview')), findsOneWidget);

    await type(tester, const Key('findInFiles.mask'), '*.MF');
    expect(find.byKey(const Key('findInFiles.row.0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('findInFiles.row.0')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(FindInFilesDialog), findsNothing);
    expect(find.byType(EntryView), findsOneWidget);
  });

  testWidgets('Find in Files: an invalid regex and no matches are explained', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('findInFiles.regex')));
    await tester.pumpAndSettle();
    await type(tester, const Key('findInFiles.query'), '(');
    expect(find.byKey(const Key('findInFiles.empty')), findsOneWidget);
    await type(tester, const Key('findInFiles.query'), 'nothing-here');
    expect(find.byKey(const Key('findInFiles.empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('findInFiles.close')));
    await tester.pumpAndSettle();
    expect(find.byType(FindInFilesDialog), findsNothing);
  });

  testWidgets('Find in archive from the archive detail searches that archive', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.archives')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'web.war');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('archive.find')));
    await tester.pumpAndSettle();
    expect(find.byType(FindInFilesDialog), findsOneWidget);
    expect(find.byKey(const Key('findInFiles.nested')), findsOneWidget);
    await type(tester, const Key('findInFiles.query'), 'acme');
    expect(find.byKey(const Key('findInFiles.row.6')), findsOneWidget);
    await tester.tap(find.byKey(const Key('findInFiles.nested')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('findInFiles.row.2')), findsOneWidget);
    expect(find.byKey(const Key('findInFiles.row.3')), findsNothing);
    await tester.expectOverlayPortalsOwnSemanticsNodes(within: find.byType(FindInFilesDialog));
  });

  testWidgets('double Shift opens Search Everywhere; without a scan the search stays closed', (tester) async {
    await pumpDashboard(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsNothing);
  });

  testWidgets('without a scan the shortcuts do nothing', (tester) async {
    await pumpDashboard(tester, scanned: false);
    await shortcut(tester, LogicalKeyboardKey.keyN, shift: true);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    expect(find.byType(SearchEverywhereDialog), findsNothing);
    expect(find.byType(FindInFilesDialog), findsNothing);
  });
}
