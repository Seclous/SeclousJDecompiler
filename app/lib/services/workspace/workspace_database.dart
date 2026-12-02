import 'package:drift/drift.dart';

part 'workspace_database.g.dart';

/// Workspace-level key/value metadata (name, creation time, …).
class WorkspaceMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Files and directories the workspace scans (read only, never modified).
@DataClassName('InputRow')
class Inputs extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Absolute, normalized path on the machine that added it.
  TextColumn get path => text().unique()();

  /// `file` or `directory`.
  TextColumn get kind => text()();
  DateTimeColumn get addedAt => dateTime()();
}

/// A unique archive (by SHA-256), found by the scan (F1). Duplicates have several [ArchiveLocations].
@DataClassName('ArchiveRow')
class Archives extends Table {
  IntColumn get id => integer()();
  TextColumn get sha256 => text().unique()();
  IntColumn get size => integer()();

  /// `jar`, `war`, `ear`, `zip`, `jmod`, … (display only; detection is by magic bytes).
  TextColumn get kind => text()();
  IntColumn get entryCount => integer()();
  IntColumn get classCount => integer()();
  IntColumn get minClassMajor => integer().nullable()();
  IntColumn get maxClassMajor => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Number of classes per class-file major version in an archive.
@DataClassName('ArchiveClassVersionRow')
class ArchiveClassVersions extends Table {
  IntColumn get archiveId => integer().references(Archives, #id, onDelete: KeyAction.cascade)();
  IntColumn get major => integer()();
  IntColumn get count => integer()();

  @override
  Set<Column<Object>> get primaryKey => {archiveId, major};
}

/// One occurrence of an archive: on disk (`parentId` null) or nested in another location.
@DataClassName('ArchiveLocationRow')
@TableIndex(name: 'archive_locations_archive_id', columns: {#archiveId})
class ArchiveLocations extends Table {
  IntColumn get id => integer()();
  IntColumn get archiveId => integer().references(Archives, #id, onDelete: KeyAction.cascade)();
  IntColumn get parentId => integer().nullable().references(ArchiveLocations, #id, onDelete: KeyAction.cascade)();
  IntColumn get inputId => integer().references(Inputs, #id)();

  /// Original display path: file path, then `!/<entry name>` per nesting level.
  TextColumn get path => text()();
  IntColumn get depth => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A `.class` file directly on disk.
@DataClassName('LooseClassRow')
class LooseClasses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get inputId => integer().references(Inputs, #id)();
  TextColumn get path => text()();
  IntColumn get size => integer()();
  IntColumn get major => integer()();
  IntColumn get minor => integer()();
}

/// Per-item problems of jobs (arc42 §8.1, item 6).
@DataClassName('FindingRow')
class Findings extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Job that produced it (`scan`, later `decompile`, …); a rerun replaces its own findings.
  TextColumn get source => text()();

  /// Problem type (e.g. `archiveCorrupt`).
  TextColumn get kind => text()();
  TextColumn get path => text()();
  TextColumn get detail => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// The SQLite database inside a workspace (`<workspace>/workspace.db`, arc42 §5.3).
///
/// Later features (extraction, xref, …) add their tables here and bump [schemaVersion]
/// with a migration step in [migration].
@DriftDatabase(
  tables: [WorkspaceMeta, Inputs, Archives, ArchiveClassVersions, ArchiveLocations, LooseClasses, Findings],
)
final class WorkspaceDatabase extends _$WorkspaceDatabase {
  WorkspaceDatabase(super.executor);

  /// Current schema version; stored in `PRAGMA user_version`.
  /// 1: meta + inputs. 2: scan inventory (archives, class versions, locations, loose classes, findings).
  static const currentSchemaVersion = 2;

  /// Identifies the file as a workspace of this app (`PRAGMA application_id`, ASCII "SJDC").
  static const applicationId = 0x534A4443;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('PRAGMA application_id = $applicationId');
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(archives);
        await m.createTable(archiveClassVersions);
        await m.createTable(archiveLocations);
        await m.createTable(looseClasses);
        await m.createTable(findings);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
