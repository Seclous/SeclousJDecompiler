import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_usecases.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

import '../../../helpers/fake_scan_repo.dart';
import '../../../helpers/fake_workspace_repo.dart';

void main() {
  late FakeScanRepo scanRepo;
  late FakeWorkspaceRepo workspaceRepo;
  late ProviderContainer container;

  WorkspaceEntity ws(String path) => WorkspaceEntity(
    path: path,
    name: path,
    createdAt: FakeWorkspaceRepo.createdAt,
    inputs: [FakeWorkspaceRepo.input('/in')],
  );

  setUp(() async {
    scanRepo = FakeScanRepo();
    workspaceRepo = FakeWorkspaceRepo(workspaces: {'/a': ws('/a'), '/b': ws('/b')});
    container = ProviderContainer.test(
      overrides: [scanRepoProvider.overrideWithValue(scanRepo), workspaceRepoProvider.overrideWithValue(workspaceRepo)],
    );
    container.listen(scanJobProvider, (_, _) {});
    await container.read(workspaceProvider.notifier).open('/a');
  });

  ScanJobNotifier job() => container.read(scanJobProvider.notifier);

  test('the summary is null without a workspace and loaded for an open one', () async {
    expect(await container.read(scanSummaryProvider.future), isNotNull);
    await container.read(workspaceProvider.notifier).close();
    expect(await container.read(scanSummaryProvider.future), isNull);
  });

  test('a completed scan reports progress, uses the nesting limit and reloads the summary', () async {
    expect((await container.read(scanSummaryProvider.future))!.isScanned, isFalse);
    scanRepo.release = Completer<void>();

    final run = job().start();
    expect(container.read(scanJobProvider).status, ScanJobStatus.running);
    expect(container.read(scanJobProvider).progress, same(FakeScanRepo.progress));
    expect(container.read(scanJobProvider).startedAt, isNotNull);

    scanRepo.release!.complete();
    await run;

    final state = container.read(scanJobProvider);
    expect((state.status, state.error, state.cancelled), (ScanJobStatus.idle, null, false));
    expect(scanRepo.lastMaxDepth, ScanLimits.maxNestingDepth);
    expect((await container.read(scanSummaryProvider.future))!.archiveCount, 4812);
  });

  test('start is ignored while a scan runs', () async {
    scanRepo.release = Completer<void>();
    final run = job().start();
    await job().start();
    expect(scanRepo.calls.where((c) => c == 'scan'), hasLength(1));
    scanRepo.release!.complete();
    await run;
  });

  test('cancel marks the job as cancelling and ends it as cancelled', () async {
    scanRepo.release = Completer<void>();
    final run = job().start();

    job().cancel();
    expect(container.read(scanJobProvider).status, ScanJobStatus.cancelling);
    await run;

    final state = container.read(scanJobProvider);
    expect((state.status, state.cancelled), (ScanJobStatus.idle, true));
    expect((await container.read(scanSummaryProvider.future))!.isScanned, isFalse);
    job().cancel(); // no-op when idle
    expect(container.read(scanJobProvider).status, ScanJobStatus.idle);
  });

  test('switching the workspace cancels a running scan', () async {
    scanRepo.release = Completer<void>();
    final run = job().start();

    await container.read(workspaceProvider.notifier).open('/b');
    await run;

    expect(container.read(scanJobProvider).cancelled, isTrue);
  });

  test('errors end up in the state', () async {
    scanRepo.failNext = const StorageFull();
    await job().start();
    final state = container.read(scanJobProvider);
    expect(state.status, ScanJobStatus.idle);
    expect(state.error, isA<StorageFull>());
  });
}
