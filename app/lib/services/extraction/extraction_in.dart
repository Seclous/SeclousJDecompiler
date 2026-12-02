import 'package:seclous_jdecompiler/services/workspace/finding_kind_in.dart';

/// One unique archive to extract into `extracted/<sha256>/`.
///
/// The bytes come from [sourcePath] (an archive on disk or a nested archive extracted earlier), or,
/// for a nested archive whose parent is extracted in the same run, from the parent's entry
/// [entryName] in archive [parentSha256].
final class ExtractTaskIn {
  final String sha256;

  /// Display path of the location the bytes are taken from (`/in/app.ear!/lib/core.jar`).
  final String displayPath;
  final String? sourcePath;
  final String? parentSha256;
  final String? entryName;

  const ExtractTaskIn({
    required this.sha256,
    required this.displayPath,
    this.sourcePath,
    this.parentSha256,
    this.entryName,
  });

  /// Key of a nested source: `parentSha256` + `entryName`.
  static String sourceKey(String parentSha256, String entryName) => '$parentSha256\n$entryName';
}

/// An entry written to disk.
final class ExtractedEntryIn {
  /// Original entry name (as stored in the archive).
  final String name;

  /// Path below `extracted/<sha256>/` (`/`-separated); `null` if it equals [name] (without a trailing `/`).
  final String? diskPath;
  final bool isDirectory;
  final int size;
  final int crc32;

  /// `false` if the written bytes don't match the CRC32/size declared in the archive.
  final bool verified;

  const ExtractedEntryIn({
    required this.name,
    required this.diskPath,
    required this.isDirectory,
    required this.size,
    required this.crc32,
    required this.verified,
  });
}

/// A per-item problem found while extracting.
final class ExtractFindingIn {
  final FindingKindIn kind;
  final String path;
  final String? detail;

  const ExtractFindingIn({required this.kind, required this.path, this.detail});
}

/// The outcome for one archive, sent as soon as it is done.
final class ExtractedArchiveIn {
  final String sha256;

  /// `false` if the archive could not be extracted at all (changed or unreadable source); only its
  /// [findings] are stored then and it is tried again by the next run.
  final bool extracted;
  final List<ExtractedEntryIn> entries;
  final List<ExtractFindingIn> findings;

  /// Entries that were skipped or whose checksum didn't match (also when the scan already reported them).
  final int problemCount;

  const ExtractedArchiveIn({
    required this.sha256,
    required this.extracted,
    this.entries = const [],
    this.findings = const [],
    this.problemCount = 0,
  });

  int get fileCount => entries.where((e) => !e.isDirectory).length;
  int get byteCount => entries.fold(0, (sum, e) => sum + e.size);
}

/// Progress of a running extraction.
final class ExtractProgressIn {
  final int archivesDone;
  final int archivesTotal;
  final int filesWritten;
  final int bytesWritten;
  final String? currentPath;

  const ExtractProgressIn({
    required this.archivesDone,
    required this.archivesTotal,
    required this.filesWritten,
    required this.bytesWritten,
    this.currentPath,
  });
}

/// Aggregates of the stored extraction state.
final class ExtractionSummaryIn {
  /// Absolute path of `<workspace>/extracted`.
  final String directory;
  final int uniqueArchiveCount;
  final int extractedArchiveCount;
  final int fileCount;
  final int byteCount;
  final int problemCount;

  const ExtractionSummaryIn({
    required this.directory,
    required this.uniqueArchiveCount,
    required this.extractedArchiveCount,
    required this.fileCount,
    required this.byteCount,
    required this.problemCount,
  });
}
