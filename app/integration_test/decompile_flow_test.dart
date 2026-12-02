import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/decompilation/data/decompilation_repo_impl.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_repo.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_screen.dart';

import '../test/helpers/fake_decompilation_repo.dart';
import '../test/helpers/fake_extraction_repo.dart';
import '../test/helpers/fake_inspection_repo.dart';
import '../test/helpers/fake_path_picker.dart';
import '../test/helpers/fake_scan_repo.dart';
import '../test/helpers/fake_workspace_repo.dart';
import '../test/helpers/pump_app.dart';

/// Smoke tests of the decompile flows on the real desktop engine with semantics on (run:
/// `fvm flutter test integration_test -d windows`). Written while investigating Windows accessibility-bridge
/// errors ("Failed to update ui::AXTree"), which only appear when an assistive client is attached.

/// Batch runs that report progress every few milliseconds until released, like a real pool does.
final class _StreamingDecompilationRepo implements DecompilationRepo {
  final _fake = FakeDecompilationRepo();

  @override
  Future<DecompiledSourceEntity> decompileClass(
    String sha256,
    String entryName, {
    String? javaPath,
    bool force = false,
  }) => _fake.decompileClass(sha256, entryName, javaPath: javaPath, force: force);

  @override
  Future<DecompilationSummaryEntity> loadSummary() => _fake.loadSummary();

  @override
  Future<bool> decompileArchives({
    required void Function(DecompileProgressEntity progress) onProgress,
    String? sha256,
    String? javaPath,
    Future<void>? cancel,
  }) async {
    for (var i = 0; i < 300; i++) {
      onProgress(
        DecompileProgressEntity(
          archivesDone: 0,
          archivesTotal: 4,
          classesDone: i,
          classesTotal: 300,
          failed: 0,
          currentPath: '/data/app.ear!/lib/core.jar!/com/acme/C$i.class',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    _fake.summary = _fake.nextSummary;
    return true;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const wsPath = '/analysis/acme-prod';

  Future<void> pumpDashboard(WidgetTester tester) async {
    await tester.pumpScreen(
      const DashboardScreen(),
      overrides: [
        // Preferences + Java fakes; decompilation is replaced below.
        ...(await defaultTestOverrides()).take(2),
        decompilationRepoProvider.overrideWithValue(_StreamingDecompilationRepo()),
        workspaceRepoProvider.overrideWithValue(
          FakeWorkspaceRepo(
            workspaces: {
              wsPath: WorkspaceEntity(
                path: wsPath,
                name: 'acme-prod',
                createdAt: FakeWorkspaceRepo.createdAt,
                inputs: [FakeWorkspaceRepo.input('/data')],
              ),
            },
          ),
        ),
        pathPickerProvider.overrideWithValue(FakePathPicker(directories: [wsPath])),
        scanRepoProvider.overrideWithValue(FakeScanRepo(summary: FakeScanRepo.scannedSummary())),
        extractionRepoProvider.overrideWithValue(FakeExtractionRepo()),
        inspectionRepoProvider.overrideWithValue(FakeInspectionRepo()),
      ],
    );
    await tester.tap(find.byKey(const Key('workspace.open')).first);
    await tester.pumpAndSettle();
  }

  /// Pumps frames (real time) until no decompile job runs, at most 30 s.
  Future<void> pumpUntilIdle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 50));
    final end = DateTime.now().add(const Duration(seconds: 30));
    bool running() =>
        find.byKey(const Key('decompileJob')).evaluate().isNotEmpty ||
        find.byKey(const Key('archive.decompile.running')).evaluate().isNotEmpty;
    while (running() && DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('A: batch from the overview', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpDashboard(tester);
    await tester.tap(find.byKey(const Key('decompile.start')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('decompileJob')), findsOneWidget);
    await pumpUntilIdle(tester);
    expect(find.byKey(const Key('decompileJob')), findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('B: batch from the archive detail (overview hidden)', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpDashboard(tester);
    await tap(tester, find.byKey(const Key('dashboard.tab.archives')));
    await tap(tester, find.byKey(const Key('archives.expandAll')));
    await tap(tester, find.byKey(const Key('archives.row.3')));
    await tester.tap(find.byKey(const Key('archive.decompile')));
    await pumpUntilIdle(tester);
    expect(find.byKey(const Key('archive.decompile')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('C: open a class source', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpDashboard(tester);
    await tap(tester, find.byKey(const Key('dashboard.tab.archives')));
    await tap(tester, find.byKey(const Key('archives.expandAll')));
    await tap(tester, find.byKey(const Key('archives.row.3')));
    await tap(tester, find.byKey(const Key('archive.tab.files')));
    await tester.enterText(find.byKey(const Key('archive.files.filter')), 'InvoiceService');
    await tester.pumpAndSettle();
    final classRow = find.byKey(const Key('archive.files.e:3'));
    await tap(tester, classRow);
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    expect(find.byKey(const Key('source.text')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('D: batch from the overview, switching tabs while it runs', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpDashboard(tester);
    await tester.tap(find.byKey(const Key('decompile.start')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(Key(i.isEven ? 'dashboard.tab.archives' : 'dashboard.tab.overview')));
      for (var j = 0; j < 10; j++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    await pumpUntilIdle(tester);
    semantics.dispose();
  });
}
