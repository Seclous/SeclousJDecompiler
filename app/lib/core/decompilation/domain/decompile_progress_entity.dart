/// Progress of a running batch decompilation (F4.3).
final class DecompileProgressEntity {
  final int archivesDone;
  final int archivesTotal;

  /// Class entries (nested classes included) handled so far / in all target archives.
  final int classesDone;
  final int classesTotal;

  /// Classes both engines failed on in this run.
  final int failed;

  /// Display path of the archive or class being decompiled.
  final String? currentPath;

  const DecompileProgressEntity({
    required this.archivesDone,
    required this.archivesTotal,
    required this.classesDone,
    required this.classesTotal,
    required this.failed,
    this.currentPath,
  });

  /// 0–1.
  double get fraction {
    if (classesTotal > 0) return (classesDone / classesTotal).clamp(0, 1);
    return archivesTotal == 0 ? 1 : archivesDone / archivesTotal;
  }
}
