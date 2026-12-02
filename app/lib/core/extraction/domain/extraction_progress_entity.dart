/// Progress of a running extraction.
final class ExtractionProgressEntity {
  final int archivesDone;
  final int archivesTotal;
  final int filesWritten;
  final int bytesWritten;

  /// Display path of the archive being extracted.
  final String? currentPath;

  const ExtractionProgressEntity({
    required this.archivesDone,
    required this.archivesTotal,
    required this.filesWritten,
    required this.bytesWritten,
    this.currentPath,
  });

  /// 0–1.
  double get fraction => archivesTotal == 0 ? 1 : archivesDone / archivesTotal;
}
