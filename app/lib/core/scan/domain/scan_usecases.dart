import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_repo.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';

/// Scan limits (F1.4).
abstract final class ScanLimits {
  /// Archives nested deeper than this are reported as findings and not scanned.
  static const maxNestingDepth = 10;
}

final class ScanWorkspaceUseCase {
  final ScanRepo _repo;
  const ScanWorkspaceUseCase(this._repo);

  /// `true` if the scan completed and its results are stored, `false` if it was cancelled.
  Future<bool> call({required void Function(ScanProgressEntity progress) onProgress, Future<void>? cancel}) =>
      _repo.scan(maxNestingDepth: ScanLimits.maxNestingDepth, onProgress: onProgress, cancel: cancel);
}

final class LoadScanSummaryUseCase {
  final ScanRepo _repo;
  const LoadScanSummaryUseCase(this._repo);

  Future<ScanSummaryEntity> call() => _repo.loadSummary();
}
