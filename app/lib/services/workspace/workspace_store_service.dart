import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_in.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Creates, opens and closes the workspace directory (arc42 §5.3): the SQLite database plus an
/// OS-level lock that keeps a second app instance from opening the same workspace.
///
/// At most one workspace is open per service. Later features get the open database from [database].
final class WorkspaceStoreService {
  static const databaseFileName = 'workspace.db';
  static const lockFileName = 'workspace.lock';

  static const _metaName = 'name';
  static const _metaCreatedAt = 'createdAt';

  /// Workspaces locked by this process. `fcntl` locks (Linux) don't conflict within one process,
  /// so this set makes double-opening fail the same way on every OS.
  static final _lockedInProcess = <String>{};

  /// Opens the database executor; replaceable in tests (e.g. to run on the calling isolate).
  final QueryExecutor Function(File file) _openExecutor;

  WorkspaceStoreService({QueryExecutor Function(File file)? openExecutor})
    : _openExecutor = openExecutor ?? _backgroundExecutor;

  _Session? _current;

  /// Database of the open workspace, or `null` if none is open.
  WorkspaceDatabase? get database => _current?.database;

  /// Directory of the open workspace, or `null` if none is open.
  String? get currentPath => _current?.path;

  /// Creates a workspace in [directory], which must be empty or not exist yet, and makes it the
  /// current one (closing the previous one).
  Future<WorkspaceIn> create({
    required String directory,
    required String name,
    required List<String> inputs,
    DateTime? now,
  }) async {
    final path = canonicalPath(directory);
    final resolvedInputs = await _resolveInputs(inputs);
    final dir = Directory(path);
    if (await dir.exists()) {
      if (!await dir.list().isEmpty) throw WorkspaceDirectoryNotEmpty(workspacePath: path);
    } else {
      await dir.create(recursive: true);
    }
    final createdAt = (now ?? DateTime.now()).toUtc();

    try {
      return await _switchTo(path, (database) async {
        await database.batch((batch) {
          batch.insertAll(database.workspaceMeta, [
            WorkspaceMetaCompanion.insert(key: _metaName, value: name),
            WorkspaceMetaCompanion.insert(key: _metaCreatedAt, value: createdAt.toIso8601String()),
          ]);
          _insertInputs(batch, database, resolvedInputs, createdAt);
        });
      });
    } catch (_) {
      // Leave the (previously empty) directory empty, so creating can simply be retried.
      await _deleteWorkspaceFiles(path);
      rethrow;
    }
  }

  /// Opens the existing workspace in [directory] and makes it the current one (closing the previous one).
  Future<WorkspaceIn> open(String directory) async {
    final path = canonicalPath(directory);
    final current = _current;
    if (current != null && _lockKey(path) == _lockKey(current.path)) return _read(current);

    final dbFile = File(p.join(path, databaseFileName));
    if (!await dbFile.exists()) throw WorkspaceNotFound(workspacePath: path);
    return _switchTo(path, (database) async {}, checkHeader: dbFile);
  }

  /// Adds [inputs] to the current workspace; already known inputs are ignored.
  Future<WorkspaceIn> addInputs(List<String> inputs, {DateTime? now}) async {
    final session = _requireSession();
    final resolved = await _resolveInputs(inputs);
    final addedAt = (now ?? DateTime.now()).toUtc();
    await session.database.batch((batch) => _insertInputs(batch, session.database, resolved, addedAt));
    return _read(session);
  }

  /// Closes the current workspace (no-op if none is open).
  Future<void> close() async {
    final session = _current;
    _current = null;
    await session?.dispose();
  }

  /// Absolute, normalized form of [path] (the form stored in the DB and compared for locks).
  static String canonicalPath(String path) => p.normalize(p.absolute(path));

  Future<WorkspaceIn> _switchTo(
    String path,
    Future<void> Function(WorkspaceDatabase database) initialize, {
    File? checkHeader,
  }) async {
    final lock = await _acquireLock(path);
    WorkspaceDatabase? database;
    try {
      if (checkHeader != null) _checkHeader(path, checkHeader);
      database = WorkspaceDatabase(_openExecutor(File(p.join(path, databaseFileName))));
      await initialize(database);
      final session = _Session(path, database, lock);
      final workspace = await _read(session);

      // Only close the previous workspace once the new one is usable.
      final previous = _current;
      _current = session;
      await previous?.dispose();
      return workspace;
    } catch (_) {
      await database?.close();
      await lock.release();
      rethrow;
    }
  }

