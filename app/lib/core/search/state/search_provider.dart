import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/search/data/search_repo_impl.dart';
import 'package:seclous_jdecompiler/core/search/domain/file_mask.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_usecases.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';

/// Display paths of the archives, reloaded when the workspace or its inventory changes.
final searchArchivePathsProvider = FutureProvider.autoDispose<Map<String, String>>((Ref ref) {
  final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
  ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
  if (path == null) return const {};
  return LoadArchivePathsUseCase(ref.read(searchRepoProvider)).call();
});

/// A Search Everywhere request: the typed text on a tab, with the filters.
typedef NameSearchRequest = ({String query, NameSearchTab tab, NameSearchFilter filter});

/// SHA-256s an archive filter searches: the archive, and the archives nested in it when asked for.
final _filterArchivesProvider = FutureProvider.autoDispose.family<Set<String>?, ArchiveScope?>((
  Ref ref,
  ArchiveScope? scope,
) async {
  ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
  if (scope == null) return null;
  if (!scope.includeNested) return {scope.sha256};
  return ref.read(searchRepoProvider).withNested(scope.sha256);
});

/// Hits of Search Everywhere / Go to File (F7.1); reloaded when the index changes.
final nameSearchProvider = FutureProvider.autoDispose.family<List<NameHitEntity>, NameSearchRequest>((
  Ref ref,
  NameSearchRequest request,
) async {
  ref
    ..watch(workspaceProvider.select((s) => s.value?.path))
    ..watch(xrefSummaryProvider.select((s) => s.value));
  final paths = await ref.watch(searchArchivePathsProvider.future);
  final archives = await ref.watch(_filterArchivesProvider(request.filter.archive).future);
  final mask = FileMask.parse(request.filter.mask);
  return SearchNamesUseCase(ref.read(searchRepoProvider)).call(
    NameQuery.parse(request.query),
    request.tab,
    archivePaths: paths,
    mask: mask.isEmpty ? null : mask,
    archives: archives,
  );
});

/// The filters of Search Everywhere, kept for the session (reopening the popup shows them); a workspace switch
/// clears them.
final class NameSearchFilterNotifier extends Notifier<NameSearchFilter> {
  @override
  NameSearchFilter build() {
    ref.watch(workspaceProvider.select((s) => s.value?.path));
    return NameSearchFilter.none;
  }

  void set(NameSearchFilter filter) => state = filter;
}

final nameSearchFilterProvider = NotifierProvider<NameSearchFilterNotifier, NameSearchFilter>(
  NameSearchFilterNotifier.new,
);

/// The recent Search Everywhere queries of the open workspace (most recent first, at most 10), stored in its
/// database; reloaded on a workspace switch.
final class SearchHistoryNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() async {
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    if (path == null) return const [];
    return LoadSearchHistoryUseCase(ref.read(searchRepoProvider)).call();
  }

  /// Puts [query] at the top. Shown at once; a failed save keeps it for the session.
  Future<void> record(String query) async {
    if (ref.read(workspaceProvider).value == null) return;
    final current = state.value ?? const <String>[];
    final next = SearchHistory.add(current, query);
    if (identical(next, current)) return;
    state = AsyncData(next);
    await AsyncValue.guard(() => RecordSearchUseCase(ref.read(searchRepoProvider)).call(current, query));
  }

  /// Forgets every recent query.
  Future<void> clear() async {
    if (ref.read(workspaceProvider).value == null) return;
    state = const AsyncData([]);
    await AsyncValue.guard(() => ClearSearchHistoryUseCase(ref.read(searchRepoProvider)).call());
  }
}

final searchHistoryProvider = AsyncNotifierProvider<SearchHistoryNotifier, List<String>>(SearchHistoryNotifier.new);
