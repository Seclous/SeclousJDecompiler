import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/search/search_schema.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/xref/xref_in.dart';
import 'package:seclous_jdecompiler/services/xref/xref_isolate_runner.dart';

export 'package:seclous_jdecompiler/services/xref/xref_in.dart';

/// The cross-reference index of the open workspace (F6): builds it from the class files of the scanned
/// archives in a background isolate and answers "used by", "uses", archive dependencies and unresolved
/// references from the workspace DB.
///
/// Incremental like the extraction: archives already indexed (same SHA-256) are skipped, every archive is
/// stored as soon as it is read (a cancelled run keeps them), and archives that left the inventory are
/// dropped at the start of a run. Archive dependencies and unresolved references are recomputed at the
/// end of every run that changed the index. Queries only return archives of the current inventory.
final class XrefService {
  /// `Findings.source` of index findings.
  static const findingSource = 'index';

  /// Below `<workspace>/tmp/`: large nested archives decompressed while indexing, deleted right after.
  static const tempDirectory = 'index';

  /// Default maximum rows of the list queries.
  static const defaultLimit = 2000;

  /// Kinds stored in `xref_refs.kind` (see [RefKindIn]).
  static const kindType = RefKindIn.type;
  static const kindField = RefKindIn.field;
  static const kindMethod = RefKindIn.method;
  static const kindImplicitType = RefKindIn.implicitType;

  final WorkspaceStoreService _workspaces;
  final XrefIsolateRunner _runner;

  /// [runner] is replaceable in tests.
  const XrefService(this._workspaces, {this._runner = const XrefIsolateRunner()});

  ({WorkspaceDatabase database, String path}) _open() {
    final database = _workspaces.database;
    final path = _workspaces.currentPath;
    if (database == null || path == null) throw StateError('No workspace is open');
    return (database: database, path: path);
  }

  /// Indexes every archive that isn't indexed yet. Returns `false` if the run was cancelled (via
  /// [cancel], or because another workspace was opened meanwhile), `true` once all archives were processed.
  Future<bool> index({
    required void Function(IndexProgressIn progress) onProgress,
    Future<void>? cancel,
    DateTime? now,
  }) async {
    final (:database, :path) = _open();

    var changed = false;
    await database.transaction(() async {
      final stale = await database
          .customSelect('SELECT COUNT(*) AS n FROM indexed_archives WHERE sha256 NOT IN (SELECT sha256 FROM archives)')
          .getSingle();
      if (stale.read<int>('n') > 0) {
        changed = true;
        for (final table in const ['search_names', 'search_docs']) {
          await database.customStatement(
            'DELETE FROM $table WHERE archive_sha256 IN '
            '(SELECT sha256 FROM indexed_archives WHERE sha256 NOT IN (SELECT sha256 FROM archives))',
          );
        }
        await database.customStatement(
          'DELETE FROM indexed_archives WHERE sha256 NOT IN (SELECT sha256 FROM archives)',
        );
      }
      await database.customStatement(
        'DELETE FROM findings WHERE archive_sha256 IS NOT NULL AND archive_sha256 NOT IN (SELECT sha256 FROM archives)',
      );
    });

    final roots = await _plan(database);
    if (roots.isEmpty) {
      if (changed) await _derive(database);
      return true;
    }

    // Stops the isolate when storing fails or the workspace was switched.
    final abort = Completer<void>();
    Object? storeError;
    StackTrace? storeStackTrace;
    var pending = Future<void>.value();

    void onArchive(IndexedArchiveIn archive) {
      pending = pending.then((_) async {
        if (abort.isCompleted) return;
        if (!identical(_workspaces.database, database)) {
          abort.complete();
          return;
        }
        try {
          await _store(database, archive, (now ?? DateTime.now()).toUtc());
          changed = true;
        } catch (e, st) {
          storeError = e;
          storeStackTrace = st;
          abort.complete();
        }
      });
    }

    final int? result;
    try {
      result = await _runner.run(
        roots: roots,
        tempDirectory: p.join(path, ScanService.tempDirectory, tempDirectory),
        onArchive: onArchive,
        onProgress: onProgress,
        cancel: Future.any([?cancel, abort.future]),
      );
    } finally {
      await pending;
      // Dependencies and unresolved references match the stored classes, also after a cancel.
      if (changed && storeError == null && identical(_workspaces.database, database)) await _derive(database);
    }
    if (storeError case final error?) Error.throwWithStackTrace(error, storeStackTrace!);
    return result != null && !abort.isCompleted && identical(_workspaces.database, database);
  }

