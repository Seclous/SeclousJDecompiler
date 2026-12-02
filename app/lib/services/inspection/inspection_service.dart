import 'dart:collection';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_parser.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';
import 'package:seclous_jdecompiler/services/extraction/long_path.dart';
import 'package:seclous_jdecompiler/services/inspection/archive_metadata.dart';
import 'package:seclous_jdecompiler/services/inspection/archive_opener.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_in.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_summary_in.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

/// Read-only access to the scanned archives of the open workspace (F3): the archive list and
/// per-archive facts from the DB, entry lists, metadata files, entry bytes and parsed class files
/// from the archives themselves.
///
/// Archives are read where they are: inputs on disk, the extracted copy of a nested archive if its
/// parent was extracted, otherwise decompressed from the parent chain. All archive I/O runs in a
/// short-lived background isolate. Problems with an archive surface as [ArchiveCorrupt],
/// [UnsupportedArchive], [ArchiveChanged] (rescan needed) or [ClassFileCorrupt].
final class InspectionService {
  /// Below `<workspace>/tmp/`: large nested archives decompressed for reading, deleted right after.
  static const tempDirectory = 'inspect';

  /// Entry views show at most this many bytes (a note says the rest is cut off).
  static const maxEntryBytes = 16 * 1024 * 1024;

  /// Larger "class files" are not parsed.
  static const maxClassBytes = 64 * 1024 * 1024;

  final WorkspaceStoreService _workspaces;

  const InspectionService(this._workspaces);

  ({WorkspaceDatabase database, String path}) _open() {
    final database = _workspaces.database;
    final path = _workspaces.currentPath;
    if (database == null || path == null) throw StateError('No workspace is open');
    return (database: database, path: path);
  }

  /// Every archive location of the last scan, in scan order (parents before their children).
  Future<List<ArchiveRowIn>> listArchives() async {
    final (:database, path: _) = _open();
    final rows = await database.customSelect('''
      SELECT l.id, l.parent_id, l.path, l.depth, a.sha256, a.kind, a.size, a.entry_count, a.class_count,
        a.min_class_major, a.max_class_major, a.group_id, a.artifact_id, a.version, a.multi_release, a.signed,
        lc.n AS location_count, COALESCE(fc.n, 0) AS finding_count, e.sha256 IS NOT NULL AS extracted
      FROM archive_locations l
      JOIN archives a ON a.id = l.archive_id
      JOIN (SELECT archive_id, COUNT(*) AS n FROM archive_locations GROUP BY archive_id) lc ON lc.archive_id = a.id
      LEFT JOIN (SELECT archive_sha256, COUNT(*) AS n FROM findings WHERE archive_sha256 IS NOT NULL
        GROUP BY archive_sha256) fc ON fc.archive_sha256 = a.sha256
      LEFT JOIN extracted_archives e ON e.sha256 = a.sha256
      ORDER BY l.id
    ''').get();

    return [
      for (final row in rows)
        ArchiveRowIn(
          locationId: row.read<int>('id'),
          parentLocationId: row.readNullable<int>('parent_id'),
          sha256: row.read<String>('sha256'),
          path: row.read<String>('path'),
          depth: row.read<int>('depth'),
          kind: row.read<String>('kind'),
          size: row.read<int>('size'),
          entryCount: row.read<int>('entry_count'),
          classCount: row.read<int>('class_count'),
          minClassMajor: row.readNullable<int>('min_class_major'),
          maxClassMajor: row.readNullable<int>('max_class_major'),
          coordinates: _coordinates(row),
          multiRelease: row.read<bool>('multi_release'),
          signed: row.read<bool>('signed'),
          locationCount: row.read<int>('location_count'),
          findingCount: row.read<int>('finding_count'),
          extracted: row.read<bool>('extracted'),
        ),
    ];
  }

