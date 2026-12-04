import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/data/decompilation_repo_impl.dart';
import 'package:seclous_jdecompiler/core/findings/data/findings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/findings/state/findings_provider.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

import '../../../helpers/fake_decompilation_repo.dart';
import '../../../helpers/fake_findings_repo.dart';
import '../../../helpers/fake_scan_repo.dart';
import '../../../helpers/fake_workspace_repo.dart';

void main() {
  late FakeFindingsRepo findingsRepo;
  late FakeScanRepo scanRepo;
  late ProviderContainer container;

  setUp(() async {
    findingsRepo = FakeFindingsRepo();
    scanRepo = FakeScanRepo(summary: FakeScanRepo.scannedSummary());
    final ws = WorkspaceEntity(
      path: '/a',
      name: 'a',
      createdAt: FakeWorkspaceRepo.createdAt,
      inputs: [FakeWorkspaceRepo.input('/in')],
    );
    container = ProviderContainer.test(
      overrides: [
        findingsRepoProvider.overrideWithValue(findingsRepo),
        scanRepoProvider.overrideWithValue(scanRepo),
        workspaceRepoProvider.overrideWithValue(FakeWorkspaceRepo(workspaces: {'/a': ws})),
        decompilationRepoProvider.overrideWithValue(FakeDecompilationRepo()),
      ],
      retry: (_, _) => null,
    );
    container.listen(findingsProvider, (_, _) {});
  });

  test('null without a workspace, the findings once one is open', () async {
    expect(await container.read(findingsProvider.future), isNull);
    await container.read(workspaceProvider.notifier).open('/a');
    expect(await container.read(findingsProvider.future), hasLength(4));
  });

  test('a reloaded scan summary reloads the findings', () async {
    await container.read(workspaceProvider.notifier).open('/a');
    await container.read(findingsProvider.future);
    final loads = findingsRepo.loads;

    findingsRepo.items = findingsRepo.items.take(1).toList();
    // Like ScanRepoImpl, a reload yields a new summary.
    scanRepo.summary = FakeScanRepo.scannedSummary();
    container.invalidate(scanSummaryProvider);
    await container.read(scanSummaryProvider.future);
    expect(await container.read(findingsProvider.future), hasLength(1));
    expect(findingsRepo.loads, greaterThan(loads));
  });

  test('errors are kept in the state', () async {
    findingsRepo.fail = const StorageFull();
    await container.read(workspaceProvider.notifier).open('/a');
    await expectLater(container.read(findingsProvider.future), throwsA(isA<StorageFull>()));
  });
}