  /// Archives to index (from their shallowest location) as a tree of the locations needed to reach them,
  /// so that every container is opened only once.
  static Future<List<IndexNodeIn>> _plan(WorkspaceDatabase database) async {
    final rows = await database.customSelect('''
      SELECT l.id, l.parent_id, l.path, a.sha256, a.size,
        a.sha256 IN (SELECT sha256 FROM indexed_archives) AS indexed
      FROM archive_locations l JOIN archives a ON a.id = l.archive_id
      ORDER BY l.depth, l.id
    ''').get();

    final marked = <int>{};
    final seen = <String>{};
    final children = <int?, List<QueryRow>>{};
    for (final row in rows) {
      final sha256 = row.read<String>('sha256');
      if (!row.read<bool>('indexed') && seen.add(sha256)) marked.add(row.read<int>('id'));
      children.putIfAbsent(row.readNullable<int>('parent_id'), () => []).add(row);
    }
    if (marked.isEmpty) return const [];

    IndexNodeIn? build(QueryRow row, String? parentPath) {
      final id = row.read<int>('id');
      final path = row.read<String>('path');
      final nested = [for (final child in children[id] ?? const <QueryRow>[]) ?build(child, path)];
      final index = marked.contains(id);
      if (!index && nested.isEmpty) return null;
      return IndexNodeIn(
        sha256: row.read<String>('sha256'),
        displayPath: path,
        filePath: parentPath == null ? path : null,
        entryName: parentPath == null ? null : path.substring(parentPath.length + 2),
        size: row.read<int>('size'),
        index: index,
        children: nested,
      );
    }

    return [for (final root in children[null] ?? const <QueryRow>[]) ?build(root, null)];
  }

