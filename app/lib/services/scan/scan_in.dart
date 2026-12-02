import 'package:seclous_jdecompiler/services/inspection/archive_metadata.dart';
import 'package:seclous_jdecompiler/services/workspace/finding_kind_in.dart';

export 'package:seclous_jdecompiler/services/workspace/finding_kind_in.dart';

/// A workspace input handed to the scanner.
final class ScanInputIn {
  final int id;
  final String path;

  const ScanInputIn({required this.id, required this.path});
}

/// A per-item problem; the scan continues (arc42 §8.1, item 6).
final class ScanFindingIn {
  final FindingKindIn kind;

  /// Display path of the affected item (`a.ear!/b.war!/x.jar`, or an entry below it).
  final String path;

  /// Technical detail for the "details" view (never shown as the main message).
  final String? detail;

  /// SHA-256 of the archive the finding belongs to (per-archive finding lists), if known.
  final String? archiveSha256;

  const ScanFindingIn({required this.kind, required this.path, this.detail, this.archiveSha256});
}

/// A unique archive (by SHA-256).
final class ScannedArchiveIn {
  final String sha256;
  final int size;

  /// `jar`, `war`, `ear`, `zip`, `jmod`, … (from the header or the file name; display only).
  final String kind;
  final int entryCount;

  /// Number of `.class` entries per class-file major version.
  final Map<int, int> classVersions;

  /// Maven coordinates of the archive itself (from `pom.properties`), if they are unambiguous.
  final MavenCoordinatesIn? coordinates;

  /// `Multi-Release: true` in the manifest.
  final bool multiRelease;

  /// Contains JAR signature files (`META-INF/*.SF`, …).
  final bool signed;

  const ScannedArchiveIn({
    required this.sha256,
    required this.size,
    required this.kind,
    required this.entryCount,
    required this.classVersions,
    this.coordinates,
    this.multiRelease = false,
    this.signed = false,
  });

  int get classCount => classVersions.values.fold(0, (a, b) => a + b);
}

/// One place where an archive occurs. Every occurrence of a duplicate gets its own location.
final class ArchiveLocationIn {
  /// Index of the archive in [ScanResultIn.archives].
  final int archiveIndex;

  /// Index of the containing location in [ScanResultIn.locations]; `null` for archives on disk.
  /// Parents always come before their children.
  final int? parentIndex;
  final int inputId;

  /// Display path: an absolute file path, then `!/<entry name>` per nesting level.
  final String path;

  /// 0 for archives on disk, 1 for archives directly inside them, …
  final int depth;

  const ArchiveLocationIn({
    required this.archiveIndex,
    required this.parentIndex,
    required this.inputId,
    required this.path,
    required this.depth,
  });
}

/// A `.class` file directly on disk (not inside an archive).
final class LooseClassIn {
  final int inputId;
  final String path;
  final int size;
  final int major;
  final int minor;

  const LooseClassIn({
    required this.inputId,
    required this.path,
    required this.size,
    required this.major,
    required this.minor,
  });
}

/// Progress of a running scan.
final class ScanProgressIn {
  /// Files on disk found so far / processed so far (`total` grows while directories are walked).
  final int filesDone;
  final int filesTotal;

  /// `true` until all inputs have been walked (the total is final afterwards).
  final bool discovering;
  final int archivesFound;
  final int findings;

  /// Display path of the file being processed.
  final String? currentPath;

  const ScanProgressIn({
    required this.filesDone,
    required this.filesTotal,
    required this.discovering,
    required this.archivesFound,
    required this.findings,
    this.currentPath,
  });
}

/// Everything a finished scan found.
final class ScanResultIn {
  final List<ScannedArchiveIn> archives;
  final List<ArchiveLocationIn> locations;
  final List<LooseClassIn> looseClasses;
  final List<ScanFindingIn> findings;
  final int filesScanned;

  const ScanResultIn({
    required this.archives,
    required this.locations,
    required this.looseClasses,
    required this.findings,
    required this.filesScanned,
  });
}
