import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';
import 'package:seclous_jdecompiler/core/search/domain/file_mask.dart';
import 'package:seclous_jdecompiler/core/search/domain/name_matcher.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_repo.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';

/// Search Everywhere / Go to File (F7.1): the hits of [NameQuery] on a tab, best first per kind (at most
/// [limit] per kind), in the order of [NameHitKind]. Only hits matching [mask] (members by their class file, archives
/// by their file name) and in [archives] (`null` = all).
final class SearchNamesUseCase {
  final SearchRepo _repo;
  const SearchNamesUseCase(this._repo);

  static const _layoutPrefixes = ['BOOT-INF/classes/', 'WEB-INF/classes/'];

  /// Qualified class name of a class entry, nested classes dotted (`com/acme/Foo$Bar.class` → `com.acme.Foo.Bar`).
  static String classNameOf(String entryName) {
    var name = entryName.endsWith('.class') ? entryName.substring(0, entryName.length - 6) : entryName;
    for (final prefix in _layoutPrefixes) {
      if (name.startsWith(prefix)) name = name.substring(prefix.length);
    }
    return name.replaceAll('/', '.').replaceAll(r'$', '.');
  }

  static String _fileName(String path) {
    final innermost = path.split('!/').last;
    final segments = innermost.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
    return segments.isEmpty ? innermost : segments.last;
  }

  Future<List<NameHitEntity>> call(
    NameQuery query,
    NameSearchTab tab, {
    required Map<String, String> archivePaths,
    FileMask? mask,
    Set<String>? archives,
    int limit = 50,
  }) async {
    if (query.isEmpty) return const [];
    final kinds = tab.kinds;
    final hits = <NameHitEntity>[];

    // Classes and files: the whole pattern.
    final typeKinds = kinds.intersection({NameHitKind.classType, NameHitKind.file});
    if (typeKinds.isNotEmpty) {
      final matcher = NameMatcher(query.pattern);
      final candidates = await _repo.nameCandidates(
        fragments: matcher.fragments,
        prefix: matcher.prefix,
        kinds: typeKinds,
        inPath: query.inPath,
        archives: archives,
      );
      for (final c in candidates) {
        final archivePath = archivePaths[c.archiveSha256];
        if (archivePath == null || !(mask?.matches(c.path) ?? true)) continue;
        final match = matcher.match(query.inPath ? c.path : c.name);
        if (match == null) continue;
        final slash = c.path.lastIndexOf('/');
        final detail = c.kind == NameHitKind.classType
            ? _packageOf(c.detail ?? '', c.name)
            : (slash < 0 ? '' : c.path.substring(0, slash));
        hits.add(
          NameHitEntity(
            kind: c.kind,
            name: c.name,
            ranges: query.inPath ? const [] : match.ranges,
            detail: detail,
            archiveSha256: c.archiveSha256,
            archivePath: archivePath,
            entryName: c.path,
            score: match.score,
          ),
        );
      }
    }

    // Members: the member pattern, optionally qualified by an owner pattern (`Foo.bar`).
    final memberKinds = kinds.intersection({NameHitKind.field, NameHitKind.method});
    if (memberKinds.isNotEmpty && !query.inPath) {
      final matcher = NameMatcher(query.memberPattern);
      final owner = query.ownerPattern == null ? null : NameMatcher(query.ownerPattern!);
      if (!matcher.isEmpty) {
        final candidates = await _repo.nameCandidates(
          fragments: matcher.fragments,
          prefix: matcher.prefix,
          kinds: memberKinds,
          archives: archives,
        );
        for (final c in candidates) {
          final archivePath = archivePaths[c.archiveSha256];
          if (archivePath == null || !(mask?.matches(c.path) ?? true)) continue;
          final match = matcher.match(c.name);
          if (match == null) continue;
          final ownerName = classNameOf(c.path);
          final ownerSimple = ownerName.substring(ownerName.lastIndexOf('.') + 1);
          if (owner != null && owner.match(ownerSimple) == null) continue;
          final descriptor = c.detail ?? '';
          final String label;
          final String detail;
          if (c.kind == NameHitKind.method) {
            final types = JavaDescriptors.methodTypes(descriptor);
            label = '${c.name}(${types?.parameters.map(JavaDescriptors.simpleName).join(', ') ?? ''})';
            detail = '$ownerName${types == null ? '' : ' : ${JavaDescriptors.simpleName(types.returnType)}'}';
          } else {
            label = c.name;
            detail = '$ownerName : ${JavaDescriptors.simpleName(JavaDescriptors.fieldType(descriptor))}';
          }
          hits.add(
            NameHitEntity(
              kind: c.kind,
              name: label,
              ranges: match.ranges,
              detail: detail,
              archiveSha256: c.archiveSha256,
              archivePath: archivePath,
              entryName: c.path,
              memberName: c.name,
              descriptor: descriptor,
              score: match.score,
            ),
          );
        }
      }
    }

    // Archives: their file names (or paths), every location.
    if (kinds.contains(NameHitKind.archive)) {
      final matcher = NameMatcher(query.pattern);
      for (final location in await _repo.archiveLocations()) {
        if (archives != null && !archives.contains(location.sha256)) continue;
        final name = _fileName(location.path);
        if (!(mask?.matches(name) ?? true)) continue;
        final match = matcher.match(query.inPath ? location.path : name);
        if (match == null) continue;
        final cut = location.path.length - name.length;
        hits.add(
          NameHitEntity(
            kind: NameHitKind.archive,
            name: name,
            ranges: query.inPath ? const [] : match.ranges,
            detail: cut > 0 ? location.path.substring(0, cut) : '',
            archiveSha256: location.sha256,
            archivePath: location.path,
            score: match.score,
          ),
        );
      }
    }

    hits.sort((a, b) {
      final kind = a.kind.index - b.kind.index;
      if (kind != 0) return kind;
      final score = b.score - a.score;
      if (score != 0) return score;
      final length = a.name.length - b.name.length;
      if (length != 0) return length;
      final name = a.name.compareTo(b.name);
      return name != 0 ? name : a.archivePath.compareTo(b.archivePath);
    });
    final perKind = <NameHitKind, int>{};
    return [
      for (final h in hits)
        if ((perKind[h.kind] = (perKind[h.kind] ?? 0) + 1) <= limit) h,
    ];
  }

