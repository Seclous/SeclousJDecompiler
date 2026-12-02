import 'package:seclous_jdecompiler/core/inspection/domain/maven_coordinates_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/java_version.dart';

/// One location of an archive in the archives list (duplicates appear once per location).
final class ArchiveListItemEntity {
  final int locationId;

  /// Location of the containing archive; `null` for archives on disk.
  final int? parentLocationId;
  final String sha256;

  /// Display path with original names (`/opt/app.ear!/WEB-INF/lib/core.jar`).
  final String path;
  final int depth;

  /// `jar`, `war`, `ear`, `zip`, `jmod`, …
  final String kind;
  final int size;
  final int entryCount;
  final int classCount;
  final int? minClassMajor;
  final int? maxClassMajor;
  final MavenCoordinatesEntity? coordinates;
  final bool multiRelease;
  final bool signed;

  /// Number of places the archive occurs (> 1 for duplicates).
  final int locationCount;
  final int findingCount;
  final bool extracted;

  const ArchiveListItemEntity({
    required this.locationId,
    required this.sha256,
    required this.path,
    required this.depth,
    required this.kind,
    required this.size,
    required this.entryCount,
    required this.classCount,
    this.parentLocationId,
    this.minClassMajor,
    this.maxClassMajor,
    this.coordinates,
    this.multiRelease = false,
    this.signed = false,
    this.locationCount = 1,
    this.findingCount = 0,
    this.extracted = false,
  });

  /// File name of the innermost nesting level (`core.jar`).
  String get name {
    final innermost = path.split('!/').last;
    final segments = innermost.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
    return segments.isEmpty ? innermost : segments.last;
  }

  bool get isDuplicate => locationCount > 1;

  /// `8`, `17–21` or `null` without classes.
  String? get javaRange => JavaVersion.range(minClassMajor, maxClassMajor);
}
