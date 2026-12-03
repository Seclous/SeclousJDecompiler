import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_limits.dart';
import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_repo.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_usecases.dart';
import 'package:seclous_jdecompiler/services/scan/scan_in.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_summary_in.dart';

final class ScanRepoImpl implements ScanRepo {
  final ScanService _service;

  const ScanRepoImpl(this._service);

  @override
  Future<bool> scan({
    required int maxNestingDepth,
    required void Function(ScanProgressEntity progress) onProgress,
    Future<void>? cancel,
  }) => guardExceptions(
    () => _service.scan(
      maxDepth: maxNestingDepth,
      cancel: cancel,
      onProgress: (p) => onProgress(
        ScanProgressEntity(
          filesDone: p.filesDone,
          filesTotal: p.filesTotal,
          discovering: p.discovering,
          archivesFound: p.archivesFound,
          findings: p.findings,
          currentPath: p.currentPath,
        ),
      ),
    ),
  );

  @override
  Future<ScanSummaryEntity> loadSummary() => guardExceptions(() async {
    final summary = await _service.loadSummary();
    final findings = summary.findingCounts.entries.map(
      (e) => (FindingEntity.severityOf(problemOf(e.key, '')), e.value),
    );

    return ScanSummaryEntity(
      lastScanAt: summary.lastScanAt,
      archiveCount: summary.locationCount,
      uniqueArchiveCount: summary.uniqueArchiveCount,
      classCount: summary.classCount,
      maxNesting: summary.maxDepth,
      errorCount: findings.where((f) => f.$1 == FindingSeverity.error).fold(0, (sum, f) => sum + f.$2),
      warningCount: findings.where((f) => f.$1 == FindingSeverity.warning).fold(0, (sum, f) => sum + f.$2),
      classesByMajor: Map.unmodifiable(summary.classesByMajor),
      largestArchives: [for (final a in summary.largestArchives) _toArchive(a)],
      latestFindings: [
        for (final f in summary.latestFindings)
          FindingEntity(problem: problemOf(f.kind, f.path), path: f.path, detail: f.detail, createdAt: f.createdAt),
      ],
    );
  });

  /// Maps a stored finding kind (a [FindingKindIn] name) to its [AppException]; unknown kinds
  /// (e.g. from a newer app version) become [Unexpected].
  static AppException problemOf(String kind, String path) {
    final kindIn = FindingKindIn.values.asNameMap()[kind];
    return switch (kindIn) {
      FindingKindIn.archiveCorrupt => ArchiveCorrupt(archivePath: path),
      FindingKindIn.unsupportedArchive => UnsupportedArchive(archivePath: path),
      FindingKindIn.pathTraversal => PathTraversalRejected(entryName: path),
      FindingKindIn.nestingTooDeep => NestingTooDeep(archivePath: path, maxDepth: ScanLimits.maxNestingDepth),
      FindingKindIn.permissionDenied => PermissionDenied(path: path),
      FindingKindIn.inputNotFound => InputNotFound(inputPath: path),
      FindingKindIn.checksumMismatch => ChecksumMismatch(entryPath: path),
      FindingKindIn.archiveChanged => ArchiveChanged(archivePath: path),
      FindingKindIn.writeFailed => EntryWriteFailed(entryPath: path),
      FindingKindIn.decompilerFailed => DecompilerFailed(className: path),
      FindingKindIn.decompilerTimeout => DecompilerTimeout(className: path, timeout: DecompilationLimits.timeout),
      FindingKindIn.classFileCorrupt => ClassFileCorrupt(entryPath: path),
      null => const Unexpected(),
    };
  }

  static ArchiveSummaryEntity _toArchive(ArchiveSummaryIn a) => ArchiveSummaryEntity(
    sha256: a.sha256,
    kind: a.kind,
    size: a.size,
    classCount: a.classCount,
    minClassMajor: a.minClassMajor,
    maxClassMajor: a.maxClassMajor,
    path: a.firstPath,
    locationCount: a.locationCount,
  );
}

final scanRepoProvider = Provider<ScanRepo>((Ref ref) => ScanRepoImpl(ref.watch(scanServiceProvider)));
