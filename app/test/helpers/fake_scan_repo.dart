import 'dart:async';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_repo.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';

/// In-memory [ScanRepo] for use-case, ViewModel and widget tests.
///
/// A scan reports [progressSteps], then waits for [release] (if set) or a cancel, then stores
/// [nextSummary] as the summary.
final class FakeScanRepo implements ScanRepo {
  ScanSummaryEntity summary;
  ScanSummaryEntity nextSummary;
  List<ScanProgressEntity> progressSteps;

  /// When set, the scan waits for it (or a cancellation) before finishing.
  Completer<void>? release;

  /// When set, `loadSummary` keeps throwing this (Riverpod retries failed providers).
  AppException? failSummary;

  /// When set, the next operation throws this.
  AppException? failNext;

  final calls = <String>[];
  int? lastMaxDepth;

  FakeScanRepo({ScanSummaryEntity? summary, ScanSummaryEntity? nextSummary, List<ScanProgressEntity>? progressSteps})
    : summary = summary ?? const ScanSummaryEntity(lastScanAt: null),
      nextSummary = nextSummary ?? scannedSummary(),
      progressSteps = progressSteps ?? const [progress];

  static const progress = ScanProgressEntity(
    filesDone: 1,
    filesTotal: 4,
    discovering: false,
    archivesFound: 3,
    findings: 0,
    currentPath: '/data/app.ear!/web.war',
  );

  static final scannedAt = DateTime.utc(2026, 12, 2, 9, 41);

  static ScanSummaryEntity scannedSummary() => ScanSummaryEntity(
    lastScanAt: scannedAt,
    archiveCount: 4812,
    uniqueArchiveCount: 1203,
    classCount: 912405,
    maxNesting: 4,
    errorCount: 3,
    warningCount: 20,
    classesByMajor: const {52: 300, 55: 220, 61: 850, 65: 600, 69: 60},
    largestArchives: const [
      ArchiveSummaryEntity(
        sha256: 'aa',
        kind: 'jmod',
        size: 25 * 1024 * 1024,
        classCount: 7421,
        minClassMajor: 65,
        maxClassMajor: 65,
        path: '/usr/lib/jvm/jdk-21/jmods/java.base.jmod',
        locationCount: 1,
      ),
      ArchiveSummaryEntity(
        sha256: 'bb',
        kind: 'jar',
        size: 1536,
        classCount: 212,
        minClassMajor: 61,
        maxClassMajor: 65,
        path: '/opt/app.ear!/lib/billing-core.jar',
        locationCount: 14,
      ),
    ],
    latestFindings: [
      FindingEntity(
        problem: const ArchiveCorrupt(archivePath: '/opt/legacy-utils.jar'),
        path: '/opt/legacy-utils.jar',
        detail: 'End of central directory not found',
        createdAt: scannedAt,
      ),
      FindingEntity(
        problem: const PathTraversalRejected(entryName: '/opt/legacy.jar!/../../etc/passwd'),
        path: '/opt/legacy.jar!/../../etc/passwd',
        createdAt: scannedAt,
      ),
    ],
  );

  void _maybeFail() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<bool> scan({
    required int maxNestingDepth,
    required void Function(ScanProgressEntity progress) onProgress,
    Future<void>? cancel,
  }) async {
    calls.add('scan');
    lastMaxDepth = maxNestingDepth;
    _maybeFail();
    progressSteps.forEach(onProgress);

    var cancelled = false;
    final waits = <Future<void>>[
      if (release != null) release!.future,
      if (cancel != null) cancel.then((_) => cancelled = true),
    ];
    if (release != null) await Future.any(waits);
    if (cancelled) return false;
    summary = nextSummary;
    return true;
  }

  @override
  Future<ScanSummaryEntity> loadSummary() async {
    calls.add('loadSummary');
    if (failSummary case final failure?) throw failure;
    _maybeFail();
    return summary;
  }
}
