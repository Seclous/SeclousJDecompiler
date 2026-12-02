/// How much of the open workspace's inventory is extracted (F2).
final class ExtractionSummaryEntity {
  /// Absolute path of the folder holding the extracted archives (`<workspace>/extracted`).
  final String directory;

  /// Archives with distinct SHA-256 in the inventory.
  final int uniqueArchiveCount;
  final int extractedArchiveCount;

  /// Files written (directories not counted) and their total size.
  final int fileCount;
  final int byteCount;

  /// Entries that were skipped or don't match their checksum (details in the findings).
  final int problemCount;

  const ExtractionSummaryEntity({
    required this.directory,
    this.uniqueArchiveCount = 0,
    this.extractedArchiveCount = 0,
    this.fileCount = 0,
    this.byteCount = 0,
    this.problemCount = 0,
  });

  int get pendingArchiveCount => uniqueArchiveCount - extractedArchiveCount;

  /// `true` if there is something to extract.
  bool get hasPending => pendingArchiveCount > 0;
}
