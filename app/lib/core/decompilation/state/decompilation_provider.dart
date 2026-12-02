import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/decompilation/data/decompilation_repo_impl.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_usecases.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

/// ViewModel of a class's decompiled source (F4.2): cached or decompiled on first open. Re-runs when the
/// workspace, the inventory or the configured Java changes; [retry] decompiles again ignoring the cache.
final class DecompiledSourceNotifier extends AsyncNotifier<DecompiledSourceEntity> {
  final EntryKey key;

  DecompiledSourceNotifier(this.key);

  @override
  FutureOr<DecompiledSourceEntity> build() async {
    ref
      ..watch(workspaceProvider.select((s) => s.value?.path))
      ..watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
    final javaPath = await ref.watch(settingsProvider.selectAsync((s) => s.javaPath));
    return DecompileClassUseCase(ref.read(decompilationRepoProvider))
        .call(key.sha256, key.entry.name, javaPath: javaPath);
  }

  Future<void> retry() async {
    final decompile = DecompileClassUseCase(ref.read(decompilationRepoProvider));
    final javaPath = ref.read(settingsProvider).value?.javaPath;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => decompile(key.sha256, key.entry.name, javaPath: javaPath, force: true));
    ref.invalidate(decompilationSummaryProvider);
  }
}

final decompiledSourceProvider = AsyncNotifierProvider.autoDispose
    .family<DecompiledSourceNotifier, DecompiledSourceEntity, EntryKey>(DecompiledSourceNotifier.new);

enum DecompileJobStatus { idle, running, cancelling }

/// State of the batch decompilation job (one per app instance, for the open workspace).
final class DecompileJobState {
  final DecompileJobStatus status;
  final DecompileProgressEntity? progress;
  final DateTime? startedAt;

  /// Archive the run is limited to, or `null` for the whole workspace.
  final String? sha256;

  /// Error of the last run, if it failed.
  final AppException? error;

  /// `true` if the last run was cancelled.
  final bool cancelled;

  const DecompileJobState({
    this.status = DecompileJobStatus.idle,
    this.progress,
    this.startedAt,
    this.sha256,
    this.error,
    this.cancelled = false,
  });

  bool get isActive => status != DecompileJobStatus.idle;
}

/// ViewModel of the batch decompilation job (F4.3): start (one archive or the whole workspace), progress,
/// cancel. Doesn't start while a scan runs; switching the workspace cancels it. Classes finished before a
/// cancel or failure stay cached. Errors are kept in [DecompileJobState.error]; callers check it after
/// awaiting [start].
final class DecompileJobNotifier extends Notifier<DecompileJobState> {
  Completer<void>? _cancel;

  @override
  DecompileJobState build() {
    ref.listen(workspaceProvider.select((s) => s.value?.path), (previous, next) {
      if (previous != next) cancel();
    });
    ref.onDispose(() => _signalCancel());
    return const DecompileJobState();
  }

  Future<void> start({String? sha256}) async {
    if (state.isActive || ref.read(scanJobProvider).isActive) return;
    final decompile = DecompileArchivesUseCase(ref.read(decompilationRepoProvider));
    final javaPath = ref.read(settingsProvider).value?.javaPath;
    final cancel = _cancel = Completer<void>();
    state = DecompileJobState(status: DecompileJobStatus.running, startedAt: DateTime.now(), sha256: sha256);

    void onProgress(DecompileProgressEntity progress) {
      if (!ref.mounted || !identical(_cancel, cancel) || state.status != DecompileJobStatus.running) return;
      state = DecompileJobState(
        status: state.status,
        progress: progress,
        startedAt: state.startedAt,
        sha256: state.sha256,
      );
    }

    final result = await AsyncValue.guard(
      () => decompile(onProgress: onProgress, sha256: sha256, javaPath: javaPath, cancel: cancel.future),
    );
    if (!ref.mounted) return;
    _cancel = null;
    state = DecompileJobState(
      sha256: sha256,
      error: result.hasError ? ExceptionMapper.map(result.error!, result.stackTrace) : null,
      cancelled: result.value == false,
    );
    ref
      ..invalidate(decompilationSummaryProvider)
      ..invalidate(scanSummaryProvider)
      ..invalidate(archiveListProvider);
    if (sha256 != null) ref.invalidate(archiveDetailProvider(sha256));
  }

  /// Requests cancellation; a running decompilation is stopped right away (QS10).
  void cancel() {
    if (!_signalCancel()) return;
    state = DecompileJobState(
      status: DecompileJobStatus.cancelling,
      progress: state.progress,
      startedAt: state.startedAt,
      sha256: state.sha256,
    );
  }

  bool _signalCancel() {
    final cancel = _cancel;
    if (cancel == null || cancel.isCompleted) return false;
    cancel.complete();
    return true;
  }
}

final decompileJobProvider = NotifierProvider<DecompileJobNotifier, DecompileJobState>(DecompileJobNotifier.new);

/// ViewModel of the stored decompilation state of the open workspace; `null` while none is open or it
/// hasn't been scanned.
final class DecompilationSummaryNotifier extends AsyncNotifier<DecompilationSummaryEntity?> {
  @override
  FutureOr<DecompilationSummaryEntity?> build() {
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    final scannedAt = ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
    if (path == null || scannedAt == null) return null;
    return LoadDecompilationSummaryUseCase(ref.read(decompilationRepoProvider)).call();
  }
}

final decompilationSummaryProvider = AsyncNotifierProvider<DecompilationSummaryNotifier, DecompilationSummaryEntity?>(
  DecompilationSummaryNotifier.new,
);
