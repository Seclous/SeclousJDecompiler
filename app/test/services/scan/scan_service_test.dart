import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/scan/scan_in.dart';
import 'package:seclous_jdecompiler/services/scan/scan_isolate_runner.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'scan_fixtures.dart';

void main() {
  late Directory temp;
  late ScanFixtures fixtures;
  late WorkspaceStoreService store;
  late ScanService service;
  late String wsPath;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('scan_service_test_');
    fixtures = ScanFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    service = ScanService(store);
    wsPath = p.join(temp.path, 'ws');
    await store.create(directory: wsPath, name: 'ws', inputs: [fixtures.inputDir, fixtures.extraJar]);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('before the first scan the summary is empty', () async {
    final summary = await service.loadSummary();
    expect(summary.lastScanAt, isNull);
    expect((summary.locationCount, summary.uniqueArchiveCount, summary.classCount), (0, 0, 0));
    expect(summary.largestArchives, isEmpty);
  });

  test('stores the scan results and aggregates them', () async {
    final progress = <ScanProgressIn>[];
    final now = DateTime.utc(2026, 12, 2, 12);

    expect(await service.scan(onProgress: progress.add, now: now), isTrue);

    final summary = await service.loadSummary(top: 3);
    expect(summary.lastScanAt, now);
    expect(summary.locationCount, 9);
    expect(summary.uniqueArchiveCount, 7); // core.jar three times
    // core 3 + war 1 + renamed 1 + jmod 1 + secret 1 + loose 1 (ear/broken have no classes).
    expect(summary.classCount, 8);
    expect(summary.maxDepth, 2);
    expect(summary.classesByMajor, {52: 2, 55: 2, 61: 1, 65: 3});
    expect(summary.findingCounts, {'archiveCorrupt': 1, 'unsupportedArchive': 1, 'pathTraversal': 1});

    final largest = summary.largestArchives.first;
    expect(largest.classCount, 3);
    expect(largest.locationCount, 3);
    expect(largest.firstPath, endsWith('core.jar'));
    expect((largest.minClassMajor, largest.maxClassMajor), (61, 65));
    expect(summary.largestArchives, hasLength(3));
    expect(summary.latestFindings, hasLength(3));
    expect(summary.latestFindings.first.createdAt, now);
    expect(progress, isNotEmpty);
    expect(Directory(p.join(wsPath, ScanService.tempDirectory, 'scan')).existsSync(), isFalse);
  });

  test('a rescan replaces the previous results but keeps findings of other jobs', () async {
    await service.scan(onProgress: (_) {});
    final database = store.database!;
    await database
        .into(database.findings)
        .insert(
          FindingsCompanion.insert(
            source: 'decompile',
            kind: 'other',
            path: 'x',
            detail: const Value(null),
            createdAt: DateTime.utc(2026),
          ),
        );
    await File(p.join(fixtures.inputDir, 'broken.jar')).delete();

    await service.scan(onProgress: (_) {});

    final summary = await service.loadSummary();
    expect(summary.locationCount, 8);
    expect(summary.findingCounts, {'unsupportedArchive': 1, 'pathTraversal': 1, 'other': 1});
  });

  test('a cancelled scan returns false and keeps the previous results', () async {
    await service.scan(onProgress: (_) {});
    await File(p.join(fixtures.inputDir, 'broken.jar')).delete();

    final cancelled = await service.scan(onProgress: (_) {}, cancel: Future<void>.value());

    expect(cancelled, isFalse);
    expect((await service.loadSummary()).locationCount, 9);
  });

  test('results are dropped if the workspace was switched meanwhile', () async {
    final release = Completer<void>();
    final scan = ScanService(store, runner: _GatedRunner(release.future)).scan(onProgress: (_) {});
    await store.create(directory: p.join(temp.path, 'other'), name: 'other', inputs: const []);
    release.complete();

    expect(await scan, isFalse);
    expect((await service.loadSummary()).lastScanAt, isNull);
  });

  test('scanning without an open workspace is a programming error', () async {
    await store.close();
    expect(() => service.scan(onProgress: (_) {}), throwsStateError);
    expect(service.loadSummary, throwsStateError);
  });

  test('a version-1 workspace is migrated to the scan schema on open', () async {
    await store.close();
    final dir = p.join(temp.path, 'v1');
    await Directory(dir).create();
    final db = sqlite.sqlite3.open(p.join(dir, WorkspaceStoreService.databaseFileName));
    db
      ..execute('CREATE TABLE workspace_meta (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)')
      ..execute(
        'CREATE TABLE inputs (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, path TEXT NOT NULL UNIQUE, '
        'kind TEXT NOT NULL, added_at TEXT NOT NULL)',
      )
      ..execute("INSERT INTO workspace_meta VALUES ('name', 'old')")
      ..execute("INSERT INTO inputs (path, kind, added_at) VALUES (?, 'directory', '2026-12-01T00:00:00.000Z')", [
        fixtures.inputDir,
      ])
      ..execute('PRAGMA application_id = ${WorkspaceDatabase.applicationId}')
      ..execute('PRAGMA user_version = 1')
      ..close();

    final ws = await store.open(dir);
    expect(ws.name, 'old');
    expect(await service.scan(onProgress: (_) {}), isTrue);
    expect((await service.loadSummary()).locationCount, 8);
  });
}

/// Delivers the real scan result only once [_release] completes.
final class _GatedRunner extends ScanIsolateRunner {
  final Future<void> _release;

  const _GatedRunner(this._release);

  @override
  Future<ScanResultIn?> run({
    required List<ScanInputIn> inputs,
    required String tempDirectory,
    required void Function(ScanProgressIn progress) onProgress,
    Future<void>? cancel,
    int maxDepth = 10,
    int memoryLimit = 64 * 1024 * 1024,
  }) async {
    final result = await super.run(inputs: inputs, tempDirectory: tempDirectory, onProgress: onProgress);
    await _release;
    return result;
  }
}
