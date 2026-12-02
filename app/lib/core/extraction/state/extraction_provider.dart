import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_progress_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_usecases.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

enum ExtractionJobStatus { idle, running, cancelling }

/// State of the extraction job (one per app instance, for the open workspace).
final class ExtractionJobState {
  final ExtractionJobStatus status;
  final ExtractionProgressEntity? progress;
  final DateTime? startedAt;

  /// Error of the last run, if it failed.
  final AppException? error;

  /// `true` if the last run was cancelled.
  final bool cancelled;

  const ExtractionJobState({
    this.status = ExtractionJobStatus.idle,
    this.progress,
    this.startedAt,
    this.error,
    this.cancelled = false,
  });

  bool get isActive => status != ExtractionJobStatus.idle;
}

/// ViewModel of the extraction job: start, progress, cancel (F2).
///
/// Doesn't start while a scan runs (the scan replaces the inventory the extraction reads). Closing or
/// switching the workspace cancels a running extraction. When a run ends — also cancelled or failed,
/// since finished archives are stored one by one — the extraction summary and the scan summary
/// (findings) are reloaded. Errors are kept in [ExtractionJobState.error]; callers check it after
/// awaiting [start].
final class ExtractionJobNotifier extends Notifier<ExtractionJobState> {
  Completer<void>? _cancel;

  @override
  ExtractionJobState build() {
    ref.listen(workspaceProvider.select((s) => s.value?.path), (previous, next) {
      if (previous != next) cancel();
    });
    ref.onDispose(() => _signalCancel());
    return const ExtractionJobState();
  }

  Future<void> start() async {
    if (state.isActive || ref.read(scanJobProvider).isActive) return;
    final extract = ExtractArchivesUseCase(ref.read(extractionRepoProvider));
    final cancel = _cancel = Completer<void>();
    state = ExtractionJobState(status: ExtractionJobStatus.running, startedAt: DateTime.now());

    void onProgress(ExtractionProgressEntity progress) {
      if (!ref.mounted || !identical(_cancel, cancel) || state.status != ExtractionJobStatus.running) return;
      state = ExtractionJobState(status: state.status, progress: progress, startedAt: state.startedAt);
    }

    final result = await AsyncValue.guard(() => extract(onProgress: onProgress, cancel: cancel.future));
    if (!ref.mounted) return;
    _cancel = null;
    state = ExtractionJobState(
      error: result.hasError ? ExceptionMapper.map(result.error!, result.stackTrace) : null,
      cancelled: result.value == false,
    );
    ref
      ..invalidate(extractionSummaryProvider)
      ..invalidate(scanSummaryProvider);
  }

  /// Requests cancellation; the job stops within ~2 s (QS10). Archives finished so far stay extracted.
  void cancel() {
    if (!_signalCancel()) return;
    state = ExtractionJobState(
      status: ExtractionJobStatus.cancelling,
      progress: state.progress,
      startedAt: state.startedAt,
    );
  }

  bool _signalCancel() {
    final cancel = _cancel;
    if (cancel == null || cancel.isCompleted) return false;
    cancel.complete();
    return true;
  }
}

final extractionJobProvider = NotifierProvider<ExtractionJobNotifier, ExtractionJobState>(ExtractionJobNotifier.new);

/// ViewModel of the stored extraction state of the open workspace; `null` while none is open.
/// Reloads after every completed scan (the inventory it is measured against changes).
final class ExtractionSummaryNotifier extends AsyncNotifier<ExtractionSummaryEntity?> {
  @override
  FutureOr<ExtractionSummaryEntity?> build() {
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
    if (path == null) return null;
    return LoadExtractionSummaryUseCase(ref.read(extractionRepoProvider)).call();
  }
}

final extractionSummaryProvider = AsyncNotifierProvider<ExtractionSummaryNotifier, ExtractionSummaryEntity?>(
  ExtractionSummaryNotifier.new,
);
