/// Kind of a workspace input on disk.
enum InputKind { file, directory }

/// A file or directory the workspace scans (read only, never modified).
final class WorkspaceInputEntity {
  /// Absolute, normalized path.
  final String path;
  final InputKind kind;
  final DateTime addedAt;

  const WorkspaceInputEntity({required this.path, required this.kind, required this.addedAt});
}

/// An open workspace: a user-chosen directory with the workspace DB, extracted files, sources, logs and exports.
final class WorkspaceEntity {
  /// Absolute, normalized workspace directory.
  final String path;
  final String name;
  final DateTime createdAt;
  final List<WorkspaceInputEntity> inputs;

  const WorkspaceEntity({required this.path, required this.name, required this.createdAt, this.inputs = const []});
}
