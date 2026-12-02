import 'package:seclous_jdecompiler/core/extraction/domain/extraction_progress_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_repo.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';

final class ExtractArchivesUseCase {
  final ExtractionRepo _repo;
  const ExtractArchivesUseCase(this._repo);

  /// `true` if every pending archive was processed, `false` if the run was cancelled.
  Future<bool> call({required void Function(ExtractionProgressEntity progress) onProgress, Future<void>? cancel}) =>
      _repo.extract(onProgress: onProgress, cancel: cancel);
}

final class LoadExtractionSummaryUseCase {
  final ExtractionRepo _repo;
  const LoadExtractionSummaryUseCase(this._repo);

  Future<ExtractionSummaryEntity> call() => _repo.loadSummary();
}
