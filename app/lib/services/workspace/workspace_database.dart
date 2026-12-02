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

/// The SQLite database inside a workspace (`<workspace>/workspace.db`, arc42 §5.3).
///
/// Later features (scan, extraction, xref, …) add their tables here and bump [schemaVersion]
/// with a migration step in [migration].
@DriftDatabase(tables: [WorkspaceMeta, Inputs])
final class WorkspaceDatabase extends _$WorkspaceDatabase {
  WorkspaceDatabase(super.executor);

  /// Current schema version; stored in `PRAGMA user_version`.
  static const currentSchemaVersion = 1;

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
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
