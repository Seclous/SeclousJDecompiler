import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

import '../../../helpers/fake_extraction_repo.dart';
import '../../../helpers/fake_inspection_repo.dart';
import '../../../helpers/fake_scan_repo.dart';
import '../../../helpers/fake_workspace_repo.dart';

void main() {
  late FakeInspectionRepo repo;
  late FakeScanRepo scanRepo;
  late ProviderContainer container;

  WorkspaceEntity ws(String path) => WorkspaceEntity(
    path: path,
    name: path,
    createdAt: FakeWorkspaceRepo.createdAt,
    inputs: [FakeWorkspaceRepo.input('/in')],
  );

  setUp(() async {
    repo = FakeInspectionRepo();
    scanRepo = FakeScanRepo(summary: FakeScanRepo.scannedSummary());
    container = ProviderContainer.test(
      overrides: [
        inspectionRepoProvider.overrideWithValue(repo),
        scanRepoProvider.overrideWithValue(scanRepo),
        extractionRepoProvider.overrideWithValue(FakeExtractionRepo()),
        workspaceRepoProvider.overrideWithValue(FakeWorkspaceRepo(workspaces: {'/a': ws('/a')})),
      ],
    );
    container
      ..listen(archiveListProvider, (_, _) {})
      ..listen(scanSummaryProvider, (_, _) {});
  });

  Future<void> openScanned() async {
    await container.read(workspaceProvider.notifier).open('/a');
    await container.read(scanSummaryProvider.future);
  }

  const key = (sha256: FakeInspectionRepo.coreSha, entry: FakeInspectionRepo.classEntry);

  test('the list is null without a workspace or before the first scan', () async {
    expect(await container.read(archiveListProvider.future), isNull);

    scanRepo.summary = const ScanSummaryEntity(lastScanAt: null);
    await openScanned();
    expect(await container.read(archiveListProvider.future), isNull);
    expect(repo.calls, isEmpty);
  });

  test('loads the list, detail, content, entry and class of an open, scanned workspace', () async {
    await openScanned();
    expect(await container.read(archiveListProvider.future), hasLength(4));

    container
      ..listen(archiveDetailProvider(FakeInspectionRepo.coreSha), (_, _) {})
      ..listen(archiveContentProvider(FakeInspectionRepo.coreSha), (_, _) {})
      ..listen(entryContentProvider(key), (_, _) {})
      ..listen(classInfoProvider(key), (_, _) {});
    expect((await container.read(archiveDetailProvider(FakeInspectionRepo.coreSha).future)).classCount, 3);
    expect((await container.read(archiveContentProvider(FakeInspectionRepo.coreSha).future)).entries, hasLength(8));
    expect((await container.read(entryContentProvider(key).future)).isText, isFalse);
    expect((await container.read(classInfoProvider(key).future)).simpleName, 'InvoiceService');
  });

  test('a rescan reloads the list', () async {
    await openScanned();
    await container.read(archiveListProvider.future);
    scanRepo.nextSummary = ScanSummaryEntity(lastScanAt: DateTime.utc(2026, 12, 3));
    await container.read(scanJobProvider.notifier).start();
    await container.read(scanSummaryProvider.future);
    await container.read(archiveListProvider.future);
    expect(repo.calls.where((c) => c == 'loadArchives'), hasLength(greaterThan(1)));
  });

  test('errors surface as AsyncError', () async {
    repo.failWith = const ArchiveChanged(archivePath: '/data/app.ear');
    await openScanned();
    await pumpEventQueue();
    expect(container.read(archiveListProvider).error, isA<ArchiveChanged>());
  });
}
