import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/search/data/search_repo_impl.dart';
import 'package:seclous_jdecompiler/core/search/domain/file_mask.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_usecases.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';

/// Display paths of the archives, reloaded when the workspace or its inventory changes.
final searchArchivePathsProvider = FutureProvider.autoDispose<Map<String, String>>((Ref ref) {
  final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
  ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
  if (path == null) return const {};
  return LoadArchivePathsUseCase(ref.read(searchRepoProvider)).call();
});

/// A Search Everywhere request: the typed text on a tab.
typedef NameSearchRequest = ({String query, NameSearchTab tab});

/// Hits of Search Everywhere / Go to File (F7.1); reloaded when the index changes.
final nameSearchProvider = FutureProvider.autoDispose.family<List<NameHitEntity>, NameSearchRequest>((
  Ref ref,
  NameSearchRequest request,
) async {
  ref
    ..watch(workspaceProvider.select((s) => s.value?.path))
    ..watch(xrefSummaryProvider.select((s) => s.value));
  final paths = await ref.watch(searchArchivePathsProvider.future);
  return SearchNamesUseCase(ref.read(searchRepoProvider))
      .call(NameQuery.parse(request.query), request.tab, archivePaths: paths);
});

enum FindStatus { idle, running, done, cancelled }

/// State of Find in Files: the last query, scope and mask, and its (partial) result.
final class FindInFilesState {
  final FindStatus status;
  final TextQuery? query;
  final SearchScope? scope;
  final String mask;
  final TextSearchResultEntity? result;
  final AppException? error;

  /// The query is not a valid regular expression.
  final String? invalidQuery;

  /// Masks used in this session, most recent first.
  final List<String> recentMasks;

  const FindInFilesState({
    this.status = FindStatus.idle,
    this.query,
    this.scope,
    this.mask = '',
    this.result,
    this.error,
    this.invalidQuery,
    this.recentMasks = const [],
  });

  bool get isRunning => status == FindStatus.running;
}

/// ViewModel of Find in Files (F7.2): runs a search, publishes partial results while it runs, cancels.
/// Keeps the last search for the session (reopening the dialog shows it); a workspace switch clears it.
final class FindInFilesNotifier extends Notifier<FindInFilesState> {
  static const _maxRecentMasks = 10;

  /// Increments per search; a running search stops once it no longer matches.
  var _generation = 0;

  @override
  FindInFilesState build() {
    ref.listen(workspaceProvider.select((s) => s.value?.path), (previous, next) {
      if (previous != next) {
        _generation++;
        state = FindInFilesState(recentMasks: state.recentMasks);
      }
    });
    return const FindInFilesState();
  }

  Future<void> search(TextQuery query, SearchScope scope, String mask) async {
    final generation = ++_generation;
    final recent = [
      if (mask.trim().isNotEmpty) mask.trim(),
      for (final m in state.recentMasks)
        if (m != mask.trim()) m,
    ].take(_maxRecentMasks).toList();
    try {
      TextMatcher.compile(query);
    } on FormatException catch (e) {
      state = FindInFilesState(query: query, scope: scope, mask: mask, invalidQuery: e.message, recentMasks: recent);
      return;
    }
    state = FindInFilesState(status: FindStatus.running, query: query, scope: scope, mask: mask, recentMasks: recent);
    bool stale() => !ref.mounted || generation != _generation;
    // Auto-disposed: keep it listened while it loads.
    final pathsSubscription = ref.listen(searchArchivePathsProvider.future, (_, _) {});
    try {
      final paths = await pathsSubscription.read();
      final result = await SearchTextUseCase(ref.read(searchRepoProvider)).call(
        query,
        scope,
        FileMask.parse(mask),
        archivePaths: paths,
        isCancelled: stale,
        onUpdate: (partial) {
          if (!stale()) state = _with(FindStatus.running, partial);
        },
      );
      if (stale()) return;
      state = _with(FindStatus.done, result);
    } catch (e, st) {
      if (stale()) return;
      state = FindInFilesState(
        status: FindStatus.done,
        query: query,
        scope: scope,
        mask: mask,
        error: ExceptionMapper.map(e, st),
        recentMasks: recent,
      );
    } finally {
      pathsSubscription.close();
    }
  }

  FindInFilesState _with(FindStatus status, TextSearchResultEntity result) => FindInFilesState(
    status: status,
    query: state.query,
    scope: state.scope,
    mask: state.mask,
    result: result,
    recentMasks: state.recentMasks,
  );

  /// Stops a running search; what was found so far stays.
  void cancel() {
    if (!state.isRunning) return;
    _generation++;
    state = FindInFilesState(
      status: FindStatus.cancelled,
      query: state.query,
      scope: state.scope,
      mask: state.mask,
      result: state.result,
      recentMasks: state.recentMasks,
    );
  }
}

final findInFilesProvider = NotifierProvider<FindInFilesNotifier, FindInFilesState>(FindInFilesNotifier.new);

/// Text of an indexed document (preview of a Find in Files hit).
final searchDocTextProvider = FutureProvider.autoDispose.family<String, int>(
  (Ref ref, int docId) => LoadSearchDocTextUseCase(ref.read(searchRepoProvider)).call(docId),
);
