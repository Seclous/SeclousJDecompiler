import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/settings/data/settings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

import '../../../helpers/fake_decompilation_repo.dart';
import '../../../helpers/fake_inspection_repo.dart';
import '../../../helpers/fake_scan_repo.dart';
import '../../../helpers/fake_workspace_repo.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeDecompilationRepo repo;
  late FakeScanRepo scanRepo;
  late ProviderContainer container;

  const key = (sha256: FakeInspectionRepo.coreSha, entry: FakeInspectionRepo.classEntry);

  WorkspaceEntity ws(String path) => WorkspaceEntity(
    path: path,
    name: path,
    createdAt: FakeWorkspaceRepo.createdAt,
    inputs: [FakeWorkspaceRepo.input('/in')],
  );

  setUp(() async {
    repo = FakeDecompilationRepo();
    scanRepo = FakeScanRepo(summary: FakeScanRepo.scannedSummary());
    container = ProviderContainer.test(
      overrides: [
        ...await defaultTestOverrides({SettingsRepoImpl.javaPathKey: '/opt/jdk-21'}, null, repo),
        scanRepoProvider.overrideWithValue(scanRepo),
        workspaceRepoProvider.overrideWithValue(FakeWorkspaceRepo(workspaces: {'/a': ws('/a'), '/b': ws('/b')})),
      ],
      retry: (_, _) => null,
    );
    container
      ..listen(decompileJobProvider, (_, _) {})
      ..listen(decompilationSummaryProvider, (_, _) {})
      ..listen(scanJobProvider, (_, _) {});
    await container.read(workspaceProvider.notifier).open('/a');
  });

  DecompileJobNotifier job() => container.read(decompileJobProvider.notifier);

  group('decompiled source (F4.2)', () {
    test('decompiles with the configured Java; retry forces a new run', () async {
      container.listen(decompiledSourceProvider(key), (_, _) {});
      final source = await container.read(decompiledSourceProvider(key).future);
      expect(source.engine, DecompilerEngine.vineflower);
      expect(repo.calls.last, 'class:${key.sha256}:${key.entry.name}:/opt/jdk-21:cached');

      repo.source = FakeDecompilationRepo.cfrSource;
      await container.read(decompiledSourceProvider(key).notifier).retry();
      expect(container.read(decompiledSourceProvider(key)).value?.engine, DecompilerEngine.cfr);
      expect(repo.calls.last, endsWith(':force'));
    });

    test('Java problems surface as errors', () async {
      repo.failure = const JavaNotFound();
      container.listen(decompiledSourceProvider(key), (_, _) {});
      await expectLater(container.read(decompiledSourceProvider(key).future), throwsA(isA<JavaNotFound>()));
    });
  });

  group('summary', () {
    test('null without a workspace or before a scan, loaded otherwise', () async {
      await container.read(scanSummaryProvider.future);
      expect((await container.read(decompilationSummaryProvider.future))!.hasPending, isTrue);
      await container.read(workspaceProvider.notifier).close();
      expect(await container.read(decompilationSummaryProvider.future), isNull);
    });

    test('null for a workspace that was never scanned', () async {
      scanRepo.summary = const ScanSummaryEntity(lastScanAt: null);
      container.invalidate(scanSummaryProvider);
      await container.read(scanSummaryProvider.future);
      expect(await container.read(decompilationSummaryProvider.future), isNull);
    });
  });

  group('batch job (F4.3)', () {
    test('a completed run reports progress and reloads the summary', () async {
      await container.read(decompilationSummaryProvider.future);
      repo.release = Completer<void>();
      final run = job().start(sha256: 'abc');

      final running = container.read(decompileJobProvider);
      expect((running.status, running.sha256, running.isActive), (DecompileJobStatus.running, 'abc', true));
      expect(running.progress, same(FakeDecompilationRepo.progress));
      expect(running.progress!.fraction, 0.25);

      repo.release!.complete();
      await run;
      final done = container.read(decompileJobProvider);
      expect((done.status, done.error, done.cancelled, done.sha256), (DecompileJobStatus.idle, null, false, 'abc'));
      expect((await container.read(decompilationSummaryProvider.future))!.hasPending, isFalse);
      expect(repo.calls, contains('batch:abc'));
    });

    test('start is ignored while a decompilation or a scan runs', () async {
      repo.release = Completer<void>();
      final run = job().start();
      await job().start();
      expect(repo.calls.where((c) => c.startsWith('batch')), hasLength(1));
      repo.release!.complete();
      await run;

      scanRepo.release = Completer<void>();
      final scan = container.read(scanJobProvider.notifier).start();
      await job().start();
      expect(repo.calls.where((c) => c.startsWith('batch')), hasLength(1));
      scanRepo.release!.complete();
      await scan;
    });

    test('cancel marks the job as cancelling and ends it as cancelled', () async {
      repo.release = Completer<void>();
      final run = job().start();
      job().cancel();
      expect(container.read(decompileJobProvider).status, DecompileJobStatus.cancelling);
      await run;
      final state = container.read(decompileJobProvider);
      expect((state.status, state.cancelled), (DecompileJobStatus.idle, true));
      job().cancel(); // no-op when idle
      expect(container.read(decompileJobProvider).status, DecompileJobStatus.idle);
    });

    test('switching the workspace cancels a running job', () async {
      repo.release = Completer<void>();
      final run = job().start();
      await container.read(workspaceProvider.notifier).open('/b');
      await run;
      expect(container.read(decompileJobProvider).cancelled, isTrue);
    });

    test('a failed run keeps the error', () async {
      repo.failure = const JavaTooOld(foundVersion: 11, requiredVersion: 17);
      await job().start();
      final state = container.read(decompileJobProvider);
      expect(state.error, isA<JavaTooOld>());
      expect(state.isActive, isFalse);
    });
  });
}
