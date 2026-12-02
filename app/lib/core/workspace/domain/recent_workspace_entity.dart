/// A previously opened workspace, shown in the workspace switcher and the empty state.
final class RecentWorkspaceEntity {
  final String path;
  final String name;

  const RecentWorkspaceEntity({required this.path, required this.name});

  @override
  bool operator ==(Object other) => other is RecentWorkspaceEntity && other.path == path && other.name == name;

  @override
  int get hashCode => Object.hash(path, name);
}
