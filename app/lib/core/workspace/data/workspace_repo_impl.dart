import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_repo.dart';
import 'package:seclous_jdecompiler/services/storage/key_value_store_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_in.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

final class WorkspaceRepoImpl implements WorkspaceRepo {
  /// App-level list of recently opened workspaces (JSON: `[{"path": …, "name": …}]`).
  static const recentKey = 'workspace.recent';
  static const maxRecent = 10;

  final WorkspaceStoreService _store;
  final KeyValueStoreService _prefs;

  const WorkspaceRepoImpl(this._store, this._prefs);

  @override
  Future<WorkspaceEntity> create({required String directory, required String name, required List<String> inputs}) =>
      guardExceptions(() async => _toEntity(await _store.create(directory: directory, name: name, inputs: inputs)));

  @override
  Future<WorkspaceEntity> open(String directory) =>
      guardExceptions(() async => _toEntity(await _store.open(directory)));

  @override
  Future<WorkspaceEntity> addInputs(List<String> inputs) =>
      guardExceptions(() async => _toEntity(await _store.addInputs(inputs)));

  @override
  Future<void> close() => guardExceptions(_store.close);

  @override
  Future<List<RecentWorkspaceEntity>> loadRecent() => guardExceptions(() async => _readRecent());

  @override
  Future<void> rememberRecent(RecentWorkspaceEntity workspace) => guardExceptions(() async {
    final updated = [workspace, ..._readRecent().where((r) => r.path != workspace.path)].take(maxRecent).toList();
    await _writeRecent(updated);
  });

  @override
  Future<void> forgetRecent(String path) =>
      guardExceptions(() => _writeRecent(_readRecent().where((r) => r.path != path).toList()));

  /// Malformed stored data is ignored instead of failing (it's only a convenience list).
  List<RecentWorkspaceEntity> _readRecent() {
    final raw = _prefs.getString(recentKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item case {'path': final String path, 'name': final String name})
            RecentWorkspaceEntity(path: path, name: name),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> _writeRecent(List<RecentWorkspaceEntity> recent) => _prefs.setString(
    recentKey,
    jsonEncode([
      for (final r in recent) {'path': r.path, 'name': r.name},
    ]),
  );

  static WorkspaceEntity _toEntity(WorkspaceIn workspace) => WorkspaceEntity(
    path: workspace.path,
    name: workspace.name,
    createdAt: workspace.createdAt,
    inputs: [
      for (final input in workspace.inputs)
        WorkspaceInputEntity(
          path: input.path,
          kind: switch (input.kind) {
            InputKindIn.file => InputKind.file,
            InputKindIn.directory => InputKind.directory,
          },
          addedAt: input.addedAt,
        ),
    ],
  );
}

final workspaceRepoProvider = Provider<WorkspaceRepo>((Ref ref) {
  return WorkspaceRepoImpl(ref.watch(workspaceStoreServiceProvider), ref.watch(keyValueStoreServiceProvider));
});
