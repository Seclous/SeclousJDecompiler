import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/decompilation/bridge_locator.dart';
import 'package:seclous_jdecompiler/services/decompilation/bridge_process_client.dart';
import 'package:seclous_jdecompiler/services/decompilation/class_groups.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompilation_in.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompiler_client.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/finding_kind_in.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

/// Decompiles classes of the open workspace through the bridge (F4) and caches the results in its DB.
///
/// - Lazy (F4.2): [decompileClass] returns the cached source or decompiles the class's top-level class
///   (with its nested classes) right away, ahead of any batch work.
/// - Batch (F4.3): [decompileArchives] decompiles every class not cached yet, per archive or for the whole
///   workspace, cancellable; an archive is marked done once all its classes are cached.
/// - Fallback (F4.5): Vineflower first; on an error or after [timeout], CFR; if that fails too, the error is
///   cached (no endless retries) and recorded as a finding.
/// - Library context (F4.4): every archive that exists as a file (inputs, extracted nested archives).
/// - Speed: a batch keeps [DecompilerClient.parallelism] requests in flight; opening a class prefetches the
///   rest of its archive in the background ([prefetch]).
final class DecompilationService {
  /// `Findings.source` of decompilation findings.
  static const findingSource = 'decompile';

  /// Larger "class files" are not sent to the bridge.
  static const maxClassBytes = 64 * 1024 * 1024;

  /// Top-level classes whose bytes are read from the archive in one go during a batch.
  static const batchChunk = 100;

  final WorkspaceStoreService _workspaces;
  final InspectionService _inspection;
  final DecompilerClient _client;

  /// Per engine and class (QS12).
  final Duration timeout;

  /// Decompile the rest of an archive in the background when one of its classes is opened.
  final bool prefetch;

  DecompilationService(
    this._workspaces,
    this._inspection,
    this._client, {
    this.timeout = const Duration(seconds: 30),
    this.prefetch = true,
  });

  LibrarySetIn? _libraries;
  _PrefetchRun? _prefetchRun;
  var _batchRuns = 0;

  ({WorkspaceDatabase database, String path}) _open() {
    final database = _workspaces.database;
    final path = _workspaces.currentPath;
    if (database == null || path == null) throw StateError('No workspace is open');
    return (database: database, path: path);
  }

  /// The decompiled source of the class in entry [entryName] of archive [sha256] (its top-level class
  /// for nested classes). [force] ignores the cache (retry after a failure).
  Future<DecompiledClassIn> decompileClass(
    String sha256,
    String entryName, {
    required String javaExecutable,
    bool force = false,
    DateTime? now,
  }) async {
    final (:database, :path) = _open();
    final listing = await _inspection.readArchive(sha256, _listTask());
    final entries = listing.result.toSet();
    if (!entries.contains(entryName)) throw ArchiveChanged(archivePath: listing.displayPath);
    final top = ClassGroups.topLevelOf(entryName, entries);

    if (!force) {
      final cached = await _cached(database, sha256, top);
      if (cached != null) {
        _startPrefetch(database, path, sha256, javaExecutable);
        return cached;
      }
    }

    final members =
        [
            for (final e in entries)
              if (ClassGroups.topLevelOf(e, entries) == top) e,
          ]
          ..remove(top)
          ..insert(0, top);
    final bytes = await _inspection.readArchive(sha256, _bytesTask(members));
    final outcome = await _decompileGroup(
      top,
      members,
      bytes.result,
      javaExecutable: javaExecutable,
      libraries: await _librarySet(database, path),
      priority: RequestPriorityIn.interactive,
    );
    final at = (now ?? DateTime.now()).toUtc();
    if (identical(_workspaces.database, database)) {
      await _store(database, sha256, top, outcome, listing.displayPath, at);
      if (force) await _refreshArchiveCounts(database, sha256);
    }
    _startPrefetch(database, path, sha256, javaExecutable);
    return DecompiledClassIn(
      entryName: top,
      engine: outcome.engine,
      source: outcome.source,
      error: outcome.error,
      decompiledAt: at,
    );
  }

