import 'package:seclous_jdecompiler/core/extraction/domain/extraction_progress_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';

abstract interface class ExtractionRepo {
  /// Extracts every scanned archive of the open workspace that isn't extracted yet, in the background.
  ///
  /// Returns `false` if it was cancelled (when [cancel] completes, or when the workspace was
  /// closed/switched meanwhile); archives finished until then stay extracted.
  Future<bool> extract({required void Function(ExtractionProgressEntity progress) onProgress, Future<void>? cancel});

  /// The stored extraction state of the open workspace.
  Future<ExtractionSummaryEntity> loadSummary();
}
