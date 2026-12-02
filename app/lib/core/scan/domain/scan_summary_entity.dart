import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';

/// What the last scan of a workspace found (overview stat cards, chart and lists).
final class ScanSummaryEntity {
  /// `null` if the workspace was never scanned.
  final DateTime? lastScanAt;

  /// Archive occurrences (every location of a duplicate counts).
  final int archiveCount;

  /// Archives with distinct SHA-256.
  final int uniqueArchiveCount;

  /// Classes in unique archives plus loose `.class` files.
  final int classCount;

  /// Deepest nesting level found (0 = only archives on disk).
  final int maxNesting;
  final int errorCount;
  final int warningCount;

  /// Class count by class-file major version, ascending.
  final Map<int, int> classesByMajor;
  final List<ArchiveSummaryEntity> largestArchives;
  final List<FindingEntity> latestFindings;

  const ScanSummaryEntity({
    required this.lastScanAt,
    this.archiveCount = 0,
    this.uniqueArchiveCount = 0,
    this.classCount = 0,
    this.maxNesting = 0,
    this.errorCount = 0,
    this.warningCount = 0,
    this.classesByMajor = const {},
    this.largestArchives = const [],
    this.latestFindings = const [],
  });

  bool get isScanned => lastScanAt != null;
  int get findingCount => errorCount + warningCount;
}
