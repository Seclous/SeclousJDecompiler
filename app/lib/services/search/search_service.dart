import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_parser.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/search/search_data_builder.dart';
import 'package:seclous_jdecompiler/services/search/search_in.dart';
import 'package:seclous_jdecompiler/services/search/search_schema.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

export 'package:seclous_jdecompiler/services/search/search_in.dart';

/// Queries of the search index (F7, see `SearchSchema`): name candidates for Go to File / Search Everywhere and
/// text documents for Find in Files. Candidates come from the FTS5 trigram indexes (every fragment must occur,
/// case-insensitively), so they are a superset: the exact matching happens in the domain layer.
final class SearchService {
  final WorkspaceStoreService _workspaces;
  final InspectionService _inspection;

  const SearchService(this._workspaces, this._inspection);

  WorkspaceDatabase _database() => _workspaces.database ?? (throw StateError('No workspace is open'));

  /// `workspace_meta` key of the recent Search Everywhere queries (JSON list of strings, most recent first).
  static const historyKey = 'searchHistory';

  /// The recent queries of the open workspace; malformed data counts as none.
  Future<List<String>> searchHistory() async {
    final database = _database();
    final row = await (database.select(
      database.workspaceMeta,
    )..where((t) => t.key.equals(historyKey))).getSingleOrNull();
    if (row == null) return const [];
    try {
      final decoded = jsonDecode(row.value);
      return decoded is List
          ? [
              for (final q in decoded)
                if (q is String) q,
            ]
          : const [];
    } on FormatException {
      return const [];
    }
  }

  /// Replaces the recent queries of the open workspace.
  Future<void> saveSearchHistory(List<String> queries) async {
    final database = _database();
    await database
        .into(database.workspaceMeta)
        .insertOnConflictUpdate(WorkspaceMetaCompanion.insert(key: historyKey, value: jsonEncode(queries)));
  }

  /// An FTS5 query requiring every fragment (≥ 3 characters each) in [column], or `null` without fragments.
  static String? ftsQuery(Iterable<String> fragments, {String? column}) {
    final phrases = [
      for (final f in fragments)
        if (f.length >= 3) '"${f.replaceAll('"', '""')}"',
    ];
    if (phrases.isEmpty) return null;
    final all = phrases.join(' AND ');
    return column == null ? all : '$column : ($all)';
  }

  /// Display path of the shallowest location of every archive of the inventory.
  Future<Map<String, String>> archivePaths() async {
    final rows = await _database().customSelect('''
      SELECT a.sha256, l.path FROM archive_locations l JOIN archives a ON a.id = l.archive_id
      ORDER BY l.depth DESC, l.id DESC
    ''').get();
    // Later rows (shallower) overwrite deeper ones.
    return {for (final r in rows) r.read<String>('sha256'): r.read<String>('path')};
  }

  /// Every location of every archive (Search Everywhere, *Archives*).
  Future<List<ArchiveLocationIn>> archiveLocations() async {
    final rows = await _database().customSelect('''
      SELECT a.sha256, l.path FROM archive_locations l JOIN archives a ON a.id = l.archive_id ORDER BY l.path
    ''').get();
    return [for (final r in rows) ArchiveLocationIn(sha256: r.read<String>('sha256'), path: r.read<String>('path'))];
  }

