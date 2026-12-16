import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_repo.dart';
import 'package:seclous_jdecompiler/services/search/search_schema.dart';
import 'package:seclous_jdecompiler/services/search/search_service.dart';

final class SearchRepoImpl implements SearchRepo {
  final SearchService _service;

  const SearchRepoImpl(this._service);

  static int _kindIn(NameHitKind kind) => switch (kind) {
    NameHitKind.file => SearchSchema.nameFile,
    NameHitKind.classType => SearchSchema.nameClass,
    NameHitKind.field => SearchSchema.nameField,
    NameHitKind.method => SearchSchema.nameMethod,
    NameHitKind.archive => -1,
  };

  static NameHitKind _kindOf(int kind) => switch (kind) {
    SearchSchema.nameClass => NameHitKind.classType,
    SearchSchema.nameField => NameHitKind.field,
    SearchSchema.nameMethod => NameHitKind.method,
    _ => NameHitKind.file,
  };

  static SearchedTextKind _docKindOf(int kind) => switch (kind) {
    SearchSchema.docConstants => SearchedTextKind.constants,
    SearchSchema.docSource => SearchedTextKind.source,
    _ => SearchedTextKind.text,
  };

  @override
  Future<Map<String, String>> archivePaths() => guardExceptions(_service.archivePaths);

  @override
  Future<List<({String sha256, String path})>> archiveLocations() => guardExceptions(() async {
    final rows = await _service.archiveLocations();
    return [for (final r in rows) (sha256: r.sha256, path: r.path)];
  });

  @override
  Future<List<NameCandidateEntity>> nameCandidates({
    required List<String> fragments,
    required String prefix,
    required Set<NameHitKind> kinds,
    bool inPath = false,
    Set<String>? archives,
  }) => guardExceptions(() async {
    final rows = await _service.nameCandidates(
      fragments: fragments,
      prefix: prefix,
      kinds: [
        for (final k in kinds)
          if (_kindIn(k) >= 0) _kindIn(k),
      ],
      inPath: inPath,
      archives: archives,
    );
    return [
      for (final r in rows)
        NameCandidateEntity(
          kind: _kindOf(r.kind),
          archiveSha256: r.archiveSha256,
          name: r.name,
          path: r.path,
          detail: r.detail,
        ),
    ];
  });

  @override
  Future<Set<String>> withNested(String sha256) => guardExceptions(() => _service.withNested(sha256));

  @override
  Future<SearchCoverage> coverage(Set<String>? archives) => guardExceptions(() async {
    final c = await _service.coverage(archives);
    return (archiveCount: c.archiveCount, indexedCount: c.indexedCount);
  });

  @override
  Future<List<SearchDocEntity>> docCandidates({
    required List<String> fragments,
    Set<String>? archives,
    String? entryName,
  }) => guardExceptions(() async {
    final rows = await _service.docCandidates(fragments: fragments, archives: archives, entryName: entryName);
    return [
      for (final r in rows)
        SearchDocEntity(id: r.id, archiveSha256: r.archiveSha256, entryName: r.entryName, kind: _docKindOf(r.kind)),
    ];
  });

  @override
  Future<Map<int, String>> docTexts(List<int> ids) => guardExceptions(() => _service.docTexts(ids));

  @override
  Future<({String text, SearchedTextKind kind})?> readFile(String sha256, String entryName) =>
      guardExceptions(() async {
        final read = await _service.readFile(sha256, entryName);
        return read == null ? null : (text: read.text, kind: _docKindOf(read.kind));
      });

  @override
  Future<List<String>> searchHistory() => guardExceptions(_service.searchHistory);

  @override
  Future<void> saveSearchHistory(List<String> queries) => guardExceptions(() => _service.saveSearchHistory(queries));
}

final searchRepoProvider = Provider<SearchRepo>((Ref ref) => SearchRepoImpl(ref.watch(searchServiceProvider)));