  /// Decompiles every class not cached yet: of archive [sha256], or of every archive with classes that
  /// isn't marked done. Returns `false` if it was cancelled (or the workspace was switched meanwhile).
  /// Unreadable archives are skipped (the scan reported them); classes finished so far stay cached.
  /// Keeps [DecompilerClient.parallelism] requests in flight; stops a running prefetch.
  Future<bool> decompileArchives({
    required String javaExecutable,
    required void Function(DecompileProgressIn progress) onProgress,
    String? sha256,
    Future<void>? cancel,
    DateTime? now,
  }) async {
    final (:database, :path) = _open();
    _stopPrefetch();
    _batchRuns++;
    try {
      await _removeStale(database);

      final targets = await database
          .customSelect(
            sha256 != null
                ? 'SELECT sha256, class_count FROM archives WHERE sha256 = ?'
                : '''SELECT sha256, class_count FROM archives WHERE class_count > 0
                 AND sha256 NOT IN (SELECT sha256 FROM decompiled_archives) ORDER BY id''',
            variables: [if (sha256 != null) Variable.withString(sha256)],
          )
          .get();
      if (sha256 != null && targets.isEmpty) throw ArchiveChanged(archivePath: sha256);

      var cancelled = false;
      unawaited(cancel?.then((_) => cancelled = true));
      final libraries = await _librarySet(database, path);
      final classesTotal = targets.fold(0, (sum, row) => sum + row.read<int>('class_count'));
      var classesDone = 0;
      var failed = 0;
      var archivesDone = 0;
      bool stopped() => cancelled || !identical(_workspaces.database, database);

      void report(String? currentPath) => onProgress(
        DecompileProgressIn(
          archivesDone: archivesDone,
          archivesTotal: targets.length,
          classesDone: classesDone,
          classesTotal: classesTotal,
          failed: failed,
          currentPath: currentPath,
        ),
      );
      report(null);

      for (final target in targets) {
        if (stopped()) return false;
        final classCount = target.read<int>('class_count');
        var counted = 0;
        final result = await _decompileArchive(
          database,
          target.read<String>('sha256'),
          javaExecutable: javaExecutable,
          libraries: libraries,
          priority: RequestPriorityIn.batch,
          stopped: stopped,
          cancel: cancel,
          now: now,
          onProgress: (classes, {required failedClass, required currentPath}) {
            counted += classes;
            classesDone += classes;
            if (failedClass) failed++;
            report(currentPath);
          },
        );
        if (result == _ArchiveRun.stopped) return false;
        // Unreadable archives count as handled.
        classesDone += (classCount - counted).clamp(0, classCount);
        archivesDone++;
        report(null);
      }
      return !stopped();
    } finally {
      _batchRuns--;
    }
  }

