import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/presentation/archives/class_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/entry_view.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_screen.dart';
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
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.members')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'InvoiceService.tot');
    await tester.tap(find.byKey(const Key('searchEverywhere.hit.0')));
    await tester.pumpAndSettle();
    expect(find.byType(ClassView), findsOneWidget);

    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.archives')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'billing');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(ClassView), findsNothing);
    expect(find.byKey(const Key('archive.find')), findsOneWidget);
  });

  testWidgets('the Text tab finds text in file contents and opens the file at the line', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.text')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchEverywhere.hint')), findsOneWidget);
    expect(find.byKey(const Key('searchEverywhere.pin')), findsOneWidget);

    await type(tester, const Key('searchEverywhere.field'), 'billing');
    expect(find.byKey(const Key('searchEverywhere.textHit.0')), findsOneWidget);
    expect(find.byKey(const Key('searchEverywhere.textStatus')), findsOneWidget);
    expect(find.textContaining('constants only'), findsWidgets);
    await tester.expectOverlayPortalsOwnSemanticsNodes(within: find.byType(SearchEverywhereDialog));

    await tester.tap(find.text('index.html:1'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsNothing);
    expect(find.byType(EntryView), findsOneWidget);
  });

  testWidgets('the Text tab: options, an invalid regex, a class hit opens the class view', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.text')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchEverywhere.text.regex')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'jdbc(');
    expect(find.text('Invalid regular expression'), findsOneWidget);

    await type(tester, const Key('searchEverywhere.field'), r'jdbc:\w+');
    expect(find.byKey(const Key('searchEverywhere.textHit.0')), findsOneWidget);
    expect(find.byKey(const Key('searchEverywhere.textHit.1')), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(ClassView), findsOneWidget);
  });

  testWidgets('Text results can be pinned: line rows, status, find bar, opening keeps the panel', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.text')));
    await tester.pumpAndSettle();
    // An invalid regex can't be pinned.
    await tester.tap(find.byKey(const Key('searchEverywhere.text.regex')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'bill(');
    expect(tester.widget<TextButton>(find.byKey(const Key('searchEverywhere.pin'))).onPressed, isNull);
    await tester.tap(find.byKey(const Key('searchEverywhere.text.regex')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'billing');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsNothing);
    expect(find.byKey(const Key('searchResults')), findsOneWidget);
    expect(find.byKey(const Key('searchResults.textStatus')), findsOneWidget);
    expect(find.byKey(const Key('searchResults.hit.1')), findsOneWidget);
    expect(find.textContaining('Text'), findsWidgets);
    await tester.expectOverlayPortalsOwnSemanticsNodes();

    // The find bar searches the rows' texts.
    await tester.tap(find.byKey(const Key('searchResults.findButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('searchResults.find.field')), 'index.html');
    await tester.pumpAndSettle();
    final html = find.ancestor(of: find.textContaining('index.html'), matching: find.byType(TextHitRow));
    expect(tester.widget<TextHitRow>(html.first).selected, isTrue);

    await tester.tap(html.first);
    await tester.pumpAndSettle();
    expect(find.byType(EntryView), findsOneWidget);
    expect(find.byKey(const Key('searchResults')), findsOneWidget);

    // The same text search with other options is another tab.
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.text')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchEverywhere.text.case')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'billing');
    await tester.tap(find.byKey(const Key('searchEverywhere.pin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.tab.1')), findsOneWidget);
    expect(find.textContaining('Aa'), findsWidgets);
  });

  testWidgets('the Text tab in German', (tester) async {
    await pumpDashboard(tester, locale: const Locale('de'));
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.text')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'billing');
    expect(find.textContaining('nur Konstanten'), findsWidgets);
  });

  testWidgets('Search in archive from the archive detail limits Search Everywhere to that archive', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await tester.tap(find.byKey(const Key('searchEverywhere.tab.archives')));
    await tester.pumpAndSettle();
    await type(tester, const Key('searchEverywhere.field'), 'web.war');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('archive.find')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsOneWidget);
    expect(find.byKey(const Key('searchEverywhere.nested')), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes(within: find.byType(SearchEverywhereDialog));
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
  });

  TextField field(WidgetTester tester) => tester.widget<TextField>(find.byKey(const Key('searchEverywhere.field')));

  testWidgets('Search Everywhere starts with the latest query; the history menu picks an older one or clears them', (
    tester,
  ) async {
    searchRepo.history = ['InvSer', 'manif'];
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    // The latest query is searched at once and selected, so typing replaces it.
    expect(field(tester).controller!.text, 'InvSer');
    expect(field(tester).controller!.selection, const TextSelection(baseOffset: 0, extentOffset: 6));
    expect(find.byKey(const Key('searchEverywhere.hit.0')), findsOneWidget);

    await tester.tap(find.byKey(const Key('searchEverywhere.history')));
    await tester.pumpAndSettle();
    await tester.expectOverlayPortalsOwnSemanticsNodes(within: find.byType(SearchEverywhereDialog));
    await tester.tap(find.byKey(const Key('searchEverywhere.history.1')));
    await tester.pumpAndSettle();
    expect(field(tester).controller!.text, 'manif');
    expect(find.text('MANIFEST.MF'), findsOneWidget);

    // Closing records the query at the top.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsNothing);
    expect(searchRepo.history, ['manif', 'InvSer']);

    await shortcut(tester, LogicalKeyboardKey.keyN, shift: true);
    expect(field(tester).controller!.text, 'manif');
    // Alt+↓ opens the menu.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('searchEverywhere.history.clear')));
    await tester.pumpAndSettle();
    expect(searchRepo.history, isEmpty);
    expect(find.byKey(const Key('searchEverywhere.history')), findsNothing);
  });

  testWidgets('pinned results stay in a panel below the pages while browsing', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    expect(find.byKey(const Key('searchResults')), findsNothing);
    await type(tester, const Key('searchEverywhere.field'), 'Invoice');
    // Ctrl+Enter pins the results and closes the popup.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(SearchEverywhereDialog), findsNothing);
    expect(find.byKey(const Key('searchResults')), findsOneWidget);
    expect(find.byKey(const Key('pane.search.results.handle')), findsOneWidget);
    // The close button sits in the tab, next to its label.
    expect(
      find.descendant(
        of: find.byKey(const Key('searchResults.tab.0')),
        matching: find.byKey(const Key('searchResults.close.0')),
      ),
      findsOneWidget,
    );
    expect(searchRepo.history, ['Invoice']);
    await tester.expectOverlayPortalsOwnSemanticsNodes();

    // The class opens, the panel stays; another hit opens from it too.
    await tester.tap(find.byKey(const Key('searchResults.hit.0')));
    await tester.pumpAndSettle();
    expect(find.byType(ClassView), findsOneWidget);
    expect(find.byKey(const Key('searchResults')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults')), findsOneWidget);
    final invoiceHits = find.byKey(const Key('searchResults.hit.1'));
    expect(invoiceHits, findsOneWidget);

    // Pinning another search adds a tab and shows it (button in the footer).
    await shortcut(tester, LogicalKeyboardKey.keyN, shift: true);
    await type(tester, const Key('searchEverywhere.field'), 'manif');
    await tester.tap(find.byKey(const Key('searchEverywhere.pin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.tab.1')), findsOneWidget);
    expect(find.byKey(const Key('searchResults.hit.0')), findsOneWidget);
    expect(find.byKey(const Key('searchResults.hit.1')), findsNothing);
    await tester.tap(find.byKey(const Key('searchResults.hit.0')));
    await tester.pumpAndSettle();
    expect(find.byType(EntryView), findsOneWidget);

    // The same search again is not pinned twice: its tab is shown instead.
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await type(tester, const Key('searchEverywhere.field'), 'Invoice');
    await tester.tap(find.byKey(const Key('searchEverywhere.pin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.tab.2')), findsNothing);
    expect(invoiceHits, findsOneWidget);

    // Tabs switch by click; closing the shown tab shows its neighbour, closing the last one hides the panel.
    await tester.tap(find.byKey(const Key('searchResults.tab.1')));
    await tester.pumpAndSettle();
    expect(invoiceHits, findsNothing);
    await tester.tap(find.byKey(const Key('searchResults.close.1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.tab.1')), findsNothing);
    expect(invoiceHits, findsOneWidget);
    await tester.tap(find.byKey(const Key('searchResults.close.0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults')), findsNothing);
  });

  testWidgets('the pinned results have a find bar like the code viewer', (tester) async {
    await pumpDashboard(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, shift: true);
    await type(tester, const Key('searchEverywhere.field'), 'Invoice');
    await tester.tap(find.byKey(const Key('searchEverywhere.pin')));
    await tester.pumpAndSettle();
    final rows = tester.widgetList<SearchHitRow>(find.byType(SearchHitRow)).toList();
    final fileRow = rows.indexWhere((r) => r.hit.kind == NameHitKind.file);
    expect(fileRow, greaterThan(0));

    // The header button opens it; typing selects the first matching row.
    await tester.tap(find.byKey(const Key('searchResults.findButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.find')), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    await tester.enterText(find.byKey(const Key('searchResults.find.field')), 'Service.class');
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    expect(tester.widget<SearchHitRow>(find.byKey(Key('searchResults.hit.$fileRow'))).selected, isTrue);
    expect(tester.widget<SearchHitRow>(find.byKey(const Key('searchResults.hit.0'))).find, isNotNull);

    // Enter steps (wrapping around), Esc closes it.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('searchResults.find.field')), 'nothing like this');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.find.count')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.find')), findsNothing);
    expect(tester.widget<SearchHitRow>(find.byKey(const Key('searchResults.hit.0'))).find, isNull);

    // Ctrl+F opens it again when the list has the focus.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchResults.find')), findsOneWidget);
  });
}
