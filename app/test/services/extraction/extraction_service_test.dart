import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/extraction/extraction_in.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_isolate_runner.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../helpers/zip_builder.dart';
import '../scan/scan_fixtures.dart';

void main() {
  late Directory temp;
  late ScanFixtures fixtures;
  late WorkspaceStoreService store;
  late ScanService scan;
  late ExtractionService service;
  late String wsPath;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('extraction_service_test_');
    fixtures = ScanFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    scan = ScanService(store);
    service = ExtractionService(store);
    wsPath = p.join(temp.path, 'ws');
    await store.create(directory: wsPath, name: 'ws', inputs: [fixtures.inputDir, fixtures.extraJar]);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  WorkspaceDatabase db() => store.database!;
  String sha(List<int> bytes) => sha256.convert(bytes).toString();
  String extracted(String archiveSha, String diskPath) =>
      p.joinAll([wsPath, ExtractionService.directoryName, archiveSha, ...diskPath.split('/')]);

  Future<Map<String, ExtractedEntryRow>> entriesOf(String archiveSha) async => {
    for (final row in await (db().select(
      db().extractedEntries,
    )..where((t) => t.archiveSha256.equals(archiveSha))).get())
      row.name: row,
  };

  Future<void> expectExtracted(String archiveSha, List<ZipTestEntry> expected) async {
    final entries = await entriesOf(archiveSha);
    for (final e in expected) {
      final row = entries[e.name];
      expect(row, isNotNull, reason: "${e.name} not in ${entries.keys}");
      if (row!.isDirectory) continue;
      expect(File(extracted(archiveSha, row.diskPath ?? row.name)).readAsBytesSync(), e.data, reason: e.name);
      expect(row.verified, isTrue);
      expect(row.size, e.data.length);
    }
  }

  Future<Map<String, int>> findingsBySource(String source) async {
    final rows = await (db().select(db().findings)..where((t) => t.source.equals(source))).get();
    return {for (final r in rows) r.kind: rows.where((x) => x.kind == r.kind).length};
  }

  test('before extracting, the summary shows nothing extracted', () async {
    await scan.scan(onProgress: (_) {});
    final summary = await service.loadSummary();
    expect(summary.uniqueArchiveCount, 7);
    expect((summary.extractedArchiveCount, summary.fileCount, summary.byteCount), (0, 0, 0));
    expect(summary.directory, p.join(wsPath, 'extracted'));
  });

  test('extracts every unique archive byte-identically, nested ones from their extracted parent', () async {
    await scan.scan(onProgress: (_) {});
    final progress = <ExtractProgressIn>[];

    expect(await service.extract(onProgress: progress.add), isTrue);

    final coreSha = sha(fixtures.coreJar);
    await expectExtracted(sha(fixtures.earBytes), [
      ZipTestEntry('META-INF/application.xml', '<application/>'.codeUnits),
      ZipTestEntry('web.war', fixtures.war),
      ZipTestEntry('lib/core.jar', fixtures.coreJar),
    ]);
    await expectExtracted(sha(fixtures.war), [ZipTestEntry('WEB-INF/lib/core.jar', fixtures.coreJar)]);
    await expectExtracted(coreSha, [
      ZipTestEntry.dir('com/acme/'),
      ZipTestEntry('com/acme/A.class', classBytes(61)),
      ZipTestEntry('META-INF/versions/21/com/acme/A.class', classBytes(65)),
      ZipTestEntry('README.txt', List.filled(100, 0x41)),
    ]);
    // jmod: the 4-byte header is not part of any entry.
    final jmod = File(p.join(fixtures.inputDir, 'sub', 'java.base.jmod')).readAsBytesSync();
    await expectExtracted(sha(jmod), [ZipTestEntry('classes/java/lang/Object.class', classBytes(65))]);

    // The zip-slip entry is never written; nothing outside the archive folders exists.
    expect((await entriesOf(sha(fixtures.earBytes))).keys, isNot(contains('../../etc/passwd')));
    expect(Directory(p.join(wsPath, 'extracted')).listSync().map((e) => p.basename(e.path)).toSet(), hasLength(7));

    final summary = await service.loadSummary();
    expect(summary.extractedArchiveCount, 7);
    // ear 3 + war 2 + core 4 + renamed 1 + jmod 1 + secret 1 (encrypted one skipped).
    expect(summary.fileCount, 12);
    // zip slip (ear) + encrypted entry (secret) + unreadable archive (broken).
    expect(summary.problemCount, 3);
    // All three were reported by the scan already.
    expect(await findingsBySource(ExtractionService.findingSource), isEmpty);
    expect(progress.last.archivesDone, 7);
    expect(progress.last.archivesTotal, 7);
  });

  test('a second run has nothing to do and keeps the extracted files', () async {
    await scan.scan(onProgress: (_) {});
    await service.extract(onProgress: (_) {});
    final marker = File(extracted(sha(fixtures.coreJar), 'README.txt'));
    final modified = marker.lastModifiedSync();

    final progress = <ExtractProgressIn>[];
    expect(await service.extract(onProgress: progress.add), isTrue);

    expect(progress, isEmpty);
    expect(marker.lastModifiedSync(), modified);
  });

  test('after a rescan only new archives are extracted and vanished ones are removed', () async {
    await scan.scan(onProgress: (_) {});
    await service.extract(onProgress: (_) {});
    final renamedSha = sha(File(p.join(fixtures.inputDir, 'sub', 'renamed.bin')).readAsBytesSync());
    await File(p.join(fixtures.inputDir, 'sub', 'renamed.bin')).delete();
    final added = buildZip([ZipTestEntry('New.class', classBytes(69))]);
    await File(p.join(fixtures.inputDir, 'added.jar')).writeAsBytes(added);
    await scan.scan(onProgress: (_) {});

    final progress = <ExtractProgressIn>[];
    await service.extract(onProgress: progress.add);

    expect(progress.last.archivesTotal, 1);
    await expectExtracted(sha(added), [ZipTestEntry('New.class', classBytes(69))]);
    expect(Directory(p.join(wsPath, 'extracted', renamedSha)).existsSync(), isFalse);
    expect(await entriesOf(renamedSha), isEmpty);
    expect((await service.loadSummary()).extractedArchiveCount, 7);
  });

  test('names the file system cannot hold are escaped and mapped to their originals (QS2)', () async {
    final longName = 'p/${'n' * 300}/X.class';
    final entries = [
      ZipTestEntry('a.class', classBytes(52)),
      ZipTestEntry('A.class', classBytes(55)),
      ZipTestEntry('CON.class', classBytes(61)),
      ZipTestEntry('id:1?.txt', 'colon'.codeUnits),
      ZipTestEntry(longName, classBytes(65)),
      ZipTestEntry('${'deep/' * 60}Z.class', classBytes(65)),
    ];
    final bytes = buildZip(entries);
    await store.close();
    final dir = p.join(temp.path, 'names');
    await Directory(dir).create();
    final jar = p.join(dir, 'names.jar');
    await File(jar).writeAsBytes(bytes);
    await store.create(directory: p.join(temp.path, 'ws2'), name: 'ws2', inputs: [jar]);
    wsPath = p.join(temp.path, 'ws2');
    await scan.scan(onProgress: (_) {});

    await service.extract(onProgress: (_) {});

    await expectExtracted(sha(bytes), entries);
    final rows = await entriesOf(sha(bytes));
    expect(rows['a.class']!.diskPath, isNull);
    expect(rows['A.class']!.diskPath, 'A%~1.class');
    expect(rows['CON.class']!.diskPath, '%43ON.class');
    expect(rows['id:1?.txt']!.diskPath, 'id%3A1%3F.txt');
    expect(rows[longName]!.diskPath, matches(RegExp(r'^p/n+%#[0-9a-f]{8}/X\.class$')));
  });

  test('a checksum mismatch keeps the bytes as read and is reported', () async {
    final data = 'payload'.codeUnits;
    final bytes = buildZip([
      ZipTestEntry('bad.txt', data, crc: 0x1234),
      ZipTestEntry('bad2.txt', data, crc: 0x1234),
      ZipTestEntry('ok.txt', data),
    ]);
    await File(p.join(fixtures.inputDir, 'crc.zip')).writeAsBytes(bytes);
    await scan.scan(onProgress: (_) {});

    await service.extract(onProgress: (_) {});

    final rows = await entriesOf(sha(bytes));
    expect(rows['bad.txt']!.verified, isFalse);
    expect(rows['ok.txt']!.verified, isTrue);
    expect(File(extracted(sha(bytes), 'bad.txt')).readAsBytesSync(), data);
    final findings = await (db().select(db().findings)..where((t) => t.source.equals('extract'))).get();
    expect(findings.single.kind, 'checksumMismatch');
    expect(findings.single.path, endsWith('crc.zip!/bad.txt'));
    expect(findings.single.detail, contains('(+1 more)'));
    expect(findings.single.archiveSha256, sha(bytes));
  });

  test('an archive that changed since the scan is reported and stays pending', () async {
    await scan.scan(onProgress: (_) {});
    final renamed = File(p.join(fixtures.inputDir, 'sub', 'renamed.bin'));
    final originalSha = sha(renamed.readAsBytesSync());
    await renamed.writeAsBytes(buildZip([ZipTestEntry('changed.txt', 'x'.codeUnits)]));

    expect(await service.extract(onProgress: (_) {}), isTrue);

    expect(await findingsBySource('extract'), {'archiveChanged': 1});
    expect((await service.loadSummary()).extractedArchiveCount, 6);
    expect(Directory(p.join(wsPath, 'extracted', originalSha)).existsSync(), isFalse);

    // A rescan picks up the new content; its findings go away with the old archive.
    await scan.scan(onProgress: (_) {});
    expect(await findingsBySource('extract'), isEmpty);
    await service.extract(onProgress: (_) {});
    expect((await service.loadSummary()).extractedArchiveCount, 7);
  });

  test('a cancelled run returns false; finished archives are kept, partial folders removed next time', () async {
    await scan.scan(onProgress: (_) {});

    expect(await service.extract(onProgress: (_) {}, cancel: Future<void>.value()), isFalse);
    expect(await service.extract(onProgress: (_) {}), isTrue);
    expect((await service.loadSummary()).extractedArchiveCount, 7);
  });

  test('results are not stored if the workspace was switched meanwhile', () async {
    await scan.scan(onProgress: (_) {});
    final release = Completer<void>();
    final run = ExtractionService(store, runner: _GatedRunner(release.future)).extract(onProgress: (_) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await store.create(directory: p.join(temp.path, 'other'), name: 'other', inputs: const []);
    release.complete();

    expect(await run, isFalse);
    expect(await db().select(db().extractedArchives).get(), isEmpty);
  });

  test('extracting without an open workspace is a programming error', () async {
    await store.close();
    expect(() => service.extract(onProgress: (_) {}), throwsStateError);
    expect(service.loadSummary, throwsStateError);
  });

  test('a version-2 workspace is migrated to the extraction schema on open', () async {
    await store.close();
    final dir = p.join(temp.path, 'v2');
    await Directory(dir).create();
    final db = sqlite.sqlite3.open(p.join(dir, WorkspaceStoreService.databaseFileName));
    db
      ..execute('CREATE TABLE workspace_meta (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)')
      ..execute(
        'CREATE TABLE inputs (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, path TEXT NOT NULL UNIQUE, '
        'kind TEXT NOT NULL, added_at TEXT NOT NULL)',
      )
      ..execute(
        'CREATE TABLE archives (id INTEGER NOT NULL PRIMARY KEY, sha256 TEXT NOT NULL UNIQUE, size INTEGER NOT NULL, '
        'kind TEXT NOT NULL, entry_count INTEGER NOT NULL, class_count INTEGER NOT NULL, min_class_major INTEGER, '
        'max_class_major INTEGER)',
      )
      ..execute(
        'CREATE TABLE archive_class_versions (archive_id INTEGER NOT NULL REFERENCES archives (id) ON DELETE CASCADE, '
        'major INTEGER NOT NULL, count INTEGER NOT NULL, PRIMARY KEY (archive_id, major))',
      )
      ..execute(
        'CREATE TABLE archive_locations (id INTEGER NOT NULL PRIMARY KEY, archive_id INTEGER NOT NULL REFERENCES '
        'archives (id) ON DELETE CASCADE, parent_id INTEGER REFERENCES archive_locations (id) ON DELETE CASCADE, '
        'input_id INTEGER NOT NULL REFERENCES inputs (id), path TEXT NOT NULL, depth INTEGER NOT NULL)',
      )
      ..execute(
        'CREATE TABLE loose_classes (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, input_id INTEGER NOT NULL '
        'REFERENCES inputs (id), path TEXT NOT NULL, size INTEGER NOT NULL, major INTEGER NOT NULL, '
        'minor INTEGER NOT NULL)',
      )
      ..execute(
        'CREATE TABLE findings (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, source TEXT NOT NULL, '
        'kind TEXT NOT NULL, path TEXT NOT NULL, detail TEXT, created_at TEXT NOT NULL)',
      )
      ..execute("INSERT INTO workspace_meta VALUES ('name', 'old')")
      ..execute("INSERT INTO inputs (path, kind, added_at) VALUES (?, 'directory', '2026-12-01T00:00:00.000Z')", [
        fixtures.inputDir,
      ])
      ..execute(
        "INSERT INTO findings (source, kind, path, created_at) VALUES ('scan', 'archiveCorrupt', 'x', "
        "'2026-12-01T00:00:00.000Z')",
      )
      ..execute('PRAGMA application_id = ${WorkspaceDatabase.applicationId}')
      ..execute('PRAGMA user_version = 2')
      ..close();

    await store.open(dir);
    wsPath = dir;
    expect((await store.database!.select(store.database!.findings).get()).single.archiveSha256, isNull);
    await scan.scan(onProgress: (_) {});
    expect(await service.extract(onProgress: (_) {}), isTrue);
    expect((await service.loadSummary()).extractedArchiveCount, 7);
  });
}

/// Delivers the real result only once [_release] completes.
final class _GatedRunner extends ExtractionIsolateRunner {
  final Future<void> _release;

  const _GatedRunner(this._release);

  @override
  Future<int?> run({
    required List<ExtractTaskIn> tasks,
    required String root,
    required Set<String> keep,
    required void Function(ExtractedArchiveIn archive) onArchive,
    required void Function(ExtractProgressIn progress) onProgress,
    Future<void>? cancel,
  }) async {
    final archives = <ExtractedArchiveIn>[];
    final result = await super.run(
      tasks: tasks,
      root: root,
      keep: keep,
      onArchive: archives.add,
      onProgress: onProgress,
    );
    await _release;
    archives.forEach(onArchive);
    return result;
  }
}