  /// Decompiles the classes of [archive] that aren't cached yet, keeping [DecompilerClient.parallelism]
  /// requests in flight (class bytes are read [batchChunk] top-level classes at a time). Marks the archive
  /// done once all its classes are cached. [onProgress] gets the classes handled (cached ones included).
  Future<_ArchiveRun> _decompileArchive(
    WorkspaceDatabase database,
    String archive, {
    required String javaExecutable,
    required LibrarySetIn libraries,
    required RequestPriorityIn priority,
    required bool Function() stopped,
    required void Function(int classes, {required bool failedClass, required String? currentPath}) onProgress,
    Future<void>? cancel,
    DateTime? now,
  }) async {
    final ({String displayPath, List<String> result}) listing;
    try {
      listing = await _inspection.readArchive(archive, _listTask());
    } on ArchiveCorrupt {
      return _ArchiveRun.skipped;
    } on UnsupportedArchive {
      return _ArchiveRun.skipped;
    } on ArchiveChanged {
      return _ArchiveRun.skipped;
    }
    final displayPath = listing.displayPath;
    onProgress(0, failedClass: false, currentPath: displayPath);

    final groups = ClassGroups.group(listing.result);
    final cachedRows = await (database.select(
      database.decompiledClasses,
    )..where((t) => t.archiveSha256.equals(archive))).get();
    final cached = {for (final row in cachedRows) row.entryName};
    final pending = <MapEntry<String, List<String>>>[];
    var cachedClasses = 0;
    for (final group in groups.entries) {
      if (cached.contains(group.key)) {
        cachedClasses += group.value.length;
      } else {
        pending.add(group);
      }
    }
    if (cachedClasses > 0) onProgress(cachedClasses, failedClass: false, currentPath: displayPath);

    // Shared by the workers: next group to take, bytes read ahead, the read in progress.
    var next = 0;
    var loadedUntil = 0;
    var readFailed = false;
    var aborted = false;
    Future<void>? loading;
    final groupBytes = <String, Map<String, Uint8List>>{};

    Future<void> load() async {
      final end = (loadedUntil + batchChunk).clamp(0, pending.length);
      final chunk = pending.sublist(loadedUntil, end);
      try {
        final bytes = (await _inspection.readArchive(archive, _bytesTask([for (final g in chunk) ...g.value]))).result;
        for (final g in chunk) {
          groupBytes[g.key] = {for (final m in g.value) m: ?bytes[m]};
        }
      } on ArchiveChanged {
        readFailed = true;
      }
      loadedUntil = end;
    }

    bool halted() => aborted || readFailed || stopped();

    Future<void> worker() async {
      while (!halted() && next < pending.length) {
        if (next >= loadedUntil) {
          await (loading ??= load().whenComplete(() => loading = null));
          continue;
        }
        final group = pending[next++];
        final bytes = groupBytes.remove(group.key) ?? const <String, Uint8List>{};
        final _Outcome outcome;
        try {
          outcome = await _decompileGroup(
            group.key,
            group.value,
            bytes,
            javaExecutable: javaExecutable,
            libraries: libraries,
            priority: priority,
            cancel: cancel,
          );
        } on BridgeCancelledException {
          aborted = true;
          return;
        } catch (_) {
          aborted = true;
          rethrow;
        }
        // A finished result is kept even if the run was cancelled meanwhile.
        if (!identical(_workspaces.database, database)) return;
        await _store(database, archive, group.key, outcome, displayPath, (now ?? DateTime.now()).toUtc());
        onProgress(
          group.value.length,
          failedClass: outcome.engine == DecompiledByIn.none,
          currentPath: '$displayPath!/${group.key}',
        );
      }
    }

    final workers = priority == RequestPriorityIn.interactive ? 1 : _client.parallelism.clamp(1, 64);
    await Future.wait([for (var i = 0; i < workers; i++) worker()]);
    if (stopped() || aborted) return _ArchiveRun.stopped;

    final stored = await (database.select(
      database.decompiledClasses,
    )..where((t) => t.archiveSha256.equals(archive))).get();
    if (groups.keys.every({for (final r in stored) r.entryName}.contains)) {
      await database
          .into(database.decompiledArchives)
          .insertOnConflictUpdate(
            DecompiledArchivesCompanion.insert(
              sha256: archive,
              classCount: groups.length,
              failedCount: stored.where((r) => r.engine == DecompiledByIn.none.name).length,
              decompiledAt: (now ?? DateTime.now()).toUtc(),
            ),
          );
    }
    return _ArchiveRun.done;
  }

  // ----- prefetch -----

