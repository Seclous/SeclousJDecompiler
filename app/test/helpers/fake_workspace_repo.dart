import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_repo.dart';

/// In-memory [WorkspaceRepo] for use-case, ViewModel and widget tests.
final class FakeWorkspaceRepo implements WorkspaceRepo {
  /// Existing workspaces by path (what `open` can find).
  final Map<String, WorkspaceEntity> workspaces;
  final List<RecentWorkspaceEntity> recent;

  /// When set, the next workspace operation throws this.
  AppException? failNext;

  WorkspaceEntity? current;
  final calls = <String>[];

  FakeWorkspaceRepo({Map<String, WorkspaceEntity>? workspaces, List<RecentWorkspaceEntity>? recent})
    : workspaces = workspaces ?? {},
      recent = recent ?? [];

  static final createdAt = DateTime.utc(2026, 12, 2, 9, 41);

  static WorkspaceInputEntity input(String path) => WorkspaceInputEntity(
    path: path,
    kind: p.extension(path).isEmpty ? InputKind.directory : InputKind.file,
    addedAt: createdAt,
  );

  void _maybeFail() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<WorkspaceEntity> create({
    required String directory,
    required String name,
    required List<String> inputs,
  }) async {
    calls.add('create $directory');
    _maybeFail();
    final ws = WorkspaceEntity(
      path: directory,
      name: name,
      createdAt: createdAt,
      inputs: [for (final path in inputs) input(path)],
    );
    workspaces[directory] = ws;
    return current = ws;
  }

  @override
  Future<WorkspaceEntity> open(String directory) async {
    calls.add('open $directory');
    _maybeFail();
    final ws = workspaces[directory];
    if (ws == null) throw WorkspaceNotFound(workspacePath: directory);
    return current = ws;
  }

  @override
  Future<WorkspaceEntity> addInputs(List<String> inputs) async {
    calls.add('addInputs ${inputs.join(',')}');
    _maybeFail();
    final ws = current!;
    final updated = WorkspaceEntity(
      path: ws.path,
      name: ws.name,
      createdAt: ws.createdAt,
      inputs: [...ws.inputs, for (final path in inputs) input(path)],
    );
    workspaces[ws.path] = updated;
    return current = updated;
  }

  @override
  Future<void> close() async {
    calls.add('close');
    _maybeFail();
    current = null;
  }

  @override
  Future<List<RecentWorkspaceEntity>> loadRecent() async => List.of(recent);

  @override
  Future<void> rememberRecent(RecentWorkspaceEntity workspace) async {
    recent
      ..removeWhere((r) => r.path == workspace.path)
      ..insert(0, workspace);
  }

  @override
  Future<void> forgetRecent(String path) async => recent.removeWhere((r) => r.path == path);
}
