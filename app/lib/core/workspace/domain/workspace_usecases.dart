import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_paths.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_repo.dart';

final class CreateWorkspaceUseCase {
  final WorkspaceRepo _repo;
  const CreateWorkspaceUseCase(this._repo);

  /// A blank [name] falls back to the directory name.
  Future<WorkspaceEntity> call({
    required String directory,
    required String name,
    List<String> inputs = const [],
  }) async {
    WorkspacePaths.checkNoOverlap(directory, inputs);
    final trimmed = name.trim();
    final workspace = await _repo.create(
      directory: directory,
      name: trimmed.isEmpty ? WorkspacePaths.defaultName(directory) : trimmed,
      inputs: inputs,
    );
    await _repo.rememberRecent(RecentWorkspaceEntity(path: workspace.path, name: workspace.name));
    return workspace;
  }
}

final class OpenWorkspaceUseCase {
  final WorkspaceRepo _repo;
  const OpenWorkspaceUseCase(this._repo);

  Future<WorkspaceEntity> call(String directory) async {
    final workspace = await _repo.open(directory);
    await _repo.rememberRecent(RecentWorkspaceEntity(path: workspace.path, name: workspace.name));
    return workspace;
  }
}

final class AddInputsUseCase {
  final WorkspaceRepo _repo;
  const AddInputsUseCase(this._repo);

  Future<WorkspaceEntity> call(WorkspaceEntity workspace, List<String> inputs) async {
    WorkspacePaths.checkNoOverlap(workspace.path, inputs);
    return _repo.addInputs(inputs);
  }
}

final class CloseWorkspaceUseCase {
  final WorkspaceRepo _repo;
  const CloseWorkspaceUseCase(this._repo);

  Future<void> call() => _repo.close();
}

final class LoadRecentWorkspacesUseCase {
  final WorkspaceRepo _repo;
  const LoadRecentWorkspacesUseCase(this._repo);

  Future<List<RecentWorkspaceEntity>> call() => _repo.loadRecent();
}

final class ForgetRecentWorkspaceUseCase {
  final WorkspaceRepo _repo;
  const ForgetRecentWorkspaceUseCase(this._repo);

  Future<void> call(String path) => _repo.forgetRecent(path);
}
