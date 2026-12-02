import 'dart:async';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_progress_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_repo.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';

/// In-memory [ExtractionRepo] for use-case, ViewModel and widget tests.
///
/// An extraction reports [progressSteps], then waits for [release] (if set) or a cancel, then stores
/// [nextSummary] as the summary.
final class FakeExtractionRepo implements ExtractionRepo {
  ExtractionSummaryEntity summary;
  ExtractionSummaryEntity nextSummary;
  List<ExtractionProgressEntity> progressSteps;

  /// When set, the extraction waits for it (or a cancellation) before finishing.
  Completer<void>? release;

  /// When set, the next operation throws this.
  AppException? failNext;

  final calls = <String>[];

  FakeExtractionRepo({ExtractionSummaryEntity? summary, ExtractionSummaryEntity? nextSummary})
    : summary = summary ?? pendingSummary,
      nextSummary = nextSummary ?? doneSummary,
      progressSteps = const [progress];

  static const directory = '/analysis/acme-prod/extracted';

  static const progress = ExtractionProgressEntity(
    archivesDone: 2,
    archivesTotal: 8,
    filesWritten: 1500,
    bytesWritten: 3 * 1024 * 1024,
    currentPath: '/data/app.ear!/lib/core.jar',
  );

  static const pendingSummary = ExtractionSummaryEntity(directory: directory, uniqueArchiveCount: 1203);

  static const doneSummary = ExtractionSummaryEntity(
    directory: directory,
    uniqueArchiveCount: 1203,
    extractedArchiveCount: 1203,
    fileCount: 912405,
    byteCount: 3 * 1024 * 1024 * 1024,
    problemCount: 2,
  );

  void _maybeFail() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<bool> extract({
    required void Function(ExtractionProgressEntity progress) onProgress,
    Future<void>? cancel,
  }) async {
    calls.add('extract');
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
  Future<ExtractionSummaryEntity> loadSummary() async {
    calls.add('loadSummary');
    _maybeFail();
    return summary;
  }
}