  /// Opening a class decompiles the rest of its archive in the background (lowest priority), so the next
  /// classes open instantly. One archive at a time: opening a class elsewhere moves it there. Not while a
  /// batch runs (it does the same work). Errors are ignored: the class view shows them when opened.
  void _startPrefetch(WorkspaceDatabase database, String workspacePath, String sha256, String javaExecutable) {
    if (!prefetch || _batchRuns > 0 || _prefetchRun?.sha256 == sha256) return;
    _stopPrefetch();
    final run = _PrefetchRun(sha256);
    _prefetchRun = run;
    run.done = () async {
      try {
        final open = await database
            .customSelect(
              'SELECT 1 FROM archives WHERE sha256 = ?1 AND sha256 NOT IN (SELECT sha256 FROM decompiled_archives)',
              variables: [Variable.withString(sha256)],
            )
            .getSingleOrNull();
        if (open == null || run.cancel.isCompleted) return;
        await _decompileArchive(
          database,
          sha256,
          javaExecutable: javaExecutable,
          libraries: await _librarySet(database, workspacePath),
          priority: RequestPriorityIn.background,
          stopped: () => run.cancel.isCompleted || !identical(_workspaces.database, database),
          cancel: run.cancel.future,
          onProgress: (_, {required failedClass, required currentPath}) {},
        );
      } catch (_) {
        // Shown when the class is opened.
      } finally {
        if (identical(_prefetchRun, run)) _prefetchRun = null;
      }
    }();
  }

  void _stopPrefetch() {
    final run = _prefetchRun;
    _prefetchRun = null;
    if (run != null && !run.cancel.isCompleted) run.cancel.complete();
  }

  /// The running background prefetch (for tests), or `null`.
  Future<void>? get prefetching => _prefetchRun?.done;

  /// Aggregates of the stored decompilation state of the open workspace.
  Future<DecompilationSummaryIn> loadSummary() async {
    final (:database, path: _) = _open();
    final row = await database.customSelect('''
      SELECT
        (SELECT COUNT(*) FROM archives WHERE class_count > 0) AS archives,
        (SELECT COUNT(*) FROM decompiled_archives WHERE sha256 IN (SELECT sha256 FROM archives)) AS done,
        COUNT(c.entry_name) AS classes,
        COALESCE(SUM(c.engine = 'cfr'), 0) AS fallback,
        COALESCE(SUM(c.engine = 'none'), 0) AS failed
      FROM decompiled_classes c WHERE c.archive_sha256 IN (SELECT sha256 FROM archives)
    ''').getSingle();
    return DecompilationSummaryIn(
      archiveCount: row.read<int>('archives'),
      decompiledArchiveCount: row.read<int>('done'),
      classCount: row.read<int>('classes'),
      fallbackCount: row.read<int>('fallback'),
      failedCount: row.read<int>('failed'),
    );
  }

  /// Stops the prefetch and the bridge processes.
  Future<void> close() {
    _stopPrefetch();
    return _client.close();
  }

  // ----- decompilation -----

  Future<_Outcome> _decompileGroup(
    String top,
    List<String> members,
    Map<String, Uint8List> bytes, {
    required String javaExecutable,
    required LibrarySetIn libraries,
    required RequestPriorityIn priority,
    Future<void>? cancel,
  }) async {
    final classes = <String, Uint8List>{for (final m in members) ClassGroups.internalName(m): ?bytes[m]};
    final name = ClassGroups.internalName(top);
    if (!classes.containsKey(name)) {
      return const _Outcome(DecompiledByIn.none, null, 'Class bytes could not be read', timedOut: false);
    }

    Future<String> run(DecompilerEngineIn engine) => _client.decompile(
      javaExecutable: javaExecutable,
      engine: engine,
      className: name,
      classes: classes,
      libraries: libraries,
      priority: priority,
      timeout: timeout,
      cancel: cancel,
    );

    String vineflowerError;
    var vineflowerTimedOut = false;
    try {
      return _Outcome(DecompiledByIn.vineflower, await run(DecompilerEngineIn.vineflower), null, timedOut: false);
    } on BridgeRequestException catch (e) {
      vineflowerError = e.message;
    } on TimeoutException {
      vineflowerError = 'Timed out after ${timeout.inSeconds} s';
      vineflowerTimedOut = true;
    }

    try {
      final source = await run(DecompilerEngineIn.cfr);
      return _Outcome(DecompiledByIn.cfr, source, 'Vineflower: $vineflowerError', timedOut: false);
    } on BridgeRequestException catch (e) {
      return _Outcome(DecompiledByIn.none, null, 'Vineflower: $vineflowerError\nCFR: ${e.message}', timedOut: false);
    } on TimeoutException {
      return _Outcome(
        DecompiledByIn.none,
        null,
        'Vineflower: $vineflowerError\nCFR: Timed out after ${timeout.inSeconds} s',
        timedOut: vineflowerTimedOut,
      );
    }
  }

