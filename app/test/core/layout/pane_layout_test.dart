import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/layout/data/pane_layout_repo_impl.dart';
import 'package:seclous_jdecompiler/core/layout/domain/pane_layout_repo.dart';
import 'package:seclous_jdecompiler/core/layout/state/pane_layout_provider.dart';
import 'package:seclous_jdecompiler/services/storage/key_value_store_service.dart';

import '../../helpers/pump_app.dart';

final class _FailingPaneLayoutRepo implements PaneLayoutRepo {
  @override
  Future<Map<String, double>> load() async => {};

  @override
  Future<void> saveWidth(String paneId, double? width) async => throw const StorageFull();

  @override
  Future<void> clear() async => throw const StorageFull();
}

void main() {
  group('PaneLayoutRepoImpl', () {
    Future<PaneLayoutRepoImpl> createRepo([Map<String, Object> values = const {}]) async =>
        PaneLayoutRepoImpl(KeyValueStoreService(await fakeSharedPreferences(values)));

    test('load is empty when nothing is stored', () async {
      expect(await (await createRepo()).load(), isEmpty);
    });

    test('save + load round trip; null removes a width', () async {
      final repo = await createRepo();
      await repo.saveWidth('a', 240);
      await repo.saveWidth('b', 300.5);
      expect(await repo.load(), {'a': 240.0, 'b': 300.5});

      await repo.saveWidth('a', null);
      expect(await repo.load(), {'b': 300.5});
      await repo.saveWidth('b', null);
      expect(await repo.load(), isEmpty);
    });

    test('clear forgets every width', () async {
      final repo = await createRepo({PaneLayoutRepoImpl.widthsKey: '{"a": 200, "b": 300}'});
      await repo.clear();
      expect(await repo.load(), isEmpty);
    });

    test('malformed data is ignored', () async {
      expect(await (await createRepo({PaneLayoutRepoImpl.widthsKey: 'not json'})).load(), isEmpty);
      expect(await (await createRepo({PaneLayoutRepoImpl.widthsKey: '[1, 2]'})).load(), isEmpty);
      expect(await (await createRepo({PaneLayoutRepoImpl.widthsKey: '{"a": 200, "b": "x", "c": -5, "d": 0}'})).load(), {
        'a': 200.0,
      });
    });
  });

  group('PaneLayoutNotifier', () {
    test('loads stored widths and updates + persists them', () async {
      final container = ProviderContainer.test(
        overrides: await defaultTestOverrides({PaneLayoutRepoImpl.widthsKey: '{"a": 250}'}),
      );
      expect(await container.read(paneLayoutProvider.future), {'a': 250.0});

      await container.read(paneLayoutProvider.notifier).setWidth('b', 180);
      expect(container.read(paneLayoutProvider).value, {'a': 250.0, 'b': 180.0});
      expect(await container.read(paneLayoutRepoProvider).load(), {'a': 250.0, 'b': 180.0});

      await container.read(paneLayoutProvider.notifier).setWidth('a', null);
      expect(container.read(paneLayoutProvider).value, {'b': 180.0});
    });

    test('a failed save keeps the width for the session', () async {
      final container = ProviderContainer.test(
        overrides: [
          ...await defaultTestOverrides(),
          paneLayoutRepoProvider.overrideWithValue(_FailingPaneLayoutRepo()),
        ],
      );
      await container.read(paneLayoutProvider.future);

      await container.read(paneLayoutProvider.notifier).setWidth('a', 222);

      expect(container.read(paneLayoutProvider).value, {'a': 222.0});
    });

    test('resetAll clears state and storage', () async {
      final container = ProviderContainer.test(
        overrides: await defaultTestOverrides({PaneLayoutRepoImpl.widthsKey: '{"a": 250}'}),
      );
      await container.read(paneLayoutProvider.future);

      await container.read(paneLayoutProvider.notifier).resetAll();

      expect(container.read(paneLayoutProvider).value, isEmpty);
      expect(await container.read(paneLayoutRepoProvider).load(), isEmpty);
    });

    test('a failed resetAll is reported', () async {
      final container = ProviderContainer.test(
        overrides: [
          ...await defaultTestOverrides(),
          paneLayoutRepoProvider.overrideWithValue(_FailingPaneLayoutRepo()),
        ],
        retry: (_, _) => null,
      );
      await container.read(paneLayoutProvider.future);

      await container.read(paneLayoutProvider.notifier).resetAll();

      expect(container.read(paneLayoutProvider).error, isA<StorageFull>());
    });
  });
}
