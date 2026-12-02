import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

import '../../../helpers/fake_workspace_repo.dart';

void main() {
  final wsA = p.absolute('ws', 'a');
  final wsB = p.absolute('ws', 'b');
  late FakeWorkspaceRepo repo;
  late ProviderContainer container;

  setUp(() {
    repo = FakeWorkspaceRepo();
    container = ProviderContainer.test(overrides: [workspaceRepoProvider.overrideWithValue(repo)]);
  });

  WorkspaceNotifier notifier() => container.read(workspaceProvider.notifier);

  test('starts without a workspace', () async {
    expect(await container.read(workspaceProvider.future), isNull);
  });

  test('create opens the workspace and refreshes the recent list', () async {
    expect(await container.read(recentWorkspacesProvider.future), isEmpty);

    await notifier().create(directory: wsA, name: 'A');

    expect(container.read(workspaceProvider).value?.name, 'A');
    expect(await container.read(recentWorkspacesProvider.future), [RecentWorkspaceEntity(path: wsA, name: 'A')]);
  });

  test('a failed open keeps the previous workspace as value', () async {
    await notifier().create(directory: wsA, name: 'A');

    await notifier().open(wsB);

    final state = container.read(workspaceProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<WorkspaceNotFound>());
    expect(state.value?.path, wsA);
  });

  test('open, addInputs and close update the state', () async {
    await notifier().create(directory: wsA, name: 'A');
    await notifier().create(directory: wsB, name: 'B');

    await notifier().open(wsA);
    expect(container.read(workspaceProvider).value?.name, 'A');

    await notifier().addInputs([p.absolute('in', 'x.jar')]);
    expect(container.read(workspaceProvider).value?.inputs, hasLength(1));

    await notifier().close();
    final state = container.read(workspaceProvider);
    expect(state.hasError, isFalse);
    expect(state.value, isNull);
  });

  test('addInputs without a workspace or inputs does nothing', () async {
    await notifier().addInputs([p.absolute('x.jar')]);
    await notifier().create(directory: wsA, name: 'A');
    await notifier().addInputs(const []);
    expect(repo.calls, ['create $wsA']);
  });

  test('a failing close reports the error', () async {
    await notifier().create(directory: wsA, name: 'A');
    repo.failNext = const StorageFull();

    await notifier().close();

    expect(container.read(workspaceProvider).error, isA<StorageFull>());
  });

  test('forget removes a recent workspace', () async {
    repo.recent.add(const RecentWorkspaceEntity(path: '/x', name: 'x'));
    expect(await container.read(recentWorkspacesProvider.future), hasLength(1));

    await container.read(recentWorkspacesProvider.notifier).forget('/x');

    expect(container.read(recentWorkspacesProvider).value, isEmpty);
    expect(repo.recent, isEmpty);
  });
}
