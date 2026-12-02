import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_usecases.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

enum ScanJobStatus { idle, running, cancelling }

/// State of the scan job (one per app instance, for the open workspace).
final class ScanJobState {
  final ScanJobStatus status;
  final ScanProgressEntity? progress;
  final DateTime? startedAt;

  /// Error of the last run, if it failed.
  final AppException? error;

  /// `true` if the last run was cancelled.
  final bool cancelled;

  const ScanJobState({
    this.status = ScanJobStatus.idle,
    this.progress,
    this.startedAt,
    this.error,
    this.cancelled = false,
  });

  bool get isActive => status != ScanJobStatus.idle;
}

/// ViewModel of the scan job: start, progress, cancel (F1.8).
///
/// Closing or switching the workspace cancels a running scan. A completed scan reloads [scanSummaryProvider].
/// Errors are kept in [ScanJobState.error]; callers check it after awaiting [start].
final class ScanJobNotifier extends Notifier<ScanJobState> {
  Completer<void>? _cancel;

  @override
  ScanJobState build() {
    ref.listen(workspaceProvider.select((s) => s.value?.path), (previous, next) {
      if (previous != next) cancel();
    });
    ref.onDispose(() => _signalCancel());
    return const ScanJobState();
  }

  Future<void> start() async {
    if (state.isActive) return;
    final scan = ScanWorkspaceUseCase(ref.read(scanRepoProvider));
    final cancel = _cancel = Completer<void>();
    state = ScanJobState(status: ScanJobStatus.running, startedAt: DateTime.now());

    void onProgress(ScanProgressEntity progress) {
      if (!ref.mounted || !identical(_cancel, cancel) || state.status != ScanJobStatus.running) return;
      state = ScanJobState(status: state.status, progress: progress, startedAt: state.startedAt);
    }

    final result = await AsyncValue.guard(() => scan(onProgress: onProgress, cancel: cancel.future));
    if (!ref.mounted) return;
    _cancel = null;
    state = ScanJobState(
      error: result.hasError ? ExceptionMapper.map(result.error!, result.stackTrace) : null,
      cancelled: result.value == false,
    );
    if (result.value == true) ref.invalidate(scanSummaryProvider);
  }

  /// Requests cancellation; the job stops within ~2 s (QS10) and the stored results stay unchanged.
  void cancel() {
    if (!_signalCancel()) return;
    state = ScanJobState(status: ScanJobStatus.cancelling, progress: state.progress, startedAt: state.startedAt);
  }

  bool _signalCancel() {
    final cancel = _cancel;
    if (cancel == null || cancel.isCompleted) return false;
    cancel.complete();
    return true;
  }
}

final scanJobProvider = NotifierProvider<ScanJobNotifier, ScanJobState>(ScanJobNotifier.new);

/// ViewModel of the stored scan results of the open workspace; `null` while none is open.
final class ScanSummaryNotifier extends AsyncNotifier<ScanSummaryEntity?> {
  @override
  FutureOr<ScanSummaryEntity?> build() {
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    if (path == null) return null;
    return LoadScanSummaryUseCase(ref.read(scanRepoProvider)).call();
  }
}

final scanSummaryProvider = AsyncNotifierProvider<ScanSummaryNotifier, ScanSummaryEntity?>(ScanSummaryNotifier.new);