  static Future<void> _store(WorkspaceDatabase database, IndexedArchiveIn archive, DateTime at) {
    return database.transaction(() async {
      await database.customStatement('DELETE FROM indexed_archives WHERE sha256 = ?', [archive.sha256]);
      await database.customStatement('DELETE FROM search_names WHERE archive_sha256 = ?', [archive.sha256]);
      await database.customStatement('DELETE FROM search_docs WHERE archive_sha256 = ?', [archive.sha256]);
      await database.customStatement('DELETE FROM findings WHERE source = ? AND archive_sha256 = ?', [
        findingSource,
        archive.sha256,
      ]);
      if (archive.indexed) {
        await database
            .into(database.indexedArchives)
            .insert(
              IndexedArchivesCompanion.insert(
                sha256: archive.sha256,
                classCount: archive.classCount,
                refCount: archive.refCount,
                indexedAt: at,
              ),
            );
        await database.customStatement(
          '''
          INSERT OR IGNORE INTO xref_names (name, platform)
          SELECT json_extract(value, '\$[0]'), json_extract(value, '\$[1]') FROM json_each(?)
        ''',
          [archive.namesJson],
        );
        await database.customStatement(
          'CREATE TEMP TABLE IF NOT EXISTS xref_map (local INTEGER PRIMARY KEY, id INTEGER NOT NULL)',
        );
        await database.customStatement('DELETE FROM temp.xref_map');
        await database.customStatement(
          '''
          INSERT INTO temp.xref_map (local, id)
          SELECT j.key, n.id FROM json_each(?) j JOIN xref_names n ON n.name = json_extract(j.value, '\$[0]')
        ''',
          [archive.namesJson],
        );
        final base =
            (await database.customSelect('SELECT COALESCE(MAX(id), 0) + 1 AS base FROM xref_classes').getSingle())
                .read<int>('base');
        await database.customStatement(
          '''
          INSERT INTO xref_classes (id, archive_sha256, entry_name, name_id, access_flags, major)
          SELECT ? + j.key, ?, json_extract(j.value, '\$[0]'), m.id, json_extract(j.value, '\$[2]'),
            json_extract(j.value, '\$[3]')
          FROM json_each(?) j JOIN temp.xref_map m ON m.local = json_extract(j.value, '\$[1]')
        ''',
          [base, archive.sha256, archive.classesJson],
        );
        await database.customStatement(
          '''
          INSERT INTO xref_refs (class_id, kind, owner_id, name_id, descriptor_id, use_count, flags)
          SELECT ? + json_extract(j.value, '\$[0]'), json_extract(j.value, '\$[1]'), o.id, COALESCE(n.id, 0),
            COALESCE(d.id, 0), COALESCE(json_extract(j.value, '\$[5]'), 1), COALESCE(json_extract(j.value, '\$[6]'), 0)
          FROM json_each(?) j
          JOIN temp.xref_map o ON o.local = json_extract(j.value, '\$[2]')
          LEFT JOIN temp.xref_map n ON n.local = json_extract(j.value, '\$[3]')
          LEFT JOIN temp.xref_map d ON d.local = json_extract(j.value, '\$[4]')
        ''',
          [base, archive.refsJson],
        );
        await database.customStatement(
          '''
          INSERT INTO xref_config_links (archive_sha256, entry_name, line, from_name_id, to_name_id)
          SELECT ?, json_extract(j.value, '\$[0]'), json_extract(j.value, '\$[1]'), f.id, t.id
          FROM json_each(?) j
          JOIN temp.xref_map f ON f.local = json_extract(j.value, '\$[2]')
          JOIN temp.xref_map t ON t.local = json_extract(j.value, '\$[3]')
        ''',
          [archive.sha256, archive.configLinksJson],
        );
        await database.customStatement(
          '''
          INSERT INTO search_names (archive_sha256, kind, name, path, detail)
          SELECT ?, json_extract(value, '\$[0]'), json_extract(value, '\$[1]'), json_extract(value, '\$[2]'),
            json_extract(value, '\$[3]')
          FROM json_each(?)
        ''',
          [archive.sha256, archive.searchNamesJson],
        );
        await database.customStatement(
          '''
          INSERT INTO search_docs (archive_sha256, entry_name, kind, group_entry, content)
          SELECT ?, json_extract(value, '\$[0]'), json_extract(value, '\$[1]'), json_extract(value, '\$[2]'),
            json_extract(value, '\$[3]')
          FROM json_each(?)
        ''',
          [archive.sha256, archive.searchDocsJson],
        );
        // Sources decompiled before the archive was indexed (the delete above dropped them).
        await database.customStatement(
          '''
          INSERT INTO search_docs (archive_sha256, entry_name, kind, group_entry)
          SELECT archive_sha256, entry_name, ${SearchSchema.docSource}, entry_name FROM decompiled_classes
          WHERE archive_sha256 = ? AND source IS NOT NULL
        ''',
          [archive.sha256],
        );
      }
      if (archive.findings.isNotEmpty) {
        await database.batch((batch) {
          batch.insertAll(database.findings, [
            for (final f in archive.findings)
              FindingsCompanion.insert(
                source: findingSource,
                kind: f.kind.name,
                path: f.path,
                detail: Value(f.detail),
                createdAt: at,
                archiveSha256: Value(archive.sha256),
              ),
          ]);
        });
      }
    });
  }

