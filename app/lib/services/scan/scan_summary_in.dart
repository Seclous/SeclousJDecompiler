/// A stored finding.
final class FindingIn {
  final String source;
  final String kind;
  final String path;
  final String? detail;
  final DateTime createdAt;

  const FindingIn({
    required this.source,
    required this.kind,
    required this.path,
    required this.detail,
    required this.createdAt,
  });
}

/// An archive row for overview lists.
final class ArchiveSummaryIn {
  final String sha256;
  final String kind;
  final int size;
  final int classCount;
  final int? minClassMajor;
  final int? maxClassMajor;

  /// Display path of the first location (in scan order).
  final String firstPath;
  final int locationCount;

  const ArchiveSummaryIn({
    required this.sha256,
    required this.kind,
    required this.size,
    required this.classCount,
    required this.minClassMajor,
    required this.maxClassMajor,
    required this.firstPath,
    required this.locationCount,
  });
}

/// Aggregates of the stored scan results.
final class ScanSummaryIn {
  /// `null` if the workspace was never scanned.
  final DateTime? lastScanAt;
  final int locationCount;
  final int uniqueArchiveCount;
  final int classCount;
  final int maxDepth;

  /// Finding counts by kind.
  final Map<String, int> findingCounts;

  /// Class counts by class-file major version (archives counted once + loose classes).
  final Map<int, int> classesByMajor;
  final List<ArchiveSummaryIn> largestArchives;
  final List<FindingIn> latestFindings;

  const ScanSummaryIn({
    required this.lastScanAt,
    required this.locationCount,
    required this.uniqueArchiveCount,
    required this.classCount,
    required this.maxDepth,
    required this.findingCounts,
    required this.classesByMajor,
    required this.largestArchives,
    required this.latestFindings,
  });
}
