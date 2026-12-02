import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';

enum FindingSeverity { error, warning }

/// A per-item problem found by a job (arc42 §8.1, item 6); the job continued.
final class FindingEntity {
  /// What went wrong; the UI shows its localized message.
  final AppException problem;

  /// Display path of the affected item (original names, `a.ear!/b.war!/…`).
  final String path;

  /// Technical detail for the expandable "details" view.
  final String? detail;
  final DateTime createdAt;

  const FindingEntity({required this.problem, required this.path, required this.createdAt, this.detail});

  /// Skipped entries/archives are warnings (the rest of the archive was scanned), as is an archive that
  /// changed since the scan (a rescan fixes it); unreadable or wrong data is an error.
  FindingSeverity get severity => severityOf(problem);

  static FindingSeverity severityOf(AppException problem) => switch (problem) {
    PathTraversalRejected() || NestingTooDeep() || ArchiveChanged() => FindingSeverity.warning,
    _ => FindingSeverity.error,
  };
}
