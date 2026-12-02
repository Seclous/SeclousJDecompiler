import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/scan/archive_scanner.dart';
import 'package:seclous_jdecompiler/services/scan/scan_in.dart';
import 'package:seclous_jdecompiler/services/scan/scan_isolate_runner.dart';
import 'package:seclous_jdecompiler/services/scan/scan_summary_in.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

/// Scans the inputs of the open workspace in a background isolate and stores the inventory in its DB.
///
/// A scan replaces the previous scan results in one transaction once it has finished; a cancelled or
/// failed scan leaves them untouched.
final class ScanService {
  /// `Findings.source` of scan findings.
  static const findingSource = 'scan';

  /// `WorkspaceMeta` key of the time of the last completed scan (ISO-8601, UTC).
  static const lastScanKey = 'lastScanAt';

  /// Temporary files (large nested archives) live below `<workspace>/tmp/scan`, removed after the scan.
  static const tempDirectory = 'tmp';

  final WorkspaceStoreService _workspaces;
  final ScanIsolateRunner _runner;

  /// [runner] is replaceable in tests.
  const ScanService(this._workspaces, {this._runner = const ScanIsolateRunner()});

  /// Scans all inputs of the open workspace. Returns `false` if the scan was cancelled (via [cancel],
  /// or because another workspace was opened meanwhile), `true` once the results are stored.
  Future<bool> scan({
    required void Function(ScanProgressIn progress) onProgress,
    Future<void>? cancel,
    int maxDepth = ArchiveScanner.defaultMaxDepth,
    DateTime? now,
  }) async {
    final database = _workspaces.database;
    final workspacePath = _workspaces.currentPath;
    if (database == null || workspacePath == null) throw StateError('No workspace is open');

    final inputRows = await (database.select(database.inputs)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final temp = p.join(workspacePath, tempDirectory, 'scan');

    final ScanResultIn? result;
    try {
      result = await _runner.run(
        inputs: [for (final row in inputRows) ScanInputIn(id: row.id, path: row.path)],
        tempDirectory: temp,
        onProgress: onProgress,
        cancel: cancel,
        maxDepth: maxDepth,
      );
    } finally {
      await _deleteQuietly(Directory(temp));
    }

    // The workspace may have been closed or switched while the isolate was running.
    if (result == null || !identical(_workspaces.database, database)) return false;
    await _store(database, result, (now ?? DateTime.now()).toUtc());
    return true;
  }

  /// Aggregates of the stored scan results of the open workspace, with the [top] largest archives
  /// and the [top] latest findings.
  Future<ScanSummaryIn> loadSummary({int top = 5}) async {
    final database = _workspaces.database ?? (throw StateError('No workspace is open'));

    final lastScan = await (database.select(
      database.workspaceMeta,
    )..where((t) => t.key.equals(lastScanKey))).getSingleOrNull();
    final locations = await database
        .customSelect('SELECT COUNT(*) AS n, COALESCE(MAX(depth), 0) AS d FROM archive_locations')
        .getSingle();
    final archives = await database
        .customSelect('SELECT COUNT(*) AS n, COALESCE(SUM(class_count), 0) AS c FROM archives')
        .getSingle();

    final classesByMajor = <int, int>{};
    final versionRows = await database.customSelect('''
      SELECT major, SUM(n) AS n FROM (
        SELECT major, SUM(count) AS n FROM archive_class_versions GROUP BY major
        UNION ALL
        SELECT major, COUNT(*) AS n FROM loose_classes GROUP BY major
      ) GROUP BY major ORDER BY major
    ''').get();
    for (final row in versionRows) {
      classesByMajor[row.read<int>('major')] = row.read<int>('n');
    }
    final looseCount = (await database.customSelect('SELECT COUNT(*) AS n FROM loose_classes').getSingle()).read<int>(
      'n',
    );

    final findingCounts = {
      for (final row in await database.customSelect('SELECT kind, COUNT(*) AS n FROM findings GROUP BY kind').get())
        row.read<String>('kind'): row.read<int>('n'),
    };

    final largest = await database
        .customSelect(
          '''
      SELECT a.sha256, a.kind, a.size, a.class_count, a.min_class_major, a.max_class_major,
        (SELECT l.path FROM archive_locations l WHERE l.archive_id = a.id ORDER BY l.id LIMIT 1) AS first_path,
        (SELECT COUNT(*) FROM archive_locations l WHERE l.archive_id = a.id) AS location_count
      FROM archives a ORDER BY a.class_count DESC, a.size DESC, a.id LIMIT ?
    ''',
          variables: [Variable.withInt(top)],
        )
        .get();

    final latestFindings =
        await (database.select(database.findings)
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(top))
            .get();

    return ScanSummaryIn(
      lastScanAt: lastScan == null ? null : DateTime.tryParse(lastScan.value),
      locationCount: locations.read<int>('n'),
      uniqueArchiveCount: archives.read<int>('n'),
      classCount: archives.read<int>('c') + looseCount,
      maxDepth: locations.read<int>('d'),
      findingCounts: findingCounts,
      classesByMajor: classesByMajor,
      largestArchives: [
        for (final row in largest)
          ArchiveSummaryIn(
            sha256: row.read<String>('sha256'),
            kind: row.read<String>('kind'),
            size: row.read<int>('size'),
            classCount: row.read<int>('class_count'),
            minClassMajor: row.readNullable<int>('min_class_major'),
            maxClassMajor: row.readNullable<int>('max_class_major'),
            firstPath: row.read<String>('first_path'),
            locationCount: row.read<int>('location_count'),
          ),
      ],
      latestFindings: [
        for (final row in latestFindings)
          FindingIn(source: row.source, kind: row.kind, path: row.path, detail: row.detail, createdAt: row.createdAt),
      ],
    );
  }

  static Future<void> _store(WorkspaceDatabase database, ScanResultIn result, DateTime scannedAt) {
    return database.transaction(() async {
      await database.delete(database.archiveLocations).go();
      await database.delete(database.archiveClassVersions).go();
      await database.delete(database.archives).go();
      await database.delete(database.looseClasses).go();
      await (database.delete(database.findings)..where((t) => t.source.equals(findingSource))).go();

      await database.batch((batch) {
        for (final (index, archive) in result.archives.indexed) {
          final majors = archive.classVersions.keys;
          batch.insert(
            database.archives,
            ArchivesCompanion.insert(
              id: Value(index + 1),
              sha256: archive.sha256,
              size: archive.size,
              kind: archive.kind,
              entryCount: archive.entryCount,
              classCount: archive.classCount,
              minClassMajor: Value(majors.isEmpty ? null : majors.reduce((a, b) => a < b ? a : b)),
              maxClassMajor: Value(majors.isEmpty ? null : majors.reduce((a, b) => a > b ? a : b)),
              groupId: Value(archive.coordinates?.groupId),
              artifactId: Value(archive.coordinates?.artifactId),
              version: Value(archive.coordinates?.version),
              multiRelease: Value(archive.multiRelease),
              signed: Value(archive.signed),
            ),
          );
          batch.insertAll(database.archiveClassVersions, [
            for (final MapEntry(key: major, value: count) in archive.classVersions.entries)
              ArchiveClassVersionsCompanion.insert(archiveId: index + 1, major: major, count: count),
          ]);
        }
        batch.insertAll(database.archiveLocations, [
          for (final (index, location) in result.locations.indexed)
            ArchiveLocationsCompanion.insert(
              id: Value(index + 1),
              archiveId: location.archiveIndex + 1,
              parentId: Value(location.parentIndex == null ? null : location.parentIndex! + 1),
              inputId: location.inputId,
              path: location.path,
              depth: location.depth,
            ),
        ]);
        batch.insertAll(database.looseClasses, [
          for (final c in result.looseClasses)
            LooseClassesCompanion.insert(
              inputId: c.inputId,
              path: c.path,
              size: c.size,
              major: c.major,
              minor: c.minor,
            ),
        ]);
        batch.insertAll(database.findings, [
          for (final f in result.findings)
            FindingsCompanion.insert(
              source: findingSource,
              kind: f.kind.name,
              path: f.path,
              detail: Value(f.detail),
              createdAt: scannedAt,
              archiveSha256: Value(f.archiveSha256),
            ),
        ]);
        batch.insert(
          database.workspaceMeta,
          WorkspaceMetaCompanion.insert(key: lastScanKey, value: scannedAt.toIso8601String()),
          mode: InsertMode.insertOrReplace,
        );
      });
      // Findings of other jobs tied to archives that are gone now (e.g. extraction problems).
      await database.customStatement(
        'DELETE FROM findings WHERE archive_sha256 IS NOT NULL AND archive_sha256 NOT IN (SELECT sha256 FROM archives)',
      );
    });
  }

  static Future<void> _deleteQuietly(Directory directory) async {
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
    } on FileSystemException {
      // Best effort; leftovers are removed by the next scan.
    }
  }
}

final scanServiceProvider = Provider<ScanService>((Ref ref) => ScanService(ref.watch(workspaceStoreServiceProvider)));