  /// Recomputes archive dependencies (F6.3) and unresolved references (F6.4) from the stored references.
  ///
  /// A reference to a class the referencing archive defines itself is internal. Otherwise it counts for
  /// every other archive defining the class; if none does and the class is not part of the JDK, it is
  /// unresolved.
  static Future<void> _derive(WorkspaceDatabase database) => database.transaction(() async {
    await database.customStatement('DELETE FROM xref_archive_deps');
    await database.customStatement('''
      INSERT INTO xref_archive_deps (from_sha256, to_sha256, ref_count, class_count)
      SELECT c.archive_sha256, d.archive_sha256, COUNT(*), COUNT(DISTINCT r.owner_id)
      FROM xref_refs r
      JOIN xref_classes c ON c.id = r.class_id
      JOIN xref_classes d ON d.name_id = r.owner_id AND d.archive_sha256 <> c.archive_sha256
      WHERE r.kind <> $kindImplicitType AND NOT EXISTS (
        SELECT 1 FROM xref_classes s WHERE s.name_id = r.owner_id AND s.archive_sha256 = c.archive_sha256
      )
      GROUP BY c.archive_sha256, d.archive_sha256
    ''');
    await database.customStatement('DELETE FROM xref_unresolved');
    await database.customStatement('''
      INSERT INTO xref_unresolved (archive_sha256, name_id, ref_count)
      SELECT c.archive_sha256, r.owner_id, COUNT(*)
      FROM xref_refs r
      JOIN xref_classes c ON c.id = r.class_id
      JOIN xref_names n ON n.id = r.owner_id
      WHERE r.kind <> $kindImplicitType AND n.platform = 0 AND NOT EXISTS (SELECT 1 FROM xref_classes d WHERE d.name_id = r.owner_id)
      GROUP BY c.archive_sha256, r.owner_id
    ''');
  });

  // ----- queries -----

  /// Display path of the shallowest location of the archive whose SHA-256 is in column [column].
  static String _pathOf(String column) =>
      '(SELECT pl.path FROM archive_locations pl JOIN archives pa ON pa.id = pl.archive_id '
      'WHERE pa.sha256 = $column ORDER BY pl.depth, pl.id LIMIT 1)';

  /// Aggregates of the stored index.
  Future<XrefSummaryIn> loadSummary() async {
    final (:database, path: _) = _open();
    final unique = await database.customSelect('SELECT COUNT(*) AS n FROM archives').getSingle();
    final indexed = await database.customSelect('''
      SELECT COUNT(*) AS n, COALESCE(SUM(class_count), 0) AS classes, COALESCE(SUM(ref_count), 0) AS refs,
        MAX(indexed_at) AS at
      FROM indexed_archives WHERE sha256 IN (SELECT sha256 FROM archives)
    ''').getSingle();
    final deps = await database.customSelect('''
      SELECT COUNT(*) AS n FROM xref_archive_deps
      WHERE from_sha256 IN (SELECT sha256 FROM archives) AND to_sha256 IN (SELECT sha256 FROM archives)
    ''').getSingle();
    final unresolved = await database.customSelect('''
      SELECT COUNT(DISTINCT name_id) AS n FROM xref_unresolved WHERE archive_sha256 IN (SELECT sha256 FROM archives)
    ''').getSingle();
    final at = indexed.readNullable<String>('at');
    return XrefSummaryIn(
      uniqueArchiveCount: unique.read<int>('n'),
      indexedArchiveCount: indexed.read<int>('n'),
      classCount: indexed.read<int>('classes'),
      refCount: indexed.read<int>('refs'),
      dependencyCount: deps.read<int>('n'),
      unresolvedCount: unresolved.read<int>('n'),
      indexedAt: at == null ? null : DateTime.parse(at),
    );
  }