  // ----- storage -----

  static Future<DecompiledClassIn?> _cached(WorkspaceDatabase database, String sha256, String entryName) async {
    final row = await (database.select(
      database.decompiledClasses,
    )..where((t) => t.archiveSha256.equals(sha256) & t.entryName.equals(entryName))).getSingleOrNull();
    if (row == null) return null;
    return DecompiledClassIn(
      entryName: row.entryName,
      engine: DecompiledByIn.values.asNameMap()[row.engine] ?? DecompiledByIn.none,
      source: row.source,
      error: row.error,
      decompiledAt: row.decompiledAt,
    );
  }

  static Future<void> _store(
    WorkspaceDatabase database,
    String sha256,
    String entryName,
    _Outcome outcome,
    String displayPath,
    DateTime at,
  ) {
    final findingPath = '$displayPath!/$entryName';
    return database.transaction(() async {
      await database
          .into(database.decompiledClasses)
          .insertOnConflictUpdate(
            DecompiledClassesCompanion.insert(
              archiveSha256: sha256,
              entryName: entryName,
              engine: outcome.engine.name,
              source: Value(outcome.source),
              error: Value(outcome.error),
              decompiledAt: at,
            ),
          );
      await (database.delete(
            database.findings,
          )..where((t) => t.source.equals(findingSource) & t.archiveSha256.equals(sha256) & t.path.equals(findingPath)))
          .go();
      if (outcome.engine == DecompiledByIn.none) {
        final error = outcome.error ?? '';
        await database
            .into(database.findings)
            .insert(
              FindingsCompanion.insert(
                source: findingSource,
                kind: (outcome.timedOut ? FindingKindIn.decompilerTimeout : FindingKindIn.decompilerFailed).name,
                path: findingPath,
                detail: Value(error.length > 2000 ? '${error.substring(0, 2000)}…' : error),
                createdAt: at,
                archiveSha256: Value(sha256),
              ),
            );
      }
    });
  }

  /// Keeps the failure count of an archive marked done in sync after a single class was redone.
  static Future<void> _refreshArchiveCounts(WorkspaceDatabase database, String sha256) => database.customStatement(
    '''UPDATE decompiled_archives SET failed_count =
         (SELECT COUNT(*) FROM decompiled_classes WHERE archive_sha256 = ?1 AND engine = 'none')
       WHERE sha256 = ?1''',
    [sha256],
  );

  /// Cached results of archives that are no longer in the inventory.
  static Future<void> _removeStale(WorkspaceDatabase database) => database.transaction(() async {
    await database.customStatement(
      'DELETE FROM decompiled_classes WHERE archive_sha256 NOT IN (SELECT sha256 FROM archives)',
    );
    await database.customStatement('DELETE FROM decompiled_archives WHERE sha256 NOT IN (SELECT sha256 FROM archives)');
  });

  // ----- library context -----

