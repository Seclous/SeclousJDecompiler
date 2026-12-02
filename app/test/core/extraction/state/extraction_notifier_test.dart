import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/state/extraction_provider.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

import '../../../helpers/fake_extraction_repo.dart';
import '../../../helpers/fake_scan_repo.dart';
import '../../../helpers/fake_workspace_repo.dart';

void main() {
  late FakeExtractionRepo repo;
  late FakeScanRepo scanRepo;
  late ProviderContainer container;

  WorkspaceEntity ws(String path) => WorkspaceEntity(
    path: path,
    name: path,
    createdAt: FakeWorkspaceRepo.createdAt,
    inputs: [FakeWorkspaceRepo.input('/in')],
  );

  setUp(() async {
    repo = FakeExtractionRepo();
    scanRepo = FakeScanRepo(summary: FakeScanRepo.scannedSummary());
    container = ProviderContainer.test(
      overrides: [
        extractionRepoProvider.overrideWithValue(repo),
        scanRepoProvider.overrideWithValue(scanRepo),
        workspaceRepoProvider.overrideWithValue(FakeWorkspaceRepo(workspaces: {'/a': ws('/a'), '/b': ws('/b')})),
      ],
    );
    // Like the dashboard: un-listened providers are paused by Riverpod 3 and wouldn't follow the scan summary.
    container
      ..listen(extractionJobProvider, (_, _) {})
      ..listen(extractionSummaryProvider, (_, _) {})
      ..listen(scanJobProvider, (_, _) {});
    await container.read(workspaceProvider.notifier).open('/a');
  });

  ExtractionJobNotifier job() => container.read(extractionJobProvider.notifier);
  Future<ExtractionSummaryEntity?> summary() => container.read(extractionSummaryProvider.future);

  test('the summary is null without a workspace and loaded for an open one', () async {
    expect((await summary())!.hasPending, isTrue);
    await container.read(workspaceProvider.notifier).close();
    expect(await summary(), isNull);
  });

  test('the summary reloads after a completed scan', () async {
    await summary();
    final loads = repo.calls.where((c) => c == 'loadSummary').length;
    scanRepo.nextSummary = ScanSummaryEntity(lastScanAt: DateTime.utc(2026, 12, 3));
    await container.read(scanJobProvider.notifier).start();
    await container.read(scanSummaryProvider.future);
    await summary();
    expect(repo.calls.where((c) => c == 'loadSummary').length, greaterThan(loads));
  });

  test('a completed run reports progress and reloads the summary', () async {
    repo.release = Completer<void>();
    final run = job().start();
    expect(container.read(extractionJobProvider).status, ExtractionJobStatus.running);
    expect(container.read(extractionJobProvider).progress, same(FakeExtractionRepo.progress));
    expect(container.read(extractionJobProvider).progress!.fraction, 0.25);

    repo.release!.complete();
    await run;

    final state = container.read(extractionJobProvider);
    expect((state.status, state.error, state.cancelled), (ExtractionJobStatus.idle, null, false));
    final loaded = (await summary())!;
    expect((loaded.extractedArchiveCount, loaded.pendingArchiveCount, loaded.hasPending), (1203, 0, false));
  });

  test('start is ignored while an extraction or a scan runs', () async {
    repo.release = Completer<void>();
    final run = job().start();
    await job().start();
    expect(repo.calls.where((c) => c == 'extract'), hasLength(1));
    repo.release!.complete();
    await run;

    scanRepo.release = Completer<void>();
    final scan = container.read(scanJobProvider.notifier).start();
    await job().start();
    expect(repo.calls.where((c) => c == 'extract'), hasLength(1));
    scanRepo.release!.complete();
    await scan;
  });

  test('cancel marks the job as cancelling and ends it as cancelled', () async {
    repo.release = Completer<void>();
    final run = job().start();

    job().cancel();
    expect(container.read(extractionJobProvider).status, ExtractionJobStatus.cancelling);
    await run;

    final state = container.read(extractionJobProvider);
    expect((state.status, state.cancelled), (ExtractionJobStatus.idle, true));
    job().cancel(); // no-op when idle
    expect(container.read(extractionJobProvider).status, ExtractionJobStatus.idle);
  });

  test('switching the workspace cancels a running extraction', () async {
    repo.release = Completer<void>();
    final run = job().start();
    await container.read(workspaceProvider.notifier).open('/b');
    await run;
    expect(container.read(extractionJobProvider).cancelled, isTrue);
  });

  test('a failed run keeps the error', () async {
    repo.failNext = const StorageFull();
    await job().start();
    final state = container.read(extractionJobProvider);
    expect(state.error, isA<StorageFull>());
    expect(state.isActive, isFalse);
  });
}