  /// Name rows of [kinds] (`SearchSchema.name*`) whose name — or path, with [inPath] — contains every fragment;
  /// without a fragment of 3+ characters, those whose name starts with [prefix] (case-insensitive). At most
  /// [limit], archives of the inventory only.
  Future<List<NameRowIn>> nameCandidates({
    required List<String> fragments,
    required String prefix,
    required List<int> kinds,
    bool inPath = false,
    Set<String>? archives,
    int limit = 5000,
  }) async {
    if (kinds.isEmpty) return const [];
    final match = ftsQuery(fragments, column: inPath ? 'path' : 'name');
    final kindList = kinds.join(',');
    final where = archives == null
        ? 'n.kind IN ($kindList) AND n.archive_sha256 IN (SELECT sha256 FROM archives)'
        : 'n.kind IN ($kindList) AND n.archive_sha256 IN (SELECT value FROM json_each(?3))';
    final scope = [if (archives != null) Variable.withString(jsonEncode(archives.toList()))];
    final rows = match != null
        ? await _database()
              .customSelect(
                '''
                SELECT n.archive_sha256, n.kind, n.name, n.path, n.detail
                FROM search_names_fts f JOIN search_names n ON n.id = f.rowid
                WHERE search_names_fts MATCH ?1 AND $where LIMIT ?2
              ''',
                variables: [Variable.withString(match), Variable.withInt(limit), ...scope],
              )
              .get()
        : await _database()
              .customSelect(
                '''
                SELECT n.archive_sha256, n.kind, n.name, n.path, n.detail FROM search_names n
                WHERE n.name LIKE ?1 ESCAPE '\\' AND $where LIMIT ?2
              ''',
                variables: [Variable.withString('${_escapeLike(prefix)}%'), Variable.withInt(limit), ...scope],
              )
              .get();
    return [
      for (final r in rows)
        NameRowIn(
          archiveSha256: r.read<String>('archive_sha256'),
          kind: r.read<int>('kind'),
          name: r.read<String>('name'),
          path: r.read<String>('path'),
          detail: r.readNullable<String>('detail'),
        ),
    ];
  }

  static String _escapeLike(String s) => s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

  /// SHA-256 of [sha256] and of every archive nested in it (any depth, any of its locations).
  Future<Set<String>> withNested(String sha256) async {
    final rows = await _database()
        .customSelect(
          '''
          WITH RECURSIVE below(id) AS (
            SELECT l.id FROM archive_locations l JOIN archives a ON a.id = l.archive_id WHERE a.sha256 = ?1
            UNION SELECT c.id FROM archive_locations c JOIN below b ON c.parent_id = b.id
          )
          SELECT DISTINCT a.sha256 FROM below b JOIN archive_locations l ON l.id = b.id JOIN archives a ON a.id = l.archive_id
        ''',
          variables: [Variable.withString(sha256)],
        )
        .get();
    return {sha256, for (final r in rows) r.read<String>('sha256')};
  }

  /// How many archives of [archives] (`null` = the inventory) are in the search index.
  Future<SearchCoverageIn> coverage(Set<String>? archives) async {
    final filter = archives == null
        ? 'SELECT sha256 FROM archives'
        : 'SELECT value FROM json_each(?1) WHERE value IN (SELECT sha256 FROM archives)';
    final row = await _database()
        .customSelect(
          '''
          SELECT (SELECT COUNT(*) FROM ($filter)) AS total,
            (SELECT COUNT(*) FROM indexed_archives WHERE sha256 IN ($filter)) AS indexed
        ''',
          variables: [if (archives != null) Variable.withString(jsonEncode(archives.toList()))],
        )
        .getSingle();
    return SearchCoverageIn(archiveCount: row.read<int>('total'), indexedCount: row.read<int>('indexed'));
  }

