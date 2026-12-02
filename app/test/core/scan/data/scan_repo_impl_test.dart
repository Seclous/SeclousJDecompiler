import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

import '../../../services/scan/scan_fixtures.dart';

void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late ScanRepoImpl repo;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('scan_repo_test_');
    final fixtures = ScanFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    repo = ScanRepoImpl(ScanService(store));
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir]);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('scans and maps the summary to entities', () async {
    final progress = <ScanProgressEntity>[];
    expect(await repo.scan(maxNestingDepth: 10, onProgress: progress.add), isTrue);
    expect(progress.last.fraction, 1);

    final summary = await repo.loadSummary();
    expect(summary.isScanned, isTrue);
    expect((summary.archiveCount, summary.uniqueArchiveCount, summary.maxNesting), (8, 7, 2));
    expect((summary.errorCount, summary.warningCount, summary.findingCount), (2, 1, 3));
    expect(summary.largestArchives.first.name, 'core.jar');
    expect(summary.latestFindings.map((f) => f.problem.runtimeType).toSet(), {
      ArchiveCorrupt,
      UnsupportedArchive,
      PathTraversalRejected,
    });
    final slip = summary.latestFindings.firstWhere((f) => f.problem is PathTraversalRejected);
    expect(slip.severity, FindingSeverity.warning);
    expect(slip.path, endsWith('!/../../etc/passwd'));
  });

  test('errors leave the repo as AppException', () async {
    await store.close();
    expect(repo.loadSummary, throwsA(isA<Unexpected>()));
  });

  test('problemOf maps every stored kind', () {
    expect(ScanRepoImpl.problemOf('archiveCorrupt', 'a'), isA<ArchiveCorrupt>());
    expect(ScanRepoImpl.problemOf('unsupportedArchive', 'a'), isA<UnsupportedArchive>());
    expect(ScanRepoImpl.problemOf('pathTraversal', 'a'), isA<PathTraversalRejected>());
    expect(ScanRepoImpl.problemOf('nestingTooDeep', 'a'), isA<NestingTooDeep>());
    expect(ScanRepoImpl.problemOf('permissionDenied', 'a'), isA<PermissionDenied>());
    expect(ScanRepoImpl.problemOf('inputNotFound', 'a'), isA<InputNotFound>());
    expect(ScanRepoImpl.problemOf('checksumMismatch', 'a'), isA<ChecksumMismatch>());
    expect(ScanRepoImpl.problemOf('archiveChanged', 'a'), isA<ArchiveChanged>());
    expect(ScanRepoImpl.problemOf('writeFailed', 'a'), isA<EntryWriteFailed>());
    expect(ScanRepoImpl.problemOf('fromTheFuture', 'a'), isA<Unexpected>());
  });
}
