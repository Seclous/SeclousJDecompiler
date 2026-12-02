/// Engine that produced a cached result (stored as its name in `decompiled_classes.engine`).
enum DecompiledByIn {
  vineflower,
  cfr,

  /// Both engines failed; only the error is stored.
  none,
}

/// The cached decompilation of a top-level class.
final class DecompiledClassIn {
  /// Entry name of the top-level class that was decompiled (may differ from the requested nested class).
  final String entryName;
  final DecompiledByIn engine;
  final String? source;

  /// Vineflower's error when CFR was used, or both errors when both failed.
  final String? error;
  final DateTime decompiledAt;

  const DecompiledClassIn({
    required this.entryName,
    required this.engine,
    required this.decompiledAt,
    this.source,
    this.error,
  });
}

/// Progress of a running batch decompilation.
final class DecompileProgressIn {
  final int archivesDone;
  final int archivesTotal;

  /// Class entries (nested classes included) handled so far / in all target archives.
  final int classesDone;
  final int classesTotal;

  /// Top-level classes both engines failed on in this run.
  final int failed;
  final String? currentPath;

  const DecompileProgressIn({
    required this.archivesDone,
    required this.archivesTotal,
    required this.classesDone,
    required this.classesTotal,
    required this.failed,
    this.currentPath,
  });
}

/// The stored decompilation state of the open workspace.
final class DecompilationSummaryIn {
  /// Archives that contain classes / of those, completely decompiled by a batch run.
  final int archiveCount;
  final int decompiledArchiveCount;

  /// Cached top-level classes, those decompiled by the CFR fallback, and failures.
  final int classCount;
  final int fallbackCount;
  final int failedCount;

  const DecompilationSummaryIn({
    required this.archiveCount,
    required this.decompiledArchiveCount,
    required this.classCount,
    required this.fallbackCount,
    required this.failedCount,
  });
}