  /// Every archive with classes that exists as a file: inputs and nested archives whose parent was
  /// extracted (jmods are skipped: their classes sit below `classes/`). Recomputed after a scan or
  /// extraction.
  Future<LibrarySetIn> _librarySet(WorkspaceDatabase database, String workspacePath) async {
    final keyRow = await database
        .customSelect(
          'SELECT (SELECT value FROM workspace_meta WHERE key = ?) AS scan, (SELECT COUNT(*) FROM extracted_archives) AS x',
          variables: [Variable.withString(ScanService.lastScanKey)],
        )
        .getSingle();
    final key = '$workspacePath|${keyRow.readNullable<String>('scan')}|${keyRow.read<int>('x')}';
    final cached = _libraries;
    if (cached != null && cached.key == key) return cached;

    final rows = await database.customSelect('''
      SELECT a.sha256, l.path, l.parent_id, pa.sha256 AS parent_sha256, x.name AS x_name, x.disk_path AS x_disk
      FROM archives a
      JOIN archive_locations l ON l.archive_id = a.id
      LEFT JOIN archive_locations pl ON pl.id = l.parent_id
      LEFT JOIN archives pa ON pa.id = pl.archive_id
      LEFT JOIN extracted_entries x ON x.archive_sha256 = pa.sha256 AND x.name = substr(l.path, length(pl.path) + 3)
      WHERE a.class_count > 0 AND a.kind <> 'jmod'
      ORDER BY l.depth, l.id
    ''').get();
    final seen = <String>{};
    final paths = <String>[];
    for (final row in rows) {
      final sha256 = row.read<String>('sha256');
      if (seen.contains(sha256)) continue;
      final String path;
      if (row.readNullable<int>('parent_id') == null) {
        path = row.read<String>('path');
      } else if (row.readNullable<String>('x_name') case final name?) {
        final disk = row.readNullable<String>('x_disk') ?? name;
        path = p.joinAll([
          workspacePath,
          ExtractionService.directoryName,
          row.read<String>('parent_sha256'),
          ...disk.split('/'),
        ]);
      } else {
        continue;
      }
      seen.add(sha256);
      paths.add(path);
    }
    return _libraries = LibrarySetIn(key: key, paths: paths);
  }

  // ----- isolate tasks (built in static functions so that they only capture their inputs) -----

  static List<String> Function(ZipReader reader) _listTask() =>
      (reader) => [
        for (final e in reader.entries)
          if (!e.isDirectory && ClassGroups.isClassEntry(e.name) && e.isSupportedMethod && !e.isEncrypted) e.name,
      ];

  static Map<String, Uint8List> Function(ZipReader reader) _bytesTask(List<String> names) => (reader) {
    final wanted = names.toSet();
    final result = <String, Uint8List>{};
    for (final e in reader.entries) {
      if (!wanted.contains(e.name) || result.containsKey(e.name) || e.uncompressedSize > maxClassBytes) continue;
      try {
        result[e.name] = reader.readAll(e);
      } on Exception {
        // Unreadable entry: the class is reported as failed.
      }
    }
    return result;
  };
}

enum _ArchiveRun { done, skipped, stopped }

final class _PrefetchRun {
  final String sha256;
  final cancel = Completer<void>();
  late final Future<void> done;

  _PrefetchRun(this.sha256);
}

final class _Outcome {
  final DecompiledByIn engine;
  final String? source;
  final String? error;
  final bool timedOut;

  const _Outcome(this.engine, this.source, this.error, {required this.timedOut});
}

/// The bridge client of the app (a small JVM pool per app instance), stopped when the app shuts down.
final decompilerClientProvider = Provider<DecompilerClient>((Ref ref) {
  final client = BridgeProcessClient(jarPath: ref.watch(bridgeJarPathProvider));
  ref.onDispose(client.close);
  return client;
});

final decompilationServiceProvider = Provider<DecompilationService>(
  (Ref ref) => DecompilationService(
    ref.watch(workspaceStoreServiceProvider),
    ref.watch(inspectionServiceProvider),
    ref.watch(decompilerClientProvider),
  ),
);
