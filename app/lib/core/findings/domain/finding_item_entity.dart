import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';

/// Problem type of a finding, one per stored finding kind (filter and label in the Findings tab).
enum FindingType {
  archiveCorrupt,
  unsupportedArchive,
  pathTraversal,
  nestingTooDeep,
  permissionDenied,
  inputNotFound,
  checksumMismatch,
  archiveChanged,
  writeFailed,
  decompilerFailed,
  decompilerTimeout,
  classFileCorrupt,

  /// Stored by a newer app version.
  unknown;

  /// Types whose path is `<archive>!/<entry>.class` of a class in the finding's archive.
  bool get isClassLevel => this == decompilerFailed || this == decompilerTimeout || this == classFileCorrupt;
}

/// Job that produced a finding.
enum FindingJob {
  scan,
  extract,
  indexing,
  decompile,

  /// Stored by a newer app version.
  unknown,
}

/// A finding as listed in the Findings tab (F1–F6 findings of every job).
final class FindingItemEntity {
  final int id;
  final FindingEntity finding;
  final FindingType type;
  final FindingJob job;

  /// SHA-256 of the archive the finding belongs to, if the job tracked it.
  final String? archiveSha256;

  /// Display path of that archive's first location; `null` without an archive or when it is no longer in the
  /// inventory (it can't be opened then).
  final String? archivePath;

  const FindingItemEntity({
    required this.id,
    required this.finding,
    required this.type,
    required this.job,
    this.archiveSha256,
    this.archivePath,
  });

  FindingSeverity get severity => finding.severity;
  String get path => finding.path;

  /// The class entry (`com/acme/A.class`) a class-level finding is about; `null` for other findings or when the
  /// archive can't be opened.
  String? get classEntry {
    if (!type.isClassLevel || archivePath == null) return null;
    final separator = path.lastIndexOf('!/');
    if (separator < 0) return null;
    final entry = path.substring(separator + 2);
    return entry.endsWith('.class') ? entry : null;
  }
}