  static String _packageOf(String qualified, String simpleDotted) => qualified.length > simpleDotted.length + 1
      ? qualified.substring(0, qualified.length - simpleDotted.length - 1)
      : '';
}

/// Find in Files (F7.2/F7.3): the matches of a [TextQuery] in a scope, file by file. [onUpdate] gets the result so
/// far after every batch of files; [isCancelled] is checked between batches (the result so far is returned).
/// Throws [FormatException] for an invalid query.
final class SearchTextUseCase {
  final SearchRepo _repo;
  const SearchTextUseCase(this._repo);

  static const maxMatches = 10000;
  static const _batch = 40;

  Future<TextSearchResultEntity> call(
    TextQuery query,
    SearchScope scope,
    FileMask mask, {
    required Map<String, String> archivePaths,
    void Function(TextSearchResultEntity result)? onUpdate,
    bool Function()? isCancelled,
    int limit = maxMatches,
  }) async {
    final matcher = TextMatcher.compile(query);
    final Set<String>? archives;
    String? entryName;
    switch (scope) {
      case AllScope():
        archives = null;
      case ArchiveScope(:final sha256, :final includeNested):
        archives = includeNested ? await _repo.withNested(sha256) : {sha256};
      case FileScope(:final sha256, entryName: final name):
        archives = {sha256};
        entryName = name;
    }
    final coverage = await _repo.coverage(archives);

    if (scope case FileScope(:final sha256, :final archivePath, entryName: final name)) {
      if (coverage.indexedCount == 0) {
        final read = await _repo.readFile(sha256, name);
        final lines = read == null ? const <TextLineMatch>[] : matcher.matchLines(read.text, limit: limit);
        final files = [
          if (lines.isNotEmpty)
            TextFileHitEntity(
              archiveSha256: sha256,
              archivePath: archivePath,
              entryName: name,
              kind: read!.kind,
              lines: lines,
            ),
        ];
        final count = files.fold(0, (sum, f) => sum + f.matchCount);
        return TextSearchResultEntity(
          files: files,
          matchCount: count,
          truncated: count >= limit,
          searchedCount: read == null ? 0 : 1,
          candidateCount: read == null ? 0 : 1,
          constantsOnlyCount: read?.kind == SearchedTextKind.constants ? 1 : 0,
          archiveCount: coverage.archiveCount,
          indexedCount: coverage.indexedCount,
          readDirectly: true,
        );
      }
    }

    final candidates = await _repo.docCandidates(
      fragments: matcher.fragments,
      archives: archives,
      entryName: entryName,
    );
    final docs = [
      for (final d in candidates)
        if (entryName != null || mask.matches(d.entryName)) d,
    ];
    String pathOf(String sha256) => archivePaths[sha256] ?? sha256;
    docs.sort((a, b) {
      final archive = pathOf(a.archiveSha256).compareTo(pathOf(b.archiveSha256));
      return archive != 0 ? archive : a.entryName.compareTo(b.entryName);
    });

    final files = <TextFileHitEntity>[];
    var matches = 0;
    var searched = 0;
    var constantsOnly = 0;
    var truncated = false;
    TextSearchResultEntity snapshot({required bool done}) => TextSearchResultEntity(
      files: List.unmodifiable(files),
      matchCount: matches,
      truncated: truncated,
      searchedCount: searched,
      candidateCount: docs.length,
      constantsOnlyCount: constantsOnly,
      archiveCount: coverage.archiveCount,
      indexedCount: coverage.indexedCount,
      done: done,
    );

    for (var start = 0; start < docs.length && !truncated; start += _batch) {
      if (isCancelled?.call() ?? false) return snapshot(done: false);
      final batch = docs.sublist(start, start + _batch > docs.length ? docs.length : start + _batch);
      final texts = await _repo.docTexts([for (final d in batch) d.id]);
      for (final doc in batch) {
        searched++;
        if (doc.kind == SearchedTextKind.constants) constantsOnly++;
        final text = texts[doc.id];
        if (text == null) continue;
        final lines = matcher.matchLines(text, limit: limit - matches);
        if (lines.isEmpty) continue;
        final hit = TextFileHitEntity(
          archiveSha256: doc.archiveSha256,
          archivePath: pathOf(doc.archiveSha256),
          entryName: doc.entryName,
          kind: doc.kind,
          lines: lines,
          docId: doc.id,
        );
        files.add(hit);
        matches += hit.matchCount;
        if (matches >= limit) {
          truncated = true;
          break;
        }
      }
      onUpdate?.call(snapshot(done: false));
    }
    return snapshot(done: true);
  }
}

