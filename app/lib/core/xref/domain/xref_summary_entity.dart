/// State of the cross-reference index of the open workspace (F6).
final class XrefSummaryEntity {
  /// Archives with distinct SHA-256 in the inventory.
  final int uniqueArchiveCount;
  final int indexedArchiveCount;
  final int classCount;
  final int refCount;

  /// Archive → archive dependencies.
  final int dependencyCount;

  /// Distinct classes referenced but found nowhere (JDK classes excluded).
  final int unresolvedCount;

  /// When the last archive was indexed; `null` if none is.
  final DateTime? indexedAt;

  const XrefSummaryEntity({
    this.uniqueArchiveCount = 0,
    this.indexedArchiveCount = 0,
    this.classCount = 0,
    this.refCount = 0,
    this.dependencyCount = 0,
    this.unresolvedCount = 0,
    this.indexedAt,
  });

  int get pendingArchiveCount => uniqueArchiveCount - indexedArchiveCount;

  /// `true` if there are archives to index.
  bool get hasPending => pendingArchiveCount > 0;

  /// `true` once at least one archive is indexed.
  bool get isIndexed => indexedArchiveCount > 0;

  @override
  bool operator ==(Object other) =>
      other is XrefSummaryEntity &&
      other.uniqueArchiveCount == uniqueArchiveCount &&
      other.indexedArchiveCount == indexedArchiveCount &&
      other.classCount == classCount &&
      other.refCount == refCount &&
      other.dependencyCount == dependencyCount &&
      other.unresolvedCount == unresolvedCount &&
      other.indexedAt == indexedAt;

  @override
  int get hashCode => Object.hash(
    uniqueArchiveCount,
    indexedArchiveCount,
    classCount,
    refCount,
    dependencyCount,
    unresolvedCount,
    indexedAt,
  );
}

/// Progress of a running index job.
final class XrefProgressEntity {
  final int archivesDone;
  final int archivesTotal;
  final int classesIndexed;

  /// Display path of the archive being read.
  final String? currentPath;

  const XrefProgressEntity({
    required this.archivesDone,
    required this.archivesTotal,
    required this.classesIndexed,
    this.currentPath,
  });

  /// 0–1.
  double get fraction => archivesTotal == 0 ? 1 : archivesDone / archivesTotal;
}