  /// What the DB knows about the archive [sha256]. Throws [ArchiveChanged] if it is no longer in
  /// the inventory (e.g. after a rescan).
  Future<ArchiveInfoIn> loadArchive(String sha256) async {
    final (:database, :path) = _open();
    final archive = await _archiveRow(database, sha256);

    final versions = await (database.select(
      database.archiveClassVersions,
    )..where((t) => t.archiveId.equals(archive.id))).get();
    final locations =
        await (database.select(database.archiveLocations)
              ..where((t) => t.archiveId.equals(archive.id))
              ..orderBy([(t) => OrderingTerm.asc(t.depth), (t) => OrderingTerm.asc(t.id)]))
            .get();
    final first = locations.firstOrNull;

    final nested = first == null
        ? const <QueryRow>[]
        : await database
              .customSelect(
                '''
                SELECT l.path, a.sha256, a.kind, a.class_count FROM archive_locations l
                JOIN archives a ON a.id = l.archive_id WHERE l.parent_id = ? ORDER BY l.id
              ''',
                variables: [Variable.withInt(first.id)],
              )
              .get();
    final findings =
        await (database.select(database.findings)
              ..where((t) => t.archiveSha256.equals(sha256))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    final extracted = await (database.select(
      database.extractedArchives,
    )..where((t) => t.sha256.equals(sha256))).getSingleOrNull();

    return ArchiveInfoIn(
      sha256: archive.sha256,
      kind: archive.kind,
      size: archive.size,
      entryCount: archive.entryCount,
      classCount: archive.classCount,
      classVersions: {for (final v in versions) v.major: v.count},
      coordinates: archive.groupId == null || archive.artifactId == null || archive.version == null
          ? null
          : MavenCoordinatesIn(groupId: archive.groupId!, artifactId: archive.artifactId!, version: archive.version!),
      multiRelease: archive.multiRelease,
      signed: archive.signed,
      locations: [for (final l in locations) ArchiveLocationRefIn(id: l.id, path: l.path, depth: l.depth)],
      nested: [
        for (final row in nested)
          NestedArchiveIn(
            sha256: row.read<String>('sha256'),
            path: row.read<String>('path'),
            entryName: row.read<String>('path').substring(first!.path.length + 2),
            kind: row.read<String>('kind'),
            classCount: row.read<int>('class_count'),
          ),
      ],
      findings: [
        for (final f in findings)
          FindingIn(source: f.source, kind: f.kind, path: f.path, detail: f.detail, createdAt: f.createdAt),
      ],
      extraction: extracted == null
          ? null
          : ArchiveExtractionIn(
              directory: p.join(path, ExtractionService.directoryName, sha256),
              extractedAt: extracted.extractedAt,
              fileCount: extracted.fileCount,
              byteCount: extracted.byteCount,
              problemCount: extracted.problemCount,
            ),
    );
  }

  /// Entries and metadata files of the archive [sha256], read from the archive itself. Entries that
  /// were extracted carry their verification result.
  Future<ArchiveContentIn> loadContent(String sha256) async {
    final (:database, path: _) = _open();
    final target = await _target(database, sha256);
    final content = await _guard(target.displayPath, null, () => Isolate.run(_contentTask(target)));

    final verified = <String, Queue<bool>>{};
    final rows =
        await (database.select(database.extractedEntries)
              ..where((t) => t.archiveSha256.equals(sha256))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    for (final row in rows) {
      verified.putIfAbsent(row.name, Queue.new).add(row.verified);
    }
    return ArchiveContentIn(
      entries: [
        for (final e in content.entries)
          verified.isEmpty ? e : e.withVerified(e.isDirectory ? null : _takeFirst(verified[e.name])),
      ],
      manifest: content.manifest,
      manifestAttributes: content.manifestAttributes,
      pomProperties: content.pomProperties,
    );
  }

  /// The first [maxBytes] bytes of entry number [index] (named [name]) of the archive [sha256].
  Future<EntryBytesIn> readEntry(String sha256, int index, String name, {int maxBytes = maxEntryBytes}) async {
    final (:database, path: _) = _open();
    final target = await _target(database, sha256);
    return _guard(target.displayPath, null, () => Isolate.run(_entryTask(target, index, name, maxBytes)));
  }

  /// Entry number [index] (named [name]) of the archive [sha256], parsed as a class file.
  Future<ClassFileIn> loadClass(String sha256, int index, String name) async {
    final (:database, path: _) = _open();
    final target = await _target(database, sha256);
    return _guard(target.displayPath, name, () => Isolate.run(_classTask(target, index, name)));
  }

  /// Runs [read] on the archive [sha256] in a background isolate and returns its result with the
  /// archive's display path. [read] is sent to the isolate, so build it in a static function.
  Future<({String displayPath, T result})> readArchive<T>(String sha256, T Function(ZipReader reader) read) async {
    final (:database, path: _) = _open();
    final target = await _target(database, sha256);
    final result = await _guard(target.displayPath, null, () => Isolate.run(_readTask(target, read)));
    return (displayPath: target.displayPath, result: result);
  }

  // ----- archive resolution -----

  static Future<ArchiveRow> _archiveRow(WorkspaceDatabase database, String sha256) async {
    final row = await (database.select(database.archives)..where((t) => t.sha256.equals(sha256))).getSingleOrNull();
    return row ?? (throw ArchiveChanged(archivePath: sha256));
  }

  /// Source + display path of the archive's shallowest location.
  Future<_Target> _target(WorkspaceDatabase database, String sha256) async {
    final archive = await _archiveRow(database, sha256);
    final location =
        await (database.select(database.archiveLocations)
              ..where((t) => t.archiveId.equals(archive.id))
              ..orderBy([(t) => OrderingTerm.asc(t.depth), (t) => OrderingTerm.asc(t.id)])
              ..limit(1))
            .getSingleOrNull() ??
        (throw ArchiveChanged(archivePath: sha256));
    final workspacePath = _open().path;
    return _Target(
      source: await _sourceOf(database, workspacePath, location, archive.size),
      displayPath: location.path,
      tempDirectory: p.join(workspacePath, ScanService.tempDirectory, tempDirectory),
    );
  }

  /// Archives on disk are read from their file, nested ones from their parent's extracted entry if
  /// the parent was extracted, otherwise from the parent itself (recursively).
  static Future<ArchiveSourceIn> _sourceOf(
    WorkspaceDatabase database,
    String workspacePath,
    ArchiveLocationRow location,
    int size,
  ) async {
    final parentId = location.parentId;
    if (parentId == null) return FileArchiveSourceIn(location.path, size);

    final parent = await (database.select(database.archiveLocations)..where((t) => t.id.equals(parentId))).getSingle();
    final parentArchive = await (database.select(
      database.archives,
    )..where((t) => t.id.equals(parent.archiveId))).getSingle();
    final entryName = location.path.substring(parent.path.length + 2);

    final extracted =
        await (database.select(database.extractedEntries)
              ..where((t) => t.archiveSha256.equals(parentArchive.sha256) & t.name.equals(entryName))
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    if (extracted != null && extracted.size == size) {
      final diskPath = extracted.diskPath ?? extracted.name;
      return FileArchiveSourceIn(
        LongPath.of(
          p.joinAll([workspacePath, ExtractionService.directoryName, parentArchive.sha256, ...diskPath.split('/')]),
        ),
        size,
      );
    }
    return NestedArchiveSourceIn(await _sourceOf(database, workspacePath, parent, parentArchive.size), entryName);
  }

  /// Turns low-level archive errors into [AppException]s naming the archive (and [entryName]).
  static Future<T> _guard<T>(String displayPath, String? entryName, Future<T> Function() body) async {
    try {
      return await body();
    } on ZipFormatException catch (e, st) {
      throw ArchiveCorrupt(archivePath: displayPath, cause: e, stackTrace: st);
    } on ZipUnsupportedException catch (e, st) {
      throw UnsupportedArchive(archivePath: displayPath, cause: e, stackTrace: st);
    } on ArchiveSourceChangedException catch (e, st) {
      throw ArchiveChanged(archivePath: displayPath, cause: e, stackTrace: st);
    } on ClassFileFormatException catch (e, st) {
      throw ClassFileCorrupt(entryPath: '$displayPath!/${entryName ?? ''}', cause: e, stackTrace: st);
    }
  }

  /// Duplicate entry names are matched to their extraction rows in order.
  static bool? _takeFirst(Queue<bool>? queue) => queue == null || queue.isEmpty ? null : queue.removeFirst();

  static MavenCoordinatesIn? _coordinates(QueryRow row) {
    final groupId = row.readNullable<String>('group_id');
    final artifactId = row.readNullable<String>('artifact_id');
    final version = row.readNullable<String>('version');
    if (groupId == null || artifactId == null || version == null) return null;
    return MavenCoordinatesIn(groupId: groupId, artifactId: artifactId, version: version);
  }

  // ----- isolate tasks (built in static functions so that they only capture their inputs) -----

  static ArchiveContentIn Function() _contentTask(_Target target) =>
      () => ArchiveOpener(tempDirectory: target.tempDirectory).read(target.source, readContent);

  static EntryBytesIn Function() _entryTask(_Target target, int index, String name, int maxBytes) =>
      () => ArchiveOpener(tempDirectory: target.tempDirectory).read(target.source, (reader) {
        final entry = _entryAt(reader, index, name);
        if (entry.isDirectory) return EntryBytesIn(bytes: Uint8List(0), totalSize: 0);
        final bytes = maxBytes >= entry.uncompressedSize ? reader.readAll(entry) : reader.readPrefix(entry, maxBytes);
        return EntryBytesIn(bytes: bytes, totalSize: entry.uncompressedSize);
      });

  static ClassFileIn Function() _classTask(_Target target, int index, String name) =>
      () => ArchiveOpener(tempDirectory: target.tempDirectory).read(target.source, (reader) {
        final entry = _entryAt(reader, index, name);
        if (entry.uncompressedSize > maxClassBytes) throw const ClassFileFormatException('Too large');
        return ClassFileParser.parse(reader.readAll(entry));
      });

  static T Function() _readTask<T>(_Target target, T Function(ZipReader reader) read) =>
      () => ArchiveOpener(tempDirectory: target.tempDirectory).read(target.source, read);

  static ZipEntryIn _entryAt(ZipReader reader, int index, String name) {
    final entry = index >= 0 && index < reader.entries.length ? reader.entries[index] : null;
    if (entry == null || entry.name != name) throw ZipFormatException('Entry $name not found');
    return entry;
  }

  /// Entries plus the manifest and `pom.properties` files of the archive behind [reader].
  static ArchiveContentIn readContent(ZipReader reader) {
    String? manifest;
    var attributes = const <String, String>{};
    final poms = <PomPropertiesIn>[];
    final entries = <ArchiveEntryIn>[];

    for (final (index, e) in reader.entries.indexed) {
      entries.add(
        ArchiveEntryIn(
          index: index,
          name: e.name,
          isDirectory: e.isDirectory,
          size: e.uncompressedSize,
          compressedSize: e.compressedSize,
          crc32: e.crc32,
          method: e.method,
          encrypted: e.isEncrypted,
        ),
      );
      if (e.isDirectory || e.uncompressedSize > ArchiveMetadata.maxMetadataSize) continue;
      if (!e.isSupportedMethod || e.isEncrypted) continue;
      // A damaged metadata file doesn't hide the rest of the archive (the scan reported it).
      try {
        if (manifest == null && ArchiveMetadata.isManifest(e.name)) {
          manifest = ArchiveMetadata.decode(reader.readAll(e));
          attributes = ArchiveMetadata.parseManifest(manifest);
        } else if (ArchiveMetadata.isPomProperties(e.name)) {
          final properties = ArchiveMetadata.parseProperties(ArchiveMetadata.decode(reader.readAll(e)));
          poms.add(
            PomPropertiesIn(
              entryName: e.name,
              properties: properties,
              coordinates: ArchiveMetadata.coordinatesOf(e.name, properties),
            ),
          );
        }
      } on ZipFormatException {
        continue;
      }
    }
    return ArchiveContentIn(entries: entries, manifest: manifest, manifestAttributes: attributes, pomProperties: poms);
  }
}

final class _Target {
  final ArchiveSourceIn source;
  final String displayPath;
  final String tempDirectory;

  const _Target({required this.source, required this.displayPath, required this.tempDirectory});
}

final inspectionServiceProvider = Provider<InspectionService>(
  (Ref ref) => InspectionService(ref.watch(workspaceStoreServiceProvider)),
);
