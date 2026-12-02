import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';

abstract interface class WorkspaceRepo {
  /// Creates a workspace in [directory] (empty or not existing) and opens it, closing the current one.
  Future<WorkspaceEntity> create({required String directory, required String name, required List<String> inputs});

  /// Opens the workspace in [directory], closing the current one once the new one is open.
  Future<WorkspaceEntity> open(String directory);

  /// Adds inputs to the open workspace.
  Future<WorkspaceEntity> addInputs(List<String> inputs);

  /// Closes the open workspace (no-op if none is open).
  Future<void> close();

  /// Recently opened workspaces, most recent first.
  Future<List<RecentWorkspaceEntity>> loadRecent();

  /// Moves [workspace] to the top of the recent list.
  Future<void> rememberRecent(RecentWorkspaceEntity workspace);

  /// Removes [path] from the recent list.
  Future<void> forgetRecent(String path);
}
