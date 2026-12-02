import 'package:seclous_jdecompiler/core/inspection/domain/maven_coordinates_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/java_version.dart';

/// A place where an archive occurs.
final class ArchiveLocationEntity {
  final int id;

  /// Display path (`/opt/app.ear!/lib/core.jar`).
  final String path;
  final int depth;

  const ArchiveLocationEntity({required this.id, required this.path, required this.depth});
}

/// An archive nested directly in another one.
final class NestedArchiveEntity {
  final String sha256;
  final String path;

  /// Entry name inside the containing archive (`WEB-INF/lib/core.jar`).
  final String entryName;
  final String kind;
  final int classCount;

  const NestedArchiveEntity({
    required this.sha256,
    required this.path,
    required this.entryName,
    required this.kind,
    required this.classCount,
  });
}

/// Extraction state of an archive (F2).
final class ArchiveExtractionEntity {
  /// Folder the entries were written to (`<workspace>/extracted/<sha256>`).
  final String directory;
  final DateTime extractedAt;
  final int fileCount;
  final int byteCount;

  /// Entries skipped or not matching their checksum.
  final int problemCount;

  const ArchiveExtractionEntity({
    required this.directory,
    required this.extractedAt,
    required this.fileCount,
    required this.byteCount,
    required this.problemCount,
  });
}

/// What the workspace knows about one unique archive (F3.1), without reading the archive.
final class ArchiveDetailEntity {
  final String sha256;
  final String kind;
  final int size;
  final int entryCount;
  final int classCount;

  /// Classes per class-file major version.
  final Map<int, int> classVersions;
  final MavenCoordinatesEntity? coordinates;
  final bool multiRelease;
  final bool signed;

  /// Shallowest first.
  final List<ArchiveLocationEntity> locations;
  final List<NestedArchiveEntity> nested;
  final List<FindingEntity> findings;
  final ArchiveExtractionEntity? extraction;

  const ArchiveDetailEntity({
    required this.sha256,
    required this.kind,
    required this.size,
    required this.entryCount,
    required this.classCount,
    this.classVersions = const {},
    this.coordinates,
    this.multiRelease = false,
    this.signed = false,
    this.locations = const [],
    this.nested = const [],
    this.findings = const [],
    this.extraction,
  });

  int? get minClassMajor => classVersions.isEmpty ? null : classVersions.keys.reduce((a, b) => a < b ? a : b);
  int? get maxClassMajor => classVersions.isEmpty ? null : classVersions.keys.reduce((a, b) => a > b ? a : b);

  /// `17–21`, or `null` without classes.
  String? get javaRange => JavaVersion.range(minClassMajor, maxClassMajor);
}
