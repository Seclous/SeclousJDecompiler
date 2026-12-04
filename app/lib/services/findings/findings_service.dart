import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

/// A stored finding with the archive it belongs to (if the job tracked it and the archive is still in
/// the inventory).
final class FindingRecordIn {
  final int id;

  /// Job that produced it (`scan`, `extract`, `index`, `decompile`).
  final String source;

  /// A `FindingKindIn` name.
  final String kind;
  final String path;
  final String? detail;
  final DateTime createdAt;
  final String? archiveSha256;

  /// Display path of the archive's first location; `null` without an archive or once it left the inventory.
  final String? archivePath;

  const FindingRecordIn({
    required this.id,
    required this.source,
    required this.kind,
    required this.path,
    required this.detail,
    required this.createdAt,
    required this.archiveSha256,
    required this.archivePath,
  });
}

/// Reads the findings of every job (Findings tab).
final class FindingsService {
  final WorkspaceStoreService _workspaces;

  const FindingsService(this._workspaces);

  /// All findings of the open workspace, newest first.
  Future<List<FindingRecordIn>> loadAll() async {
    final database = _workspaces.database ?? (throw StateError('No workspace is open'));
    final rows = await database
        .customSelect(
          '''
      SELECT f.id, f.source, f.kind, f.path, f.detail, f.created_at, f.archive_sha256,
        (SELECT l.path FROM archives a JOIN archive_locations l ON l.archive_id = a.id
          WHERE a.sha256 = f.archive_sha256 ORDER BY l.id LIMIT 1) AS archive_path
      FROM findings f ORDER BY f.id DESC
    ''',
          readsFrom: {database.findings, database.archives, database.archiveLocations},
        )
        .get();

    return [
      for (final row in rows)
        FindingRecordIn(
          id: row.read<int>('id'),
          source: row.read<String>('source'),
          kind: row.read<String>('kind'),
          path: row.read<String>('path'),
          detail: row.readNullable<String>('detail'),
          createdAt: row.read<DateTime>('created_at'),
          archiveSha256: row.readNullable<String>('archive_sha256'),
          archivePath: row.readNullable<String>('archive_path'),
        ),
    ];
  }
}

final findingsServiceProvider = Provider<FindingsService>(
  (Ref ref) => FindingsService(ref.watch(workspaceStoreServiceProvider)),
);