  /// Classes referencing class [className] (internal name), or its member [memberName] /
  /// [memberDescriptor] of [memberKind] when given; at most [limit], by class name. A member's own class is
  /// among its users when it uses the member itself (private helpers); a class is never listed as its own user.
  /// For a member, [ClassUsageIn.useCount] says how often each class uses it.
  Future<List<ClassUsageIn>> usedBy(
    String className, {
    MemberRefKindIn? memberKind,
    String? memberName,
    String? memberDescriptor,
    int limit = defaultLimit,
  }) async {
    final (:database, path: _) = _open();
    final member = memberKind != null && memberName != null && memberDescriptor != null;
    final rows = await database
        .customSelect(
          '''
          SELECT c.archive_sha256, c.entry_name, cn.name AS class_name, ${_pathOf('c.archive_sha256')} AS archive_path,
            ${member ? 'SUM(r.use_count)' : '1'} AS use_count
          FROM xref_refs r
          JOIN xref_classes c ON c.id = r.class_id
          JOIN xref_names cn ON cn.id = c.name_id
          WHERE r.owner_id = (SELECT id FROM xref_names WHERE name = ?1)
            ${member ? 'AND r.kind = ?2 AND r.name_id = (SELECT id FROM xref_names WHERE name = ?3) '
                    'AND r.descriptor_id = (SELECT id FROM xref_names WHERE name = ?4)' : ''}
            ${member ? '' : 'AND c.name_id <> r.owner_id AND r.kind <> $kindImplicitType'}
          GROUP BY c.id
          HAVING archive_path IS NOT NULL
          ORDER BY cn.name, archive_path
          LIMIT ?5
        ''',
          variables: [
            Variable.withString(className),
            Variable.withInt(memberKind == MemberRefKindIn.field ? kindField : kindMethod),
            Variable.withString(memberName ?? ''),
            Variable.withString(memberDescriptor ?? ''),
            Variable.withInt(limit),
          ],
        )
        .get();
    return [
      for (final row in rows)
        ClassUsageIn(
          archiveSha256: row.read<String>('archive_sha256'),
          archivePath: row.read<String>('archive_path'),
          entryName: row.read<String>('entry_name'),
          className: row.read<String>('class_name'),
          useCount: row.read<int>('use_count'),
        ),
    ];
  }

  /// Fields and methods the class [entryName] of archive [sha256] and its nested classes reference whose owner
  /// a scanned archive defines (the archive itself first), distinct, by owner and name, its own members included.
  Future<List<MemberReferenceIn>> memberReferences(String sha256, String entryName) async {
    final (:database, path: _) = _open();
    final rows = await database
        .customSelect(
          '''
          SELECT o.name AS owner, u.kind, mn.name AS name, md.name AS descriptor,
            d.archive_sha256 AS def_sha256, d.entry_name AS def_entry, ${_pathOf('d.archive_sha256')} AS def_path
          FROM (
            SELECT DISTINCT r.owner_id, r.kind, r.name_id, r.descriptor_id,
              (SELECT x.id FROM xref_classes x WHERE x.name_id = r.owner_id
                 AND x.archive_sha256 IN (SELECT sha256 FROM archives)
               ORDER BY x.archive_sha256 = ?1 DESC, x.id LIMIT 1) AS def_id
            FROM xref_classes c
            JOIN xref_refs r ON r.class_id = c.id
            WHERE c.archive_sha256 = ?1
              AND (c.entry_name = ?2 OR substr(c.entry_name, 1, length(?3)) = ?3)
              AND r.kind IN (?4, ?5)
          ) u
          JOIN xref_classes d ON d.id = u.def_id
          JOIN xref_names o ON o.id = u.owner_id
          JOIN xref_names mn ON mn.id = u.name_id
          JOIN xref_names md ON md.id = u.descriptor_id
          ORDER BY o.name, mn.name, md.name
        ''',
          variables: [
            Variable.withString(sha256),
            Variable.withString(entryName),
            Variable.withString('${entryName.replaceAll(RegExp(r'\.class$'), '')}\$'),
            Variable.withInt(kindField),
            Variable.withInt(kindMethod),
          ],
        )
        .get();
    return [
      for (final row in rows)
        if (row.readNullable<String>('def_path') case final path?)
          MemberReferenceIn(
            ownerClass: row.read<String>('owner'),
            kind: row.read<int>('kind') == kindField ? MemberRefKindIn.field : MemberRefKindIn.method,
            name: row.read<String>('name'),
            descriptor: row.read<String>('descriptor'),
            archiveSha256: row.read<String>('def_sha256'),
            archivePath: path,
            entryName: row.read<String>('def_entry'),
          ),
    ];
  }

