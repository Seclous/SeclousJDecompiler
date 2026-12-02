import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';

abstract interface class ScanRepo {
  /// Scans all inputs of the open workspace in the background and replaces the stored scan results.
  ///
  /// Returns `false` if the scan was cancelled (when [cancel] completes, or when the workspace was
  /// closed/switched meanwhile); the previous results then stay as they were.
  Future<bool> scan({
    required int maxNestingDepth,
    required void Function(ScanProgressEntity progress) onProgress,
    Future<void>? cancel,
  });

  /// The stored results of the open workspace.
  Future<ScanSummaryEntity> loadSummary();
}
