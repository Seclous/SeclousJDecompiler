import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/data/xref_repo_impl.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';

import '../../../helpers/fake_scan_repo.dart';
import '../../../helpers/fake_workspace_repo.dart';
import '../../../helpers/fake_xref_repo.dart';

void main() {
  late FakeXrefRepo repo;
  late FakeScanRepo scanRepo;
  late ProviderContainer container;

  WorkspaceEntity ws(String path) => WorkspaceEntity(
    path: path,
    name: path,
    createdAt: FakeWorkspaceRepo.createdAt,
    inputs: [FakeWorkspaceRepo.input('/in')],
  );

  setUp(() async {
    repo = FakeXrefRepo();
    scanRepo = FakeScanRepo(summary: FakeScanRepo.scannedSummary());
    container = ProviderContainer.test(
      overrides: [
        xrefRepoProvider.overrideWithValue(repo),
        scanRepoProvider.overrideWithValue(scanRepo),
        workspaceRepoProvider.overrideWithValue(FakeWorkspaceRepo(workspaces: {'/a': ws('/a'), '/b': ws('/b')})),
      ],
      retry: (_, _) => null,
    );
    container
      ..listen(xrefJobProvider, (_, _) {})
      ..listen(xrefSummaryProvider, (_, _) {})
      ..listen(dependencyGraphProvider, (_, _) {})
      ..listen(scanJobProvider, (_, _) {})
      ..listen(scanSummaryProvider, (_, _) {});
    await container.read(workspaceProvider.notifier).open('/a');
  });

  XrefJobNotifier job() => container.read(xrefJobProvider.notifier);
  Future<XrefSummaryEntity?> summary() => container.read(xrefSummaryProvider.future);
  // Family providers are auto-disposed: keep them listened while loading.
  Future<T> load<T>(ProviderListenable<Future<T>> provider) => container.listen(provider, (_, _) {}).read();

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

  test('a completed run reports progress and reloads the summary and graph', () async {
    await container.read(scanSummaryProvider.future);
    expect((await container.read(dependencyGraphProvider.future))!.isEmpty, isTrue);
    repo.release = Completer<void>();
    final run = job().start();
    expect(container.read(xrefJobProvider).status, XrefJobStatus.running);
    expect(container.read(xrefJobProvider).progress, same(FakeXrefRepo.progress));

    repo.release!.complete();
    await run;

    final state = container.read(xrefJobProvider);
    expect((state.status, state.error, state.cancelled), (XrefJobStatus.idle, null, false));
    expect((await summary())!.hasPending, isFalse);
    expect((await container.read(dependencyGraphProvider.future))!.nodes, hasLength(5));
  });

  test('start is ignored while an index run or a scan runs', () async {
    repo.release = Completer<void>();
    final run = job().start();
    await job().start();
    expect(repo.calls.where((c) => c == 'index'), hasLength(1));
    repo.release!.complete();
    await run;

    scanRepo.release = Completer<void>();
    final scan = container.read(scanJobProvider.notifier).start();
    await job().start();
    expect(repo.calls.where((c) => c == 'index'), hasLength(1));
    scanRepo.release!.complete();
    await scan;
  });

  test('cancel marks the job as cancelling and ends it as cancelled', () async {
    repo.release = Completer<void>();
    final run = job().start();

    job().cancel();
    expect(container.read(xrefJobProvider).status, XrefJobStatus.cancelling);
    await run;

    final state = container.read(xrefJobProvider);
    expect((state.status, state.cancelled), (XrefJobStatus.idle, true));
    job().cancel(); // no-op when idle
    expect(container.read(xrefJobProvider).status, XrefJobStatus.idle);
  });

  test('switching the workspace cancels a running index', () async {
    repo.release = Completer<void>();
    final run = job().start();
    await container.read(workspaceProvider.notifier).open('/b');
    await run;
    expect(container.read(xrefJobProvider).cancelled, isTrue);
  });

  test('a failed run keeps the error', () async {
    repo.failNext = const StorageFull();
    await job().start();
    final state = container.read(xrefJobProvider);
    expect(state.error, isA<StorageFull>());
    expect(state.isActive, isFalse);
  });

  test('the graph is null without a scan', () async {
    scanRepo.summary = const ScanSummaryEntity(lastScanAt: null);
    container.invalidate(scanSummaryProvider);
    await container.read(scanSummaryProvider.future);
    expect(await container.read(dependencyGraphProvider.future), isNull);
  });

  test('family providers load from the repo', () async {
    final usages = await load(classUsagesProvider(const XrefTarget.ofClass('com/acme/core/Repo')).future);
    expect(usages, FakeXrefRepo.usages);
    final members = await load(
      classUsagesProvider(
        const XrefTarget.ofMember('com/acme/core/Repo', kind: XrefMemberKind.method, name: 'find', descriptor: '()V'),
      ).future,
    );
    expect(members, FakeXrefRepo.memberUsages);
    expect(
      await load(classDependenciesProvider((sha256: 'web', entryName: 'x.class')).future),
      FakeXrefRepo.dependencies,
    );
    expect(await load(archiveIndexedProvider('web').future), isFalse);
    expect(await load(unresolvedClassesProvider(null).future), FakeXrefRepo.unresolved);
    expect(await load(unresolvedClassesProvider('core').future), isEmpty);
    expect(repo.calls, containsAll(['uses web x.class', 'loadUnresolved *', 'loadUnresolved core']));
  });
}
