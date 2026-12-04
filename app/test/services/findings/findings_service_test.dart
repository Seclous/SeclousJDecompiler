import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/findings/data/findings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/services/findings/findings_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

import '../scan/scan_fixtures.dart';

void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late FindingsService service;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('findings_service_test_');
    final fixtures = ScanFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    service = FindingsService(store);
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir, fixtures.extraJar]);
    await ScanService(store).scan(onProgress: (_) {}, now: DateTime.utc(2026, 12, 2, 9));
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  Future<String> anyArchiveSha256() async {
    final database = store.database!;
    return (await database.select(database.archives).get()).first.sha256;
  }

  Future<void> insertFinding({
    required String source,
    required String kind,
    required String path,
    String? sha256,
    String? detail,
    DateTime? at,
  }) {
    final database = store.database!;
    return database
        .into(database.findings)
        .insert(
          FindingsCompanion.insert(
            source: source,
            kind: kind,
            path: path,
            createdAt: at ?? DateTime.utc(2026, 12, 2, 10),
            detail: Value(detail),
            archiveSha256: Value(sha256),
          ),
        );
  }

  test('without an open workspace loading fails', () async {
    await store.close();
    expect(service.loadAll, throwsStateError);
  });

  test('lists the findings of every job, newest id first, with the archive path of known archives', () async {
    final sha256 = await anyArchiveSha256();
    await insertFinding(source: 'decompile', kind: 'decompilerFailed', path: 'x!/A.class', sha256: sha256, detail: 'e');
    await insertFinding(source: 'index', kind: 'classFileCorrupt', path: 'gone!/B.class', sha256: 'gone');

    final records = await service.loadAll();
    // The fixture scan finds a corrupt archive, an encrypted one and a zip-slip entry.
    expect(records, hasLength(5));
    for (var i = 1; i < records.length; i++) {
      expect(records[i].id, lessThan(records[i - 1].id));
    }

    final gone = records.first;
    expect((gone.source, gone.kind, gone.archiveSha256, gone.archivePath), ('index', 'classFileCorrupt', 'gone', null));

    final decompile = records[1];
    expect(decompile.archiveSha256, sha256);
    expect(decompile.archivePath, isNotNull);
    expect(decompile.detail, 'e');
    expect(decompile.createdAt, DateTime.utc(2026, 12, 2, 10));

    final scan = records.where((r) => r.source == 'scan');
    expect(scan.map((r) => r.kind).toSet(), {'archiveCorrupt', 'unsupportedArchive', 'pathTraversal'});
    expect(scan.every((r) => r.archivePath != null), isTrue);
  });

  group('FindingsRepoImpl', () {
    test('maps kinds, jobs and archives and sorts by time', () async {
      final sha256 = await anyArchiveSha256();
      await insertFinding(
        source: 'decompile',
        kind: 'decompilerTimeout',
        path: '/in/core.jar!/com/acme/A.class',
        sha256: sha256,
        at: DateTime.utc(2026, 12, 2, 11),
      );
      await insertFinding(source: 'future', kind: 'somethingNew', path: '/x', at: DateTime.utc(2026, 12, 1));

      final items = await FindingsRepoImpl(service).loadAll();
      expect(items, hasLength(5));

      final timeout = items.first;
      expect(timeout.type, FindingType.decompilerTimeout);
      expect(timeout.job, FindingJob.decompile);
      expect(timeout.finding.problem, isA<DecompilerTimeout>());
      expect(timeout.classEntry, 'com/acme/A.class');

      final unknown = items.last;
      expect((unknown.type, unknown.job), (FindingType.unknown, FindingJob.unknown));
      expect(unknown.finding.problem, isA<Unexpected>());
      expect(items.where((i) => i.job == FindingJob.scan), hasLength(3));
    });

    test('maps every job source', () {
      expect(['scan', 'extract', 'index', 'decompile', '?'].map(FindingsRepoImpl.jobOf), [
        FindingJob.scan,
        FindingJob.extract,
        FindingJob.indexing,
        FindingJob.decompile,
        FindingJob.unknown,
      ]);
    });

    test('errors are mapped to AppExceptions', () async {
      await store.close();
      expect(FindingsRepoImpl(service).loadAll(), throwsA(isA<AppException>()));
    });
  });
}
