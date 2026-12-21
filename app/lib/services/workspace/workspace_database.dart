import 'package:drift/drift.dart';
import 'package:seclous_jdecompiler/services/search/search_schema.dart';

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

  /// Maven coordinates from the archive's own `pom.properties` (null if none or ambiguous; v4).
  TextColumn get groupId => text().nullable()();
  TextColumn get artifactId => text().nullable()();
  TextColumn get version => text().nullable()();

  /// `Multi-Release: true` in the manifest (v4).
  BoolColumn get multiRelease => boolean().withDefault(const Constant(false))();

  /// Contains JAR signature files (v4).
  BoolColumn get signed => boolean().withDefault(const Constant(false))();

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

  /// SHA-256 of the archive the finding belongs to, if the job tracks it (extraction): a rerun for that
  /// archive replaces its findings, and findings of archives no longer in the inventory are removed.
  TextColumn get archiveSha256 => text().nullable()();
}

/// An archive extracted into `extracted/<sha256>/` (F2). Keyed by SHA-256, not by archive id, so it
/// survives rescans (ids are reassigned; unchanged archives keep their hash).
@DataClassName('ExtractedArchiveRow')
class ExtractedArchives extends Table {
  TextColumn get sha256 => text()();
  IntColumn get fileCount => integer()();
  IntColumn get byteCount => integer()();

  /// Entries skipped or not matching their checksum.
  IntColumn get problemCount => integer()();
  DateTimeColumn get extractedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {sha256};
}

