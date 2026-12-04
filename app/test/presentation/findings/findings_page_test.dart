import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/findings/findings_page.dart';

import '../../helpers/fake_findings_repo.dart';
import '../../helpers/fake_scan_repo.dart';
import '../../helpers/fake_workspace_repo.dart';
import '../../helpers/overlay_semantics.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeFindingsRepo findings;
  late List<String> opened;

  setUp(() {
    findings = FakeFindingsRepo();
    opened = [];
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
    Locale locale = const Locale('en'),
    Size size = const Size(1400, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const path = '/analysis/acme-prod';
    await tester.pumpScreen(
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: FindingsPage(
            onOpenArchive: (sha256, path) => opened.add('archive $sha256 $path'),
            onOpenClass: (sha256, path, entry) => opened.add('class $sha256 $entry'),
          ),
        ),
      ),
      overrides: [
        ...await defaultTestOverrides(const {}, null, null, null, null, null, findings),
        scanRepoProvider.overrideWithValue(FakeScanRepo(summary: FakeScanRepo.scannedSummary())),
        workspaceRepoProvider.overrideWithValue(
          FakeWorkspaceRepo(
            workspaces: {
              path: WorkspaceEntity(
                path: path,
                name: 'acme-prod',
                createdAt: FakeWorkspaceRepo.createdAt,
                inputs: [FakeWorkspaceRepo.input('/data')],
              ),
            },
          ),
        ),
      ],
      themeMode: themeMode,
      locale: locale,
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(FindingsPage)));
    await container.read(workspaceProvider.notifier).open(path);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder row(int id) => find.byKey(Key('findings.row.$id'));

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('${themeMode.name} / ${locale.languageCode}: table, filters and detail fit', (tester) async {
        await pumpPage(tester, themeMode: themeMode, locale: locale);
        expect(find.byKey(const Key('findings.table')), findsOneWidget);
        expect(find.byKey(const Key('findings.detail.hint')), findsOneWidget);
        await tap(tester, row(4));
        expect(find.byKey(const Key('findings.openClass')), findsOneWidget);
        await tester.expectOverlayPortalsOwnSemanticsNodes();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('lists every finding with counts; severity and type chips filter', (tester) async {
    await pumpPage(tester);
    for (final id in [1, 2, 3, 4]) {
      expect(row(id), findsOneWidget);
    }
    expect(find.text('All 4'), findsOneWidget);
    expect(find.text('Errors 3'), findsOneWidget);
    expect(find.text('Warnings 1'), findsOneWidget);
    expect(find.text('4 of 4 diagnostics'), findsOneWidget);

    await tap(tester, find.byKey(const Key('findings.severity.warning')));
    expect(row(2), findsOneWidget);
    expect(row(1), findsNothing);
    // Type chips follow the severity filter.
    expect(find.byKey(const Key('findings.type.pathTraversal')), findsOneWidget);
    expect(find.byKey(const Key('findings.type.archiveCorrupt')), findsNothing);

    await tap(tester, find.byKey(const Key('findings.severity.all')));
    await tap(tester, find.byKey(const Key('findings.type.archiveCorrupt')));
    expect(row(1), findsOneWidget);
    expect(find.text('1 of 4 diagnostics'), findsOneWidget);

    // A selected type the severity filter excludes stays visible and can be cleared.
    await tap(tester, find.byKey(const Key('findings.severity.warning')));
    expect(find.byKey(const Key('findings.noMatch')), findsOneWidget);
    await tap(tester, find.byKey(const Key('findings.type.archiveCorrupt')));
    expect(row(2), findsOneWidget);

    // Tapping the selected type again clears it.
    await tap(tester, find.byKey(const Key('findings.severity.all')));
    await tap(tester, find.byKey(const Key('findings.type.pathTraversal')));
    await tap(tester, find.byKey(const Key('findings.type.pathTraversal')));
    expect(find.text('4 of 4 diagnostics'), findsOneWidget);
    await tap(tester, find.byKey(const Key('findings.type.all')));
    expect(find.text('4 of 4 diagnostics'), findsOneWidget);
  });

  testWidgets('the text filter matches path and message; clear filter resets', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byKey(const Key('findings.filter')), 'passwd');
    await tester.pumpAndSettle();
    expect(row(2), findsOneWidget);
    expect(row(1), findsNothing);

    await tester.enterText(find.byKey(const Key('findings.filter')), 'nothing like this');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('findings.noMatch')), findsOneWidget);
    await tap(tester, find.byKey(const Key('findings.clearFilter')));
    expect(find.text('4 of 4 diagnostics'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('findings.filter'))).controller!.text, isEmpty);
  });

  testWidgets('the detail panel shows facts, technical details and actions', (tester) async {
    await pumpPage(tester);

    await tap(tester, row(4));
    expect(find.byKey(const Key('findings.detail.path')), findsOneWidget);
    expect(find.byKey(const Key('findings.detail.sha256')), findsOneWidget);
    await tap(tester, find.byKey(const Key('findings.detail.technical')));
    expect(find.text('java.lang.IllegalStateException: boom'), findsOneWidget);

    await tap(tester, find.byKey(const Key('findings.openArchive')));
    await tap(tester, find.byKey(const Key('findings.openClass')));
    expect(opened, [
      'archive ${FakeFindingsRepo.archiveSha256} ${FakeFindingsRepo.archivePath}',
      'class ${FakeFindingsRepo.archiveSha256} com/acme/billing/Invoice.class',
    ]);

    // Archive left the inventory: no actions, a note instead.
    await tap(tester, row(3));
    expect(find.byKey(const Key('findings.detail.archiveGone')), findsOneWidget);
    expect(find.byKey(const Key('findings.openArchive')), findsNothing);

    // Not class-level: only the archive.
    await tap(tester, row(2));
    expect(find.byKey(const Key('findings.openArchive')), findsOneWidget);
    expect(find.byKey(const Key('findings.openClass')), findsNothing);

    // No archive at all: neither actions nor note.
    await tap(tester, row(1));
    expect(find.byKey(const Key('findings.openArchive')), findsNothing);
    expect(find.byKey(const Key('findings.detail.archiveGone')), findsNothing);

    // Filtering the selection away shows the hint again.
    await tap(tester, find.byKey(const Key('findings.severity.warning')));
    expect(find.byKey(const Key('findings.detail.hint')), findsOneWidget);
  });

  testWidgets('narrow windows put the detail below the table and drop the job / time columns', (tester) async {
    await pumpPage(tester, size: const Size(600, 800));
    final table = tester.getRect(find.byKey(const Key('findings.table')));
    final detail = tester.getRect(find.byKey(const Key('findings.detail')));
    expect(detail.top, greaterThan(table.bottom));
    expect(find.text('Job'), findsNothing);
    await tap(tester, row(4));
    expect(find.byKey(const Key('findings.openClass')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without findings an empty state is shown', (tester) async {
    findings.items = const [];
    await pumpPage(tester);
    expect(find.byKey(const Key('findings.empty')), findsOneWidget);
  });

  testWidgets('a load error is shown with retry', (tester) async {
    findings.fail = const StorageFull();
    await pumpPage(tester);
    expect(find.byType(AppErrorView), findsOneWidget);

    findings.fail = null;
    // Tap right away: Riverpod's automatic retry would recover on its own while settling.
    await tester.tap(find.widgetWithText(TextButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('findings.table')), findsOneWidget);
  });
}
