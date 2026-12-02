import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_repo.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';

final class DecompileClassUseCase {
  final DecompilationRepo _repo;
  const DecompileClassUseCase(this._repo);

  Future<DecompiledSourceEntity> call(String sha256, String entryName, {String? javaPath, bool force = false}) =>
      _repo.decompileClass(sha256, entryName, javaPath: javaPath, force: force);
}

final class DecompileArchivesUseCase {
  final DecompilationRepo _repo;
  const DecompileArchivesUseCase(this._repo);

  /// `true` if everything pending was processed, `false` if cancelled. [sha256] limits it to one archive.
  Future<bool> call({
    required void Function(DecompileProgressEntity progress) onProgress,
    String? sha256,
    String? javaPath,
    Future<void>? cancel,
  }) => _repo.decompileArchives(onProgress: onProgress, sha256: sha256, javaPath: javaPath, cancel: cancel);
}

final class LoadDecompilationSummaryUseCase {
  final DecompilationRepo _repo;
  const LoadDecompilationSummaryUseCase(this._repo);

  Future<DecompilationSummaryEntity> call() => _repo.loadSummary();
}