  /// Classes the class [entryName] of archive [sha256] references, by name, with an archive defining
  /// each (the archive itself if it does). [withNested] adds the references of its nested classes
  /// (`A$B.class` for `A.class`), as shown together in one decompiled source.
  Future<List<ClassDependencyIn>> uses(String sha256, String entryName, {bool withNested = false}) async {
    final (:database, path: _) = _open();
    final rows = await database
        .customSelect(
          '''
          SELECT u.name, u.platform, u.refs, d.archive_sha256 AS def_sha256, d.entry_name AS def_entry,
            ${_pathOf('d.archive_sha256')} AS def_path
          FROM (
            SELECT n.name, n.platform, COUNT(*) AS refs,
              (SELECT x.id FROM xref_classes x WHERE x.name_id = r.owner_id
                 AND x.archive_sha256 IN (SELECT sha256 FROM archives)
               ORDER BY x.archive_sha256 = c.archive_sha256 DESC, x.id LIMIT 1) AS def_id
            FROM xref_classes c
            JOIN xref_refs r ON r.class_id = c.id
            JOIN xref_names n ON n.id = r.owner_id
            WHERE c.archive_sha256 = ?1
              AND (c.entry_name = ?2 OR (?3 AND substr(c.entry_name, 1, length(?4)) = ?4))
              AND r.owner_id <> c.name_id -- a class doesn't use itself (only its own members are indexed)
              AND r.kind <> $kindImplicitType
            GROUP BY r.owner_id
          ) u
          LEFT JOIN xref_classes d ON d.id = u.def_id
          ORDER BY u.name
        ''',
          variables: [
            Variable.withString(sha256),
            Variable.withString(entryName),
            Variable.withBool(withNested),
            Variable.withString('${entryName.replaceAll(RegExp(r'\.class$'), '')}\$'),
          ],
        )
        .get();
    return [
      for (final row in rows)
        ClassDependencyIn(
          className: row.read<String>('name'),
          refCount: row.read<int>('refs'),
          platform: row.read<bool>('platform'),
          archiveSha256: row.readNullable<String>('def_sha256'),
          archivePath: row.readNullable<String>('def_path'),
          entryName: row.readNullable<String>('def_entry'),
        ),
    ];
  }

  /// `true` if the archive [sha256] is in the index.
  Future<bool> isIndexed(String sha256) async {
    final (:database, path: _) = _open();
    final row = await database
        .customSelect('SELECT 1 FROM indexed_archives WHERE sha256 = ?', variables: [Variable.withString(sha256)])
        .getSingleOrNull();
    return row != null;
  }