/// An entry written to disk: original name ↔ escaped disk path (F2.3).
@DataClassName('ExtractedEntryRow')
@TableIndex(name: 'extracted_entries_archive_name', columns: {#archiveSha256, #name})
class ExtractedEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get archiveSha256 => text().references(ExtractedArchives, #sha256, onDelete: KeyAction.cascade)();

  /// Original entry name as stored in the archive.
  TextColumn get name => text()();

  /// Path below `extracted/<sha256>/` (`/`-separated) if it differs from [name] (without trailing `/`).
  TextColumn get diskPath => text().nullable()();
  BoolColumn get isDirectory => boolean()();
  IntColumn get size => integer()();
  IntColumn get crc32 => integer()();

  /// `false` if the bytes don't match the CRC32/size declared in the archive (kept as read).
  BoolColumn get verified => boolean()();
}

/// Decompiled source of a top-level class (F4.2), keyed by archive SHA-256 and the class's entry name; nested
/// classes are part of their top-level class. Cached until the archive leaves the inventory.
@DataClassName('DecompiledClassRow')
class DecompiledClasses extends Table {
  TextColumn get archiveSha256 => text()();

  /// Entry name of the top-level class (`com/acme/Foo.class`).
  TextColumn get entryName => text()();

  /// `vineflower`, `cfr` (fallback) or `none` (both failed; [source] is null).
  TextColumn get engine => text()();
  TextColumn get source => text().nullable()();

  /// Why Vineflower (and CFR) failed, if they did.
  TextColumn get error => text().nullable()();
  DateTimeColumn get decompiledAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {archiveSha256, entryName};
}

/// An archive whose classes were all decompiled by a batch run (F4.3).
@DataClassName('DecompiledArchiveRow')
class DecompiledArchives extends Table {
  TextColumn get sha256 => text()();

  /// Top-level classes and how many of them failed.
  IntColumn get classCount => integer()();
  IntColumn get failedCount => integer()();
  DateTimeColumn get decompiledAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {sha256};
}

/// An archive whose classes are in the cross-reference index (F6.1). Keyed by SHA-256 like
/// [ExtractedArchives], so it survives rescans.
@DataClassName('IndexedArchiveRow')
class IndexedArchives extends Table {
  TextColumn get sha256 => text()();
  IntColumn get classCount => integer()();

  /// Stored references (distinct per class and target).
  IntColumn get refCount => integer()();
  DateTimeColumn get indexedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {sha256};
}

/// Interned strings of the index: class names (internal form), member names and descriptors.
@DataClassName('XrefNameRow')
class XrefNames extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();

  /// A class of the Java platform (JDK package), never reported as unresolved.
  BoolColumn get platform => boolean().withDefault(const Constant(false))();
}

/// A class defined in an indexed archive (multi-release copies and `module-info` excluded).
@DataClassName('XrefClassRow')
@TableIndex(name: 'xref_classes_archive', columns: {#archiveSha256, #entryName})
@TableIndex(name: 'xref_classes_name', columns: {#nameId, #archiveSha256})
class XrefClasses extends Table {
  IntColumn get id => integer()();
  TextColumn get archiveSha256 => text().references(IndexedArchives, #sha256, onDelete: KeyAction.cascade)();
  TextColumn get entryName => text()();

  /// [XrefNames] id of the internal class name.
  IntColumn get nameId => integer()();
  IntColumn get accessFlags => integer()();
  IntColumn get major => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A reference from a class to a class (`kind` 0), field (1) or method (2) of another class, once per
/// class and target; `kind` 3 = a class named only implicitly (generic signature, reflection string; F12), which
/// *Usages*, archive dependencies and unresolved references ignore. Name ids point into [XrefNames]; [nameId] /
/// [descriptorId] are 0 for class references.
@DataClassName('XrefRefRow')
@TableIndex(name: 'xref_refs_target', columns: {#ownerId, #kind, #nameId, #descriptorId})
@TableIndex(name: 'xref_refs_class', columns: {#classId})
class XrefRefs extends Table {
  IntColumn get classId => integer().references(XrefClasses, #id, onDelete: KeyAction.cascade)();
  IntColumn get kind => integer()();
  IntColumn get ownerId => integer()();
  IntColumn get nameId => integer()();
  IntColumn get descriptorId => integer()();

  /// How often the class's bytecode uses the member (instructions + method-reference sites); 1 for class refs.
  IntColumn get useCount => integer().withDefault(const Constant(1))();

  /// For class references (kinds 0 and 3): how the class names the target, bits of `XrefService.flag*`
  /// (inheritance, annotation, type use, generic signature, reflection string); 0 when only members are used.
  IntColumn get flags => integer().withDefault(const Constant(0))();
}

/// A link between two classes read from a configuration file of an archive (F12.6): `META-INF/services`,
/// `ejb-jar.xml`, Spring XML. Names are [XrefNames] ids, resolved like references from the archive.
@DataClassName('XrefConfigLinkRow')
@TableIndex(name: 'xref_config_links_from', columns: {#fromNameId})
@TableIndex(name: 'xref_config_links_to', columns: {#toNameId})
@TableIndex(name: 'xref_config_links_archive', columns: {#archiveSha256})
class XrefConfigLinks extends Table {
  TextColumn get archiveSha256 => text().references(IndexedArchives, #sha256, onDelete: KeyAction.cascade)();
  TextColumn get entryName => text()();

  /// 1-based line of the file that makes the link.
  IntColumn get line => integer()();
  IntColumn get fromNameId => integer()();
  IntColumn get toNameId => integer()();
}

/// Archive → archive dependencies derived from the references (F6.3), recomputed after every index run.
@DataClassName('XrefArchiveDepRow')
@TableIndex(name: 'xref_archive_deps_to', columns: {#toSha256})
class XrefArchiveDeps extends Table {
  TextColumn get fromSha256 => text()();
  TextColumn get toSha256 => text()();

  /// References from [fromSha256] to classes defined in [toSha256], and how many distinct classes.
  IntColumn get refCount => integer()();
  IntColumn get classCount => integer()();

  @override
  Set<Column<Object>> get primaryKey => {fromSha256, toSha256};
}

/// Classes referenced by an archive but defined in no indexed archive and not part of the JDK (F6.4);
/// recomputed after every index run.
@DataClassName('XrefUnresolvedRow')
class XrefUnresolved extends Table {
  TextColumn get archiveSha256 => text()();
  IntColumn get nameId => integer()();
  IntColumn get refCount => integer()();

  @override
  Set<Column<Object>> get primaryKey => {archiveSha256, nameId};
}

/// The SQLite database inside a workspace (`<workspace>/workspace.db`, arc42 §5.3).
///
/// Later features (extraction, xref, …) add their tables here and bump [schemaVersion]
/// with a migration step in [migration].
@DriftDatabase(
  tables: [
    WorkspaceMeta,
    Inputs,
    Archives,
    ArchiveClassVersions,
    ArchiveLocations,
    LooseClasses,
    Findings,
    ExtractedArchives,
    ExtractedEntries,
    DecompiledClasses,
    DecompiledArchives,
    IndexedArchives,
    XrefNames,
    XrefClasses,
    XrefRefs,
    XrefConfigLinks,
    XrefArchiveDeps,
    XrefUnresolved,
  ],
)
final class WorkspaceDatabase extends _$WorkspaceDatabase {
  WorkspaceDatabase(super.executor);

  /// Current schema version; stored in `PRAGMA user_version`.
  /// 1: meta + inputs. 2: scan inventory (archives, class versions, locations, loose classes, findings).
  /// 3: extraction (extracted archives + entries, `findings.archive_sha256`).
  /// 4: inspection (archive GAV, multi-release and signed flags; filled by the next scan).
  /// 5: decompilation cache (decompiled classes + archives).
  /// 6: cross-reference index (indexed archives, names, classes, references, archive dependencies, unresolved).
  /// 7: the index keeps references to a class's own members (no table change; a v6 index is dropped and rebuilt).
  /// 8: `xref_refs.use_count` (how often a class uses a member; a v6/v7 index is dropped and rebuilt).
  /// 9: search index (`search_names`, `search_docs` + FTS5 trigram tables, see `SearchSchema`); filled by the
  ///    *Index* job, so a v6–v8 index is dropped and rebuilt.
  /// 10: connection types (F12): `xref_refs.flags`, kind 3 (implicit class names), `xref_config_links`; a v6–v9
  ///    index is dropped and rebuilt.
  static const currentSchemaVersion = 10;

  /// Identifies the file as a workspace of this app (`PRAGMA application_id`, ASCII "SJDC").
  static const applicationId = 0x534A4443;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (final statement in SearchSchema.statements) {
        await customStatement(statement);
      }
      await customStatement('PRAGMA application_id = $applicationId');
    },
    onUpgrade: (m, from, to) async {
      // A v1 workspace gets the current archives table (with the v4 columns) right here.
      if (from >= 2 && from < 4) {
        await m.addColumn(archives, archives.groupId);
        await m.addColumn(archives, archives.artifactId);
        await m.addColumn(archives, archives.version);
        await m.addColumn(archives, archives.multiRelease);
        await m.addColumn(archives, archives.signed);
      }
      if (from < 2) {
        await m.createTable(archives);
        await m.createTable(archiveClassVersions);
        await m.createTable(archiveLocations);
        await m.createTable(looseClasses);
        await m.createTable(findings);
      }
      if (from < 3) {
        // A v1 workspace got the current findings table (with the column) just above.
        if (from >= 2) await m.addColumn(findings, findings.archiveSha256);
        await m.createTable(extractedArchives);
        await m.createTable(extractedEntries);
      }
      if (from < 5) {
        await m.createTable(decompiledClasses);
        await m.createTable(decompiledArchives);
      }
      if (from < 6) {
        await m.createTable(indexedArchives);
        await m.createTable(xrefNames);
        await m.createTable(xrefClasses);
        await m.createTable(xrefRefs);
        await m.createTable(xrefArchiveDeps);
        await m.createTable(xrefUnresolved);
      }
      if (from >= 6 && from < 8) await m.addColumn(xrefRefs, xrefRefs.useCount);
      if (from >= 6 && from < 10) await m.addColumn(xrefRefs, xrefRefs.flags);
      if (from < 10) await m.createTable(xrefConfigLinks);
      if (from < 9) {
        for (final statement in SearchSchema.statements) {
          await customStatement(statement);
        }
        await customStatement(SearchSchema.indexCachedSources);
      }
      if (from >= 6 && from < 10) {
        // v8 counts uses per reference (v6 also lacked a class's own members), v9 adds the search index, v10 the
        // connection types: the old index can't be completed in place, so drop it; the next *Index* run rebuilds it.
        for (final table in const [
          'xref_config_links',
          'xref_refs',
          'xref_classes',
          'xref_names',
          'xref_archive_deps',
          'xref_unresolved',
          'indexed_archives',
        ]) {
          await customStatement('DELETE FROM $table');
        }
        await customStatement("DELETE FROM findings WHERE source = 'index'");
      }
      // Tables created by a migration step don't get their indexes from `createTable`; create every missing one
      // (also the v2/v3 ones that earlier migrations left out).
      for (final index in allSchemaEntities.whereType<Index>()) {
        final create =
            index.createStatementsByDialect[SqlDialect.sqlite] ?? index.createStatementsByDialect.values.first;
        await customStatement(create.replaceFirst('CREATE INDEX ', 'CREATE INDEX IF NOT EXISTS '));
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
