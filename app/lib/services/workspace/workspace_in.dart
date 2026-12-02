/// Kind of a workspace input on disk.
enum InputKindIn { file, directory }

/// An input as stored in the workspace database.
final class WorkspaceInputIn {
  final String path;
  final InputKindIn kind;
  final DateTime addedAt;

  const WorkspaceInputIn({required this.path, required this.kind, required this.addedAt});
}

/// An open workspace as read from disk.
final class WorkspaceIn {
  /// Absolute, normalized workspace directory.
  final String path;
  final String name;
  final DateTime createdAt;
  final List<WorkspaceInputIn> inputs;

  const WorkspaceIn({required this.path, required this.name, required this.createdAt, required this.inputs});
}
