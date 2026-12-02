import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_progress_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_usecases.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

import '../../../services/scan/scan_fixtures.dart';

void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late ExtractionRepoImpl repo;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('extraction_repo_test_');
    final fixtures = ScanFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    repo = ExtractionRepoImpl(ExtractionService(store));
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir]);
    await ScanService(store).scan(onProgress: (_) {});
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('extracts via the use cases and maps progress and summary to entities', () async {
    expect((await LoadExtractionSummaryUseCase(repo).call()).pendingArchiveCount, 7);

    final progress = <ExtractionProgressEntity>[];
    expect(await ExtractArchivesUseCase(repo).call(onProgress: progress.add), isTrue);
    expect(progress.last.fraction, 1);
    expect(progress.last.filesWritten, 12);

    final summary = await repo.loadSummary();
    expect((summary.extractedArchiveCount, summary.hasPending, summary.fileCount), (7, false, 12));
    expect(summary.byteCount, greaterThan(0));
    expect(summary.directory, p.join(temp.path, 'ws', 'extracted'));
  });

  test('errors leave the repo as AppException', () async {
    await store.close();
    expect(repo.loadSummary, throwsA(isA<Unexpected>()));
    expect(() => repo.extract(onProgress: (_) {}), throwsA(isA<Unexpected>()));
  });
}
