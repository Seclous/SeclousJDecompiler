import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_repo.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompilation_in.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompilation_service.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompiler_client.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_service.dart';

final class DecompilationRepoImpl implements DecompilationRepo {
  final DecompilationService _service;
  final JavaRuntimeService _java;

  const DecompilationRepoImpl(this._service, this._java);

  @override
  Future<DecompiledSourceEntity> decompileClass(
    String sha256,
    String entryName, {
    String? javaPath,
    bool force = false,
  }) => guardExceptions(() async {
    final java = await _java.detect(configuredPath: javaPath);
    final c = await _bridge(
      () => _service.decompileClass(sha256, entryName, javaExecutable: java.executable, force: force),
    );
    return DecompiledSourceEntity(
      entryName: c.entryName,
      engine: _engine(c.engine),
      source: c.source,
      error: c.error,
      decompiledAt: c.decompiledAt,
    );
  });

  @override
  Future<bool> decompileArchives({
    required void Function(DecompileProgressEntity progress) onProgress,
    String? sha256,
    String? javaPath,
    Future<void>? cancel,
  }) => guardExceptions(() async {
    final java = await _java.detect(configuredPath: javaPath);
    return _bridge(
      () => _service.decompileArchives(
        javaExecutable: java.executable,
        sha256: sha256,
        cancel: cancel,
        onProgress: (p) => onProgress(
          DecompileProgressEntity(
            archivesDone: p.archivesDone,
            archivesTotal: p.archivesTotal,
            classesDone: p.classesDone,
            classesTotal: p.classesTotal,
            failed: p.failed,
            currentPath: p.currentPath,
          ),
        ),
      ),
    );
  });

  @override
  Future<DecompilationSummaryEntity> loadSummary() => guardExceptions(() async {
    final s = await _service.loadSummary();
    return DecompilationSummaryEntity(
      archiveCount: s.archiveCount,
      decompiledArchiveCount: s.decompiledArchiveCount,
      classCount: s.classCount,
      fallbackCount: s.fallbackCount,
      failedCount: s.failedCount,
    );
  });

  /// A bridge that can't be started is the only bridge error that reaches the caller.
  static Future<T> _bridge<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on BridgeStartException catch (e, st) {
      throw DecompilerUnavailable(cause: e, stackTrace: st);
    }
  }

  static DecompilerEngine _engine(DecompiledByIn engine) => switch (engine) {
    DecompiledByIn.vineflower => DecompilerEngine.vineflower,
    DecompiledByIn.cfr => DecompilerEngine.cfr,
    DecompiledByIn.none => DecompilerEngine.none,
  };
}

final decompilationRepoProvider = Provider<DecompilationRepo>(
  (Ref ref) => DecompilationRepoImpl(ref.watch(decompilationServiceProvider), ref.watch(javaRuntimeServiceProvider)),
);
