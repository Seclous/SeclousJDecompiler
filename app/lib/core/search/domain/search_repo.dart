import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';

/// The search index of the open workspace (F7).
abstract interface class SearchRepo {
  /// Display path of every archive of the inventory (its shallowest location).
  Future<Map<String, String>> archivePaths();

  /// Every location of every archive: SHA-256 and display path.
  Future<List<({String sha256, String path})>> archiveLocations();

  /// Names of [kinds] containing every fragment (in the entry path with [inPath]); without a fragment of 3+
  /// characters, those starting with [prefix]; only in [archives] when given. A superset: the caller matches exactly.
  Future<List<NameCandidateEntity>> nameCandidates({
    required List<String> fragments,
    required String prefix,
    required Set<NameHitKind> kinds,
    bool inPath = false,
    Set<String>? archives,
  });

  /// [sha256] and every archive nested in it.
  Future<Set<String>> withNested(String sha256);

  /// How many of [archives] (`null` = all) are indexed.
  Future<SearchCoverage> coverage(Set<String>? archives);

  /// Documents containing every fragment, in [archives] (`null` = all) or that file of the single archive.
  Future<List<SearchDocEntity>> docCandidates({
    required List<String> fragments,
    Set<String>? archives,
    String? entryName,
  });

  /// Texts of documents, by id.
  Future<Map<int, String>> docTexts(List<int> ids);

  /// The searchable text of a file read directly (its archive isn't indexed); `null` for binaries.
  Future<({String text, SearchedTextKind kind})?> readFile(String sha256, String entryName);

  /// Recent Search Everywhere queries of the open workspace, most recent first.
  Future<List<String>> searchHistory();

  /// Replaces the recent queries of the open workspace.
  Future<void> saveSearchHistory(List<String> queries);
}
