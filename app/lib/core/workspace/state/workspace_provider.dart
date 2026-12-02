import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_usecases.dart';

/// ViewModel of the open workspace; `null` while none is open.
///
/// A failed action leaves the previously open workspace open: the state becomes an `AsyncError`
/// whose `value` is still the previous workspace. Callers check `hasError` after awaiting an action.
final class WorkspaceNotifier extends AsyncNotifier<WorkspaceEntity?> {
  @override
  FutureOr<WorkspaceEntity?> build() => null;

  Future<void> create({required String directory, required String name, List<String> inputs = const []}) async {
    final create = CreateWorkspaceUseCase(ref.read(workspaceRepoProvider));
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => create(directory: directory, name: name, inputs: inputs));
    ref.invalidate(recentWorkspacesProvider);
  }

  Future<void> open(String directory) async {
    final open = OpenWorkspaceUseCase(ref.read(workspaceRepoProvider));
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => open(directory));
    ref.invalidate(recentWorkspacesProvider);
  }

  Future<void> addInputs(List<String> inputs) async {
    final current = state.value;
    if (current == null || inputs.isEmpty) return;
    final addInputs = AddInputsUseCase(ref.read(workspaceRepoProvider));
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => addInputs(current, inputs));
  }

  Future<void> close() async {
    final close = CloseWorkspaceUseCase(ref.read(workspaceRepoProvider));
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await close();
      return null;
    });
  }
}

final workspaceProvider = AsyncNotifierProvider<WorkspaceNotifier, WorkspaceEntity?>(WorkspaceNotifier.new);

/// ViewModel of the recently opened workspaces (most recent first).
final class RecentWorkspacesNotifier extends AsyncNotifier<List<RecentWorkspaceEntity>> {
  @override
  FutureOr<List<RecentWorkspaceEntity>> build() => LoadRecentWorkspacesUseCase(ref.read(workspaceRepoProvider)).call();

  Future<void> forget(String path) async {
    final forget = ForgetRecentWorkspaceUseCase(ref.read(workspaceRepoProvider));
    final current = state.value ?? const [];
    state = await AsyncValue.guard(() async {
      await forget(path);
      return current.where((r) => r.path != path).toList();
    });
  }
}

final recentWorkspacesProvider = AsyncNotifierProvider<RecentWorkspacesNotifier, List<RecentWorkspaceEntity>>(
  RecentWorkspacesNotifier.new,
);
