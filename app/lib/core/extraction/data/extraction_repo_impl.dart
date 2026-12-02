import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_progress_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_repo.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';

final class ExtractionRepoImpl implements ExtractionRepo {
  final ExtractionService _service;

  const ExtractionRepoImpl(this._service);

  @override
  Future<bool> extract({required void Function(ExtractionProgressEntity progress) onProgress, Future<void>? cancel}) =>
      guardExceptions(
        () => _service.extract(
          cancel: cancel,
          onProgress: (p) => onProgress(
            ExtractionProgressEntity(
              archivesDone: p.archivesDone,
              archivesTotal: p.archivesTotal,
              filesWritten: p.filesWritten,
              bytesWritten: p.bytesWritten,
              currentPath: p.currentPath,
            ),
          ),
        ),
      );

  @override
  Future<ExtractionSummaryEntity> loadSummary() => guardExceptions(() async {
    final s = await _service.loadSummary();
    return ExtractionSummaryEntity(
      directory: s.directory,
      uniqueArchiveCount: s.uniqueArchiveCount,
      extractedArchiveCount: s.extractedArchiveCount,
      fileCount: s.fileCount,
      byteCount: s.byteCount,
      problemCount: s.problemCount,
    );
  });
}

final extractionRepoProvider = Provider<ExtractionRepo>(
  (Ref ref) => ExtractionRepoImpl(ref.watch(extractionServiceProvider)),
);
