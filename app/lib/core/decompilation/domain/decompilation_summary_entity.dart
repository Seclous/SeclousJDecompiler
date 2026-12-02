/// How much of the open workspace is decompiled (F4).
final class DecompilationSummaryEntity {
  /// Archives that contain classes, and how many of them a batch run decompiled completely.
  final int archiveCount;
  final int decompiledArchiveCount;

  /// Cached top-level classes, of which decompiled by the CFR fallback, and failures.
  final int classCount;
  final int fallbackCount;
  final int failedCount;

  const DecompilationSummaryEntity({
    this.archiveCount = 0,
    this.decompiledArchiveCount = 0,
    this.classCount = 0,
    this.fallbackCount = 0,
    this.failedCount = 0,
  });

  int get pendingArchiveCount => archiveCount - decompiledArchiveCount;

  /// `true` if a batch run has something to do.
  bool get hasPending => pendingArchiveCount > 0;
}