  /// Every indexed archive of the inventory and the dependencies between them.
  Future<DependencyGraphIn> loadGraph() async {
    final (:database, path: _) = _open();
    final nodes = await database.customSelect('''
      SELECT a.sha256, a.kind, i.class_count, ${_pathOf('a.sha256')} AS path, COALESCE(u.n, 0) AS unresolved
      FROM indexed_archives i
      JOIN archives a ON a.sha256 = i.sha256
      LEFT JOIN (SELECT archive_sha256, COUNT(*) AS n FROM xref_unresolved GROUP BY archive_sha256) u
        ON u.archive_sha256 = a.sha256
      ORDER BY path
    ''').get();
    final edges = await database.customSelect('''
      SELECT from_sha256, to_sha256, ref_count, class_count FROM xref_archive_deps
      WHERE from_sha256 IN (SELECT sha256 FROM indexed_archives WHERE sha256 IN (SELECT sha256 FROM archives))
        AND to_sha256 IN (SELECT sha256 FROM indexed_archives WHERE sha256 IN (SELECT sha256 FROM archives))
    ''').get();
    return DependencyGraphIn(
      nodes: [
        for (final row in nodes)
          ArchiveNodeIn(
            sha256: row.read<String>('sha256'),
            path: row.read<String>('path'),
            kind: row.read<String>('kind'),
            classCount: row.read<int>('class_count'),
            unresolvedCount: row.read<int>('unresolved'),
          ),
      ],
      edges: [
        for (final row in edges)
          ArchiveEdgeIn(
            fromSha256: row.read<String>('from_sha256'),
            toSha256: row.read<String>('to_sha256'),
            refCount: row.read<int>('ref_count'),
            classCount: row.read<int>('class_count'),
          ),
      ],
    );
  }

  /// Unresolved classes referenced by archive [sha256], or by any archive (most references first).
  Future<List<UnresolvedClassIn>> loadUnresolved({String? sha256, int limit = defaultLimit}) async {
    final (:database, path: _) = _open();
    final rows = await database
        .customSelect(
          '''
          SELECT n.name, SUM(u.ref_count) AS refs, COUNT(*) AS archives
          FROM xref_unresolved u JOIN xref_names n ON n.id = u.name_id
          WHERE u.archive_sha256 IN (SELECT sha256 FROM archives) ${sha256 == null ? '' : 'AND u.archive_sha256 = ?2'}
          GROUP BY u.name_id
          ORDER BY refs DESC, n.name
          LIMIT ?1
        ''',
          variables: [Variable.withInt(limit), if (sha256 != null) Variable.withString(sha256)],
        )
        .get();
    return [
      for (final row in rows)
        UnresolvedClassIn(
          className: row.read<String>('name'),
          refCount: row.read<int>('refs'),
          archiveCount: row.read<int>('archives'),
        ),
    ];
  }

  /// `workspace_meta` key of the red-flagged classes of the connection finder (F12.8): JSON list of
  /// `{"sha256", "archivePath", "entryName"}`.
  static const flaggedClassesKey = 'connectionFlags';

  /// The red-flagged classes of the open workspace, in the order they were flagged; malformed data counts as none.
  Future<List<FlaggedClassIn>> flaggedClasses() async {
    final database = _open().database;
    final row = await (database.select(
      database.workspaceMeta,
    )..where((t) => t.key.equals(flaggedClassesKey))).getSingleOrNull();
    if (row == null) return const [];
    try {
      final decoded = jsonDecode(row.value);
      return decoded is List
          ? [
              for (final e in decoded)
                if (e case {
                  'sha256': final String sha256,
                  'archivePath': final String archivePath,
                  'entryName': final String entryName,
                })
                  FlaggedClassIn(sha256: sha256, archivePath: archivePath, entryName: entryName),
            ]
          : const [];
    } on FormatException {
      return const [];
    }
  }

  /// Replaces the red-flagged classes of the open workspace.
  Future<void> saveFlaggedClasses(List<FlaggedClassIn> classes) async {
    final database = _open().database;
    final json = jsonEncode([
      for (final c in classes) {'sha256': c.sha256, 'archivePath': c.archivePath, 'entryName': c.entryName},
    ]);
    await database
        .into(database.workspaceMeta)
        .insertOnConflictUpdate(WorkspaceMetaCompanion.insert(key: flaggedClassesKey, value: json));
  }
}

final xrefServiceProvider = Provider<XrefService>((Ref ref) => XrefService(ref.watch(workspaceStoreServiceProvider)));
