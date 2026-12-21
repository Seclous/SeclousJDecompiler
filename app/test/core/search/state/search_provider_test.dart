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
    await container.read(workspaceProvider.notifier).open('/a');
  });

  // Family providers are auto-disposed: keep them listened while loading.
  Future<List<NameHitEntity>> names(String query, NameSearchTab tab) {
    final provider = nameSearchProvider((query: query, tab: tab, filter: NameSearchFilter.none));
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

  // The stream emits partial results; wait for the last one.
  Future<TextSearchResultEntity> text(TextQuery query, [NameSearchFilter filter = NameSearchFilter.none]) async {
    final provider = textSearchProvider((query: query, filter: filter));
    container.listen(provider, (_, _) {});
    while (true) {
      final result = await container.read(provider.future);
      if (result.done) return result;
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('the Text tab finds lines in file contents, limited by the archive filter and the mask', () async {
    final all = await text(const TextQuery('billing'));
    expect(all.files.map((f) => f.entryName), containsAll(['index.html', FakeSearchRepo.classEntry]));
    expect(all.constantsOnlyCount, 1);
    final core = await text(
      const TextQuery('billing'),
      const NameSearchFilter(
        archive: ArchiveScope(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath),
      ),
    );
    expect(core.files.map((f) => f.entryName), isNot(contains('index.html')));
    expect(core.files.firstWhere((f) => f.entryName == FakeSearchRepo.classEntry).lines.single.line, 1);
    final masked = await text(const TextQuery('billing'), const NameSearchFilter(mask: '*.html'));
    expect(masked.files.single.entryName, 'index.html');
    final cased = await text(const TextQuery('Billing', matchCase: true));
    expect(cased.files, isEmpty);
  });

  test('an invalid regular expression fails the Text search', () async {
    final provider = textSearchProvider((query: const TextQuery('(', regex: true), filter: NameSearchFilter.none));
    container.listen(provider, (_, _) {});
    await expectLater(container.read(provider.future), throwsFormatException);
  });

  test('the Text tab options are kept without their text', () {
    container.read(textSearchOptionsProvider.notifier).set(const TextQuery('x', regex: true));
    expect(container.read(textSearchOptionsProvider), const TextQuery('', regex: true));
  });

  test('the search history is per workspace: record, clear, reload on a switch', () async {
    repo.history = ['Old'];
    container.listen(searchHistoryProvider, (_, _) {});
    expect(await container.read(searchHistoryProvider.future), ['Old']);

    final history = container.read(searchHistoryProvider.notifier);
    await history.record(' InvSer ');
    await history.record('');
    expect(container.read(searchHistoryProvider).value, ['InvSer', 'Old']);
    expect(repo.history, ['InvSer', 'Old']);

    await history.clear();
    expect(container.read(searchHistoryProvider).value, isEmpty);
    expect(repo.history, isEmpty);

    // A failed save keeps the query for the session.
    repo
      ..failNext = const StorageFull()
      ..failOn = 'saveSearchHistory';
    await history.record('Kept');
    expect(container.read(searchHistoryProvider).value, ['Kept']);

    repo.history = ['Other workspace'];
    await container.read(workspaceProvider.notifier).open('/b');
    expect(await container.read(searchHistoryProvider.future), ['Other workspace']);
  });
}