  /// Documents containing every fragment (all documents without one) in [archives] (`null` = the inventory) or,
  /// with [entryName], in that file of the single archive (a nested class: the source of its top-level class).
  /// Constants of classes whose source is decompiled are left out (the source replaces them). Sorted by archive
  /// and entry name; without text.
  Future<List<DocRefIn>> docCandidates({
    required List<String> fragments,
    Set<String>? archives,
    String? entryName,
  }) async {
    final match = ftsQuery(fragments);
    // Every variable is referenced (SQLite refuses to bind one the statement doesn't have).
    final variables = <Variable<Object>>[
      Variable.withString(match ?? ''),
      Variable.withString(jsonEncode(archives?.toList() ?? const <String>[])),
      Variable.withString(entryName ?? ''),
    ];
    final scope = archives == null
        ? "?2 <> '' AND d.archive_sha256 IN (SELECT sha256 FROM archives)"
        : 'd.archive_sha256 IN (SELECT value FROM json_each(?2))';
    final entry = entryName == null
        ? "AND ?3 = ''"
        : '''AND (d.entry_name = ?3 OR (d.kind = ${SearchSchema.docConstants} AND d.group_entry = ?3)
              OR d.entry_name = (SELECT g.group_entry FROM search_docs g
                WHERE g.archive_sha256 = d.archive_sha256 AND g.entry_name = ?3 AND g.kind = ${SearchSchema.docConstants}))''';
    final rows = await _database().customSelect('''
          SELECT d.id, d.archive_sha256, d.entry_name, d.kind FROM ${match == null ? 'search_docs d' : 'search_docs_fts f JOIN search_docs d ON d.id = f.rowid'}
          WHERE ${match == null ? "?1 = ''" : 'search_docs_fts MATCH ?1'} AND $scope $entry
            AND NOT (d.kind = ${SearchSchema.docConstants} AND EXISTS (
              SELECT 1 FROM search_docs s WHERE s.archive_sha256 = d.archive_sha256 AND s.entry_name = d.group_entry
                AND s.kind = ${SearchSchema.docSource}))
          ORDER BY d.archive_sha256, d.entry_name
        ''', variables: variables).get();
    return [
      for (final r in rows)
        DocRefIn(
          id: r.read<int>('id'),
          archiveSha256: r.read<String>('archive_sha256'),
          entryName: r.read<String>('entry_name'),
          kind: r.read<int>('kind'),
        ),
    ];
  }

  /// Texts of the documents [ids] (decompiled sources from the cache), by id.
  Future<Map<int, String>> docTexts(List<int> ids) async {
    if (ids.isEmpty) return const {};
    final rows = await _database()
        .customSelect(
          '''
          SELECT d.id, COALESCE(d.content, c.source, '') AS text FROM search_docs d
          LEFT JOIN decompiled_classes c ON d.kind = ${SearchSchema.docSource}
            AND c.archive_sha256 = d.archive_sha256 AND c.entry_name = d.entry_name
          WHERE d.id IN (SELECT value FROM json_each(?1))
        ''',
          variables: [Variable.withString(jsonEncode(ids))],
        )
        .get();
    return {for (final r in rows) r.read<int>('id'): r.read<String>('text')};
  }

  /// The searchable text of a file that isn't in the index (its archive isn't indexed): a text entry as text, a
  /// class file as its string constants and member names; `null` for binaries and unknown entries.
  Future<({String text, int kind})?> readFile(String sha256, String entryName) async {
    final content = await _inspection.loadContent(sha256);
    final entry = content.entries.where((e) => e.name == entryName && !e.isDirectory).firstOrNull;
    if (entry == null) return null;
    final isClass = entryName.endsWith('.class');
    if (!isClass && !SearchDataBuilder.mayBeText(entryName)) return null;
    final read = await _inspection.readEntry(
      sha256,
      entry.index,
      entry.name,
      maxBytes: isClass ? 64 * 1024 * 1024 : SearchDataBuilder.maxTextBytes,
    );
    if (!isClass) {
      final text = SearchDataBuilder.decodeText(read.bytes);
      return text == null ? null : (text: text, kind: SearchSchema.docText);
    }
    final builder = SearchDataBuilder([entryName])..addClass(entryName, ClassFileParser.parseReferences(read.bytes));
    final doc = builder.docs.firstOrNull;
    return (text: doc == null ? '' : doc[3]! as String, kind: SearchSchema.docConstants);
  }
}

final searchServiceProvider = Provider<SearchService>(
  (Ref ref) => SearchService(ref.watch(workspaceStoreServiceProvider), ref.watch(inspectionServiceProvider)),
);
