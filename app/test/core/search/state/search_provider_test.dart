import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/search/data/search_repo_impl.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/core/search/state/search_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/data/xref_repo_impl.dart';

import '../../../helpers/fake_inspection_repo.dart';
import '../../../helpers/fake_scan_repo.dart';
import '../../../helpers/fake_search_repo.dart';
import '../../../helpers/fake_workspace_repo.dart';
import '../../../helpers/fake_xref_repo.dart';

void main() {
  late FakeSearchRepo repo;
  late ProviderContainer container;

  WorkspaceEntity ws(String path) => WorkspaceEntity(
    path: path,
    name: path,
    createdAt: FakeWorkspaceRepo.createdAt,
    inputs: [FakeWorkspaceRepo.input('/in')],
  );

  setUp(() async {
    repo = FakeSearchRepo();
    container = ProviderContainer.test(
      overrides: [
        searchRepoProvider.overrideWithValue(repo),
        xrefRepoProvider.overrideWithValue(FakeXrefRepo.indexed()),
        scanRepoProvider.overrideWithValue(FakeScanRepo(summary: FakeScanRepo.scannedSummary())),
        workspaceRepoProvider.overrideWithValue(FakeWorkspaceRepo(workspaces: {'/a': ws('/a'), '/b': ws('/b')})),
      ],
      retry: (_, _) => null,
    );
    container.listen(findInFilesProvider, (_, _) {});
    await container.read(workspaceProvider.notifier).open('/a');
  });

  FindInFilesNotifier notifier() => container.read(findInFilesProvider.notifier);
  FindInFilesState state() => container.read(findInFilesProvider);
  // Family providers are auto-disposed: keep them listened while loading.
  Future<List<NameHitEntity>> names(String query, NameSearchTab tab) {
    final provider = nameSearchProvider((query: query, tab: tab));
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  test('Search Everywhere ranks classes, members and files', () async {
    final hits = await names('InvSer', NameSearchTab.all);
    expect(hits.first.kind, NameHitKind.classType);
    expect(hits.first.name, 'InvoiceService');
    expect(hits.first.archivePath, FakeInspectionRepo.corePath);
    final members = await names('InvoiceService.tot', NameSearchTab.members);
    expect(members.single.memberName, 'total');
    final archives = await names('billing', NameSearchTab.archives);
    expect(archives.single.archiveSha256, FakeInspectionRepo.coreSha);
  });

  test('Find in Files finds text and constants, with a mask and in an archive', () async {
    await notifier().search(const TextQuery('acme'), const AllScope(), '');
    expect(state().status, FindStatus.done);
    expect(state().result!.files.map((f) => f.entryName), [
      'index.html',
      'META-INF/MANIFEST.MF',
      FakeSearchRepo.classEntry,
    ]);
    expect(state().result!.constantsOnlyCount, 1);

    await notifier().search(const TextQuery('acme'), const AllScope(), '*.java');
    expect(state().result!.files.single.kind, SearchedTextKind.constants);
    expect(state().recentMasks, ['*.java']);

    await notifier().search(
      const TextQuery('acme'),
      const ArchiveScope(sha256: FakeInspectionRepo.warSha, path: FakeInspectionRepo.warPath),
      '',
    );
    expect(state().result!.files, hasLength(3));
    await notifier().search(
      const TextQuery('acme'),
      const ArchiveScope(sha256: FakeInspectionRepo.warSha, path: FakeInspectionRepo.warPath, includeNested: false),
      '',
    );
    expect(state().result!.files.single.entryName, 'index.html');
    expect(state().recentMasks, ['*.java']);
  });

  test('a file of an archive that is not indexed is read directly', () async {
    repo.unindexed.add(FakeInspectionRepo.coreSha);
    await notifier().search(
      const TextQuery('Manifest'),
      const FileScope(
        sha256: FakeInspectionRepo.coreSha,
        archivePath: FakeInspectionRepo.corePath,
        entryName: 'META-INF/MANIFEST.MF',
      ),
      '',
    );
    expect(state().result!.readDirectly, isTrue);
    expect(state().result!.files.single.lines.single.line, 1);
  });

  test('an invalid regular expression and an error are reported', () async {
    await notifier().search(const TextQuery('(', regex: true), const AllScope(), '');
    expect(state().invalidQuery, isNotNull);
    expect(state().status, FindStatus.idle);

    repo
      ..failNext = const StorageFull()
      ..failOn = 'docCandidates';
    await notifier().search(const TextQuery('acme'), const AllScope(), '');
    expect(state().error, isA<StorageFull>());
  });

  test('cancel keeps the partial result; a workspace switch clears it', () async {
    repo.docGate = Completer<void>();
    final run = notifier().search(const TextQuery('acme'), const AllScope(), '*.MF');
    await pumpEventQueue();
    expect(state().isRunning, isTrue);
    notifier().cancel();
    expect(state().status, FindStatus.cancelled);
    repo.docGate!.complete();
    await run;
    expect(state().status, FindStatus.cancelled);
    notifier().cancel();

    await container.read(workspaceProvider.notifier).open('/b');
    expect(state().status, FindStatus.idle);
    expect(state().recentMasks, ['*.MF']);
  });

  test('a document text loads for the preview', () async {
    expect(
      await (container..listen(searchDocTextProvider(3), (_, _) {})).read(searchDocTextProvider(3).future),
      '<html>acme billing</html>',
    );
  });
}
