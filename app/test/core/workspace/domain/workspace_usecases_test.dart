import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_usecases.dart';

import '../../../helpers/fake_workspace_repo.dart';

void main() {
  final ws = p.absolute('ws', 'acme');
  final input = p.absolute('data', 'app.jar');

  test('create trims the name, remembers the workspace and returns it', () async {
    final repo = FakeWorkspaceRepo();

    final created = await CreateWorkspaceUseCase(repo)(directory: ws, name: '  Acme  ', inputs: [input]);

    expect(created.name, 'Acme');
    expect(created.inputs.single.path, input);
    expect(repo.recent, [RecentWorkspaceEntity(path: ws, name: 'Acme')]);
  });

  test('create falls back to the directory name for a blank name', () async {
    final created = await CreateWorkspaceUseCase(FakeWorkspaceRepo())(directory: ws, name: '   ');
    expect(created.name, 'acme');
  });

  test('create rejects overlapping inputs without calling the repo', () async {
    final repo = FakeWorkspaceRepo();
    await expectLater(
      CreateWorkspaceUseCase(repo)(directory: ws, name: 'x', inputs: [p.dirname(ws)]),
      throwsA(isA<WorkspaceOverlapsInput>()),
    );
    expect(repo.calls, isEmpty);
  });

  test('open moves the workspace to the top of the recent list', () async {
    final repo = FakeWorkspaceRepo(
      recent: [const RecentWorkspaceEntity(path: '/old', name: 'old')],
    );
    await CreateWorkspaceUseCase(repo)(directory: ws, name: 'Acme');
    await CloseWorkspaceUseCase(repo)();
    repo.recent.insert(0, const RecentWorkspaceEntity(path: '/other', name: 'other'));

    await OpenWorkspaceUseCase(repo)(ws);

    expect(repo.recent.map((r) => r.path), [ws, '/other', '/old']);
    expect(repo.calls, ['create $ws', 'close', 'open $ws']);
  });

  test('a failing open does not touch the recent list', () async {
    final repo = FakeWorkspaceRepo();
    await expectLater(OpenWorkspaceUseCase(repo)('/nope'), throwsA(isA<WorkspaceNotFound>()));
    expect(repo.recent, isEmpty);
  });

  test('addInputs rejects inputs overlapping the workspace', () async {
    final repo = FakeWorkspaceRepo();
    final created = await CreateWorkspaceUseCase(repo)(directory: ws, name: 'x');

    await expectLater(
      AddInputsUseCase(repo)(created, [p.join(ws, 'extracted')]),
      throwsA(isA<WorkspaceOverlapsInput>()),
    );
    final updated = await AddInputsUseCase(repo)(created, [input]);
    expect(updated.inputs.single.path, input);
  });

  test('recent workspaces can be loaded and forgotten', () async {
    final repo = FakeWorkspaceRepo(
      recent: [const RecentWorkspaceEntity(path: '/a', name: 'a')],
    );
    expect(await LoadRecentWorkspacesUseCase(repo)(), hasLength(1));
    await ForgetRecentWorkspaceUseCase(repo)('/a');
    expect(await LoadRecentWorkspacesUseCase(repo)(), isEmpty);
  });
}
