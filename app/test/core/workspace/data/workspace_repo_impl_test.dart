import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/services/storage/key_value_store_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

import '../../../helpers/pump_app.dart';

void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late KeyValueStoreService prefs;
  late WorkspaceRepoImpl repo;

  Future<void> init([Map<String, Object> values = const {}]) async {
    prefs = KeyValueStoreService(await fakeSharedPreferences(values));
    repo = WorkspaceRepoImpl(store, prefs);
  }

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('ws_repo_test_');
    store = WorkspaceStoreService();
    await init();
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  group('workspace operations', () {
    test('create, close and reopen map the stored workspace to entities', () async {
      final inputDir = p.join(temp.path, 'in');
      await Directory(inputDir).create();
      final wsDir = p.join(temp.path, 'ws');

      final created = await repo.create(directory: wsDir, name: 'Acme', inputs: [inputDir]);
      expect(created.name, 'Acme');
      expect(created.inputs.single.kind, InputKind.directory);

      final jar = p.join(inputDir, 'a.jar');
      await File(jar).writeAsString('x');
      final withJar = await repo.addInputs([jar]);
      expect(withJar.inputs.last.kind, InputKind.file);

      await repo.close();
      final reopened = await repo.open(wsDir);
      expect(reopened.path, created.path);
      expect(reopened.inputs.map((i) => i.path), [inputDir, jar]);
    });

    test('errors leave the data layer as AppExceptions', () async {
      await expectLater(repo.open(p.join(temp.path, 'nothing')), throwsA(isA<WorkspaceNotFound>()));
      // StateError (no workspace open) is mapped, not leaked.
      await expectLater(repo.addInputs([temp.path]), throwsA(isA<Unexpected>()));
    });
  });

  group('recent workspaces', () {
    test('are empty by default', () async {
      expect(await repo.loadRecent(), isEmpty);
    });

    test('remember puts the workspace first and removes duplicates', () async {
      await repo.rememberRecent(const RecentWorkspaceEntity(path: '/a', name: 'a'));
      await repo.rememberRecent(const RecentWorkspaceEntity(path: '/b', name: 'b'));
      await repo.rememberRecent(const RecentWorkspaceEntity(path: '/a', name: 'a2'));

      expect(await repo.loadRecent(), const [
        RecentWorkspaceEntity(path: '/a', name: 'a2'),
        RecentWorkspaceEntity(path: '/b', name: 'b'),
      ]);
    });

    test('keep at most ${WorkspaceRepoImpl.maxRecent} entries', () async {
      for (var i = 0; i < WorkspaceRepoImpl.maxRecent + 3; i++) {
        await repo.rememberRecent(RecentWorkspaceEntity(path: '/ws$i', name: 'ws$i'));
      }
      final recent = await repo.loadRecent();
      expect(recent, hasLength(WorkspaceRepoImpl.maxRecent));
      expect(recent.first.path, '/ws${WorkspaceRepoImpl.maxRecent + 2}');
    });

    test('forget removes an entry', () async {
      await repo.rememberRecent(const RecentWorkspaceEntity(path: '/a', name: 'a'));
      await repo.forgetRecent('/a');
      expect(await repo.loadRecent(), isEmpty);
    });

    test('malformed stored data is ignored', () async {
      for (final raw in ['not json', '{"path": "/a"}', '[{"path": 1, "name": "x"}, {"path": "/b", "name": "b"}]']) {
        await init({WorkspaceRepoImpl.recentKey: raw});
        final recent = await repo.loadRecent();
        expect(recent.every((r) => r.path == '/b'), isTrue, reason: raw);
      }
    });
  });
}
