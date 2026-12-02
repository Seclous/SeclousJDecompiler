/// A unique archive in overview lists (e.g. "largest archives").
final class ArchiveSummaryEntity {
  final String sha256;

  /// `jar`, `war`, `ear`, `zip`, `jmod`, …
  final String kind;
  final int size;
  final int classCount;
  final int? minClassMajor;
  final int? maxClassMajor;

  /// Display path of its first location (`/opt/app.ear!/lib/core.jar`).
  final String path;

  /// Number of places the archive occurs (> 1 for duplicates).
  final int locationCount;

  const ArchiveSummaryEntity({
    required this.sha256,
    required this.kind,
    required this.size,
    required this.classCount,
    required this.path,
    required this.locationCount,
    this.minClassMajor,
    this.maxClassMajor,
  });

  /// File name of the innermost nesting level (`core.jar`).
  String get name {
    final innermost = path.split('!/').last;
    final segments = innermost.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
    return segments.isEmpty ? innermost : segments.last;
  }
}
