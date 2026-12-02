import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';

abstract interface class DecompilationRepo {
  /// The decompiled source of class entry [entryName] of archive [sha256], from the cache or decompiled
  /// now with the Java at [javaPath] (`null`: detected). [force] ignores the cache.
  ///
  /// Throws `JavaNotFound` / `JavaTooOld` without a usable Java and `DecompilerUnavailable` if the bridge
  /// can't be started. A class both engines fail on is no error: the result is [DecompiledSourceEntity.failed].
  Future<DecompiledSourceEntity> decompileClass(
    String sha256,
    String entryName, {
    String? javaPath,
    bool force = false,
  });

  /// Decompiles every class that isn't cached yet, of archive [sha256] or of the whole workspace.
  /// Returns `false` if it was cancelled.
  Future<bool> decompileArchives({
    required void Function(DecompileProgressEntity progress) onProgress,
    String? sha256,
    String? javaPath,
    Future<void>? cancel,
  });

  Future<DecompilationSummaryEntity> loadSummary();
}