/// Display paths of the archives (cached by the state layer while the inventory doesn't change).
final class LoadArchivePathsUseCase {
  final SearchRepo _repo;
  const LoadArchivePathsUseCase(this._repo);

  Future<Map<String, String>> call() => _repo.archivePaths();
}

/// The text of an indexed document (preview of Find in Files); `''` if it is gone.
final class LoadSearchDocTextUseCase {
  final SearchRepo _repo;
  const LoadSearchDocTextUseCase(this._repo);

  Future<String> call(int docId) async => (await _repo.docTexts([docId]))[docId] ?? '';
}

/// Recent Search Everywhere queries of the open workspace, most recent first.
final class LoadSearchHistoryUseCase {
  final SearchRepo _repo;
  const LoadSearchHistoryUseCase(this._repo);

  Future<List<String>> call() async => SearchHistory.normalize(await _repo.searchHistory());
}

/// Puts a query at the top of the recent queries and stores them; returns the new list.
final class RecordSearchUseCase {
  final SearchRepo _repo;
  const RecordSearchUseCase(this._repo);

  Future<List<String>> call(List<String> history, String query) async {
    final next = SearchHistory.add(history, query);
    if (!_sameList(next, history)) await _repo.saveSearchHistory(next);
    return next;
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Forgets the recent queries of the open workspace.
final class ClearSearchHistoryUseCase {
  final SearchRepo _repo;
  const ClearSearchHistoryUseCase(this._repo);

  Future<void> call() => _repo.saveSearchHistory(const []);
}

/// Rules of the recent Search Everywhere queries: at most [limit], most recent first, no blanks, no duplicates.
abstract final class SearchHistory {
  static const limit = 10;

  /// [history] with [query] (trimmed) moved or added to the top; blank queries leave it unchanged.
  static List<String> add(List<String> history, String query) {
    final q = query.trim();
    if (q.isEmpty) return history;
    return normalize([q, ...history]);
  }

  /// Trimmed, without blanks and duplicates (the first one wins), at most [limit].
  static List<String> normalize(Iterable<String> queries) {
    final seen = <String>{};
    return [
      for (final q in queries.map((q) => q.trim()))
        if (q.isNotEmpty && seen.add(q)) q,
    ].take(limit).toList();
  }
}
