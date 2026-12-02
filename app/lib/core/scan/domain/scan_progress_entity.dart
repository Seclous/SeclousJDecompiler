/// Progress of a running scan.
final class ScanProgressEntity {
  final int filesDone;

  /// Grows while the inputs are walked; final once [discovering] is `false`.
  final int filesTotal;
  final bool discovering;
  final int archivesFound;
  final int findings;
  final String? currentPath;

  const ScanProgressEntity({
    required this.filesDone,
    required this.filesTotal,
    required this.discovering,
    required this.archivesFound,
    required this.findings,
    this.currentPath,
  });

  /// 0–1, or `null` while the total is still unknown (indeterminate progress).
  double? get fraction {
    if (discovering) return null;
    if (filesTotal == 0) return 1;
    return filesDone / filesTotal;
  }
}