  /// Rejects files that aren't a workspace DB of this app or come from a newer app version.
  static void _checkHeader(String workspacePath, File dbFile) {
    sqlite.Database? db;
    try {
      db = sqlite.sqlite3.open(dbFile.path, mode: sqlite.OpenMode.readOnly);
      final applicationId = db.select('PRAGMA application_id').single.values.single! as int;
      final version = db.select('PRAGMA user_version').single.values.single! as int;
      if (applicationId != WorkspaceDatabase.applicationId) throw WorkspaceNotFound(workspacePath: workspacePath);
      if (version > WorkspaceDatabase.currentSchemaVersion) {
        throw WorkspaceSchemaMismatch(foundVersion: version, expectedVersion: WorkspaceDatabase.currentSchemaVersion);
      }
    } on sqlite.SqliteException catch (e, st) {
      throw WorkspaceCorrupt(workspacePath: workspacePath, cause: e, stackTrace: st);
    } finally {
      db?.close();
    }
  }

  Future<WorkspaceIn> _read(_Session session) async {
    final database = session.database;
    final meta = {for (final row in await database.select(database.workspaceMeta).get()) row.key: row.value};
    final inputRows = await (database.select(database.inputs)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

    return WorkspaceIn(
      path: session.path,
      name: meta[_metaName] ?? p.basename(session.path),
      createdAt: DateTime.tryParse(meta[_metaCreatedAt] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      inputs: [
        for (final row in inputRows)
          WorkspaceInputIn(
            path: row.path,
            kind: row.kind == InputKindIn.directory.name ? InputKindIn.directory : InputKindIn.file,
            addedAt: row.addedAt,
          ),
      ],
    );
  }

  static void _insertInputs(
    Batch batch,
    WorkspaceDatabase database,
    List<(String, InputKindIn)> inputs,
    DateTime addedAt,
  ) {
    batch.insertAll(database.inputs, [
      for (final (path, kind) in inputs) InputsCompanion.insert(path: path, kind: kind.name, addedAt: addedAt),
    ], mode: InsertMode.insertOrIgnore);
  }

  /// Canonicalizes [inputs] and checks that each exists.
  static Future<List<(String, InputKindIn)>> _resolveInputs(List<String> inputs) async {
    final result = <(String, InputKindIn)>[];
    for (final input in inputs) {
      final path = canonicalPath(input);
      final kind = switch (await FileSystemEntity.type(path)) {
        FileSystemEntityType.directory => InputKindIn.directory,
        FileSystemEntityType.file => InputKindIn.file,
        _ => throw InputNotFound(inputPath: path),
      };
      result.add((path, kind));
    }
    return result;
  }

  static Future<void> _deleteWorkspaceFiles(String path) async {
    for (final name in [databaseFileName, '$databaseFileName-wal', '$databaseFileName-shm', lockFileName]) {
      try {
        final file = File(p.join(path, name));
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // Best effort; the original error is more important.
      }
    }
  }

  _Session _requireSession() => _current ?? (throw StateError('No workspace is open'));

  static Future<_WorkspaceLock> _acquireLock(String path) async {
    final key = _lockKey(path);
    if (!_lockedInProcess.add(key)) throw WorkspaceLocked(workspacePath: path);

    RandomAccessFile? file;
    try {
      file = await File(p.join(path, lockFileName)).open(mode: FileMode.append);
    } catch (_) {
      _lockedInProcess.remove(key);
      rethrow;
    }
    try {
      // Non-blocking: fails right away if another process holds the lock.
      await file.lock(FileLock.exclusive);
    } on FileSystemException catch (e, st) {
      await file.close();
      _lockedInProcess.remove(key);
      throw WorkspaceLocked(workspacePath: path, cause: e, stackTrace: st);
    }
    return _WorkspaceLock(key, file);
  }

  /// Windows paths are case-insensitive.
  static String _lockKey(String path) => Platform.isWindows ? path.toLowerCase() : path;

  static QueryExecutor _backgroundExecutor(File file) =>
      NativeDatabase.createInBackground(file, setup: _setupConnection);

  /// WAL: concurrent readers during batched writes (arc42 R8).
  static void _setupConnection(sqlite.Database database) => database.execute('PRAGMA journal_mode = WAL');
}

/// The OS lock on `workspace.lock`. The file itself stays (harmless); the OS drops the lock on exit/crash.
final class _WorkspaceLock {
  final String _key;
  final RandomAccessFile _file;

  _WorkspaceLock(this._key, this._file);

  Future<void> release() async {
    try {
      await _file.unlock();
      await _file.close();
    } finally {
      WorkspaceStoreService._lockedInProcess.remove(_key);
    }
  }
}

final class _Session {
  final String path;
  final WorkspaceDatabase database;
  final _WorkspaceLock lock;

  _Session(this.path, this.database, this.lock);

  Future<void> dispose() async {
    try {
      await database.close();
    } finally {
      await lock.release();
    }
  }
}

final workspaceStoreServiceProvider = Provider<WorkspaceStoreService>((Ref ref) {
  final service = WorkspaceStoreService();
  ref.onDispose(service.close);
  return service;
});
