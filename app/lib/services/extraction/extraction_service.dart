import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/extraction/extraction_in.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_isolate_runner.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

/// Extracts the scanned archives of the open workspace into `<workspace>/extracted/<sha256>/` (F2) in a
/// background isolate and records every written entry (original name ↔ disk path) in its DB.
///
/// Incremental: archives already extracted (same SHA-256) are skipped, so a run after a rescan only
/// writes new or changed archives, and a cancelled run keeps everything finished so far. Folders and
/// rows of archives that are no longer in the inventory are removed at the start of a run.
final class ExtractionService {
  /// `Findings.source` of extraction findings.
  static const findingSource = 'extract';

  /// Folder below the workspace (arc42 §5.3).
  static const directoryName = 'extracted';

  final WorkspaceStoreService _workspaces;
  final ExtractionIsolateRunner _runner;

  /// [runner] is replaceable in tests.
  const ExtractionService(this._workspaces, {this._runner = const ExtractionIsolateRunner()});

  /// Extracts every archive that isn't extracted yet. Returns `false` if the run was cancelled (via
  /// [cancel], or because another workspace was opened meanwhile), `true` once all archives were
  /// processed. A full disk fails the run (`FileSystemException`); finished archives stay stored.
  Future<bool> extract({
    required void Function(ExtractProgressIn progress) onProgress,
    Future<void>? cancel,
    DateTime? now,
  }) async {
    final database = _workspaces.database;
    final workspacePath = _workspaces.currentPath;
    if (database == null || workspacePath == null) throw StateError('No workspace is open');

    await database.transaction(() async {
      await database.customStatement(
        'DELETE FROM extracted_archives WHERE sha256 NOT IN (SELECT sha256 FROM archives)',
      );
      await database.customStatement(
        'DELETE FROM findings WHERE archive_sha256 IS NOT NULL AND archive_sha256 NOT IN (SELECT sha256 FROM archives)',
      );
    });
    final keep = {for (final row in await database.select(database.extractedArchives).get()) row.sha256};
    final tasks = await _plan(database, workspacePath);
    if (tasks.isEmpty) return true;

    // Stops the isolate when storing fails or the workspace was switched.
    final abort = Completer<void>();
    Object? storeError;
    StackTrace? storeStackTrace;
    var pending = Future<void>.value();

    void onArchive(ExtractedArchiveIn archive) {
      pending = pending.then((_) async {
        if (abort.isCompleted) return;
        if (!identical(_workspaces.database, database)) {
          abort.complete();
          return;
        }
        try {
          await _store(database, archive, (now ?? DateTime.now()).toUtc());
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
        tasks: tasks,
        root: p.join(workspacePath, directoryName),
        keep: keep,
        onArchive: onArchive,
        onProgress: onProgress,
        cancel: Future.any([?cancel, abort.future]),
      );
    } finally {
      await pending;
    }
    if (storeError case final error?) Error.throwWithStackTrace(error, storeStackTrace!);
    return result != null && !abort.isCompleted && identical(_workspaces.database, database);
  }

  /// Aggregates of the stored extraction state of the open workspace.
  Future<ExtractionSummaryIn> loadSummary() async {
    final database = _workspaces.database;
    final workspacePath = _workspaces.currentPath;
    if (database == null || workspacePath == null) throw StateError('No workspace is open');

    final unique = await database.customSelect('SELECT COUNT(*) AS n FROM archives').getSingle();
    final extracted = await database.customSelect('''
      SELECT COUNT(*) AS n, COALESCE(SUM(e.file_count), 0) AS files, COALESCE(SUM(e.byte_count), 0) AS bytes,
        COALESCE(SUM(e.problem_count), 0) AS problems
      FROM extracted_archives e WHERE e.sha256 IN (SELECT sha256 FROM archives)
    ''').getSingle();
    return ExtractionSummaryIn(
      directory: p.join(workspacePath, directoryName),
      uniqueArchiveCount: unique.read<int>('n'),
      extractedArchiveCount: extracted.read<int>('n'),
      fileCount: extracted.read<int>('files'),
      byteCount: extracted.read<int>('bytes'),
      problemCount: extracted.read<int>('problems'),
    );
  }

  /// One task per archive that isn't extracted yet, from its shallowest location, parents first.
  ///
  /// Archives on disk are read from their file. Nested ones are read from their parent's extracted
  /// entry: looked up in the DB if the parent was extracted before, otherwise resolved by the isolate
  /// once it has written the parent in this run.
  static Future<List<ExtractTaskIn>> _plan(WorkspaceDatabase database, String workspacePath) async {
    final rows = await database.customSelect('''
      SELECT a.sha256, l.path, l.depth, pl.path AS parent_path, pa.sha256 AS parent_sha256,
        (SELECT 1 FROM extracted_archives x WHERE x.sha256 = pa.sha256) AS parent_extracted
      FROM archives a
      JOIN archive_locations l ON l.archive_id = a.id
      LEFT JOIN archive_locations pl ON pl.id = l.parent_id
      LEFT JOIN archives pa ON pa.id = pl.archive_id
      WHERE a.sha256 NOT IN (SELECT sha256 FROM extracted_archives)
      ORDER BY l.depth, a.id, l.id
    ''').get();

    final tasks = <ExtractTaskIn>[];
    final planned = <String>{};
    for (final row in rows) {
      final sha256 = row.read<String>('sha256');
      if (!planned.add(sha256)) continue;
      final path = row.read<String>('path');
      final parentPath = row.readNullable<String>('parent_path');
      final parentSha256 = row.readNullable<String>('parent_sha256');
      if (parentPath == null || parentSha256 == null) {
        tasks.add(ExtractTaskIn(sha256: sha256, displayPath: path, sourcePath: path));
        continue;
      }

      final entryName = path.substring(parentPath.length + 2);
      if (row.readNullable<int>('parent_extracted') == null) {
        tasks.add(ExtractTaskIn(sha256: sha256, displayPath: path, parentSha256: parentSha256, entryName: entryName));
        continue;
      }
      final entry =
          await (database.select(database.extractedEntries)
                ..where((t) => t.archiveSha256.equals(parentSha256) & t.name.equals(entryName))
                ..orderBy([(t) => OrderingTerm.asc(t.id)])
                ..limit(1))
              .getSingleOrNull();
      final diskPath = entry == null ? null : entry.diskPath ?? entry.name;
      tasks.add(
        ExtractTaskIn(
          sha256: sha256,
          displayPath: path,
          // No entry: the parent's entry could not be written; the task is skipped and stays pending.
          sourcePath: diskPath == null
              ? null
              : p.joinAll([workspacePath, directoryName, parentSha256, ...diskPath.split('/')]),
          parentSha256: parentSha256,
          entryName: entryName,
        ),
      );
    }
    return tasks;
  }

  static Future<void> _store(WorkspaceDatabase database, ExtractedArchiveIn archive, DateTime at) {
    return database.transaction(() async {
      await (database.delete(database.extractedArchives)..where((t) => t.sha256.equals(archive.sha256))).go();
      await (database.delete(
        database.findings,
      )..where((t) => t.source.equals(findingSource) & t.archiveSha256.equals(archive.sha256))).go();
      await database.batch((batch) {
        if (archive.extracted) {
          batch.insert(
            database.extractedArchives,
            ExtractedArchivesCompanion.insert(
              sha256: archive.sha256,
              fileCount: archive.fileCount,
              byteCount: archive.byteCount,
              problemCount: archive.problemCount,
              extractedAt: at,
            ),
          );
          batch.insertAll(database.extractedEntries, [
            for (final e in archive.entries)
              ExtractedEntriesCompanion.insert(
                archiveSha256: archive.sha256,
                name: e.name,
                diskPath: Value(e.diskPath),
                isDirectory: e.isDirectory,
                size: e.size,
                crc32: e.crc32,
                verified: e.verified,
              ),
          ]);
        }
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
    });
  }
}

final extractionServiceProvider = Provider<ExtractionService>(
  (Ref ref) => ExtractionService(ref.watch(workspaceStoreServiceProvider)),
);
