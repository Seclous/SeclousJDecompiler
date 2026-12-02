import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_in.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late Directory temp;
  late String inputDir;
  late String inputJar;
  final services = <WorkspaceStoreService>[];

  WorkspaceStoreService newService() {
    final service = WorkspaceStoreService();
    services.add(service);
    return service;
  }

  String wsPath(String name) => p.join(temp.path, name);

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('ws_store_test_');
    inputDir = p.join(temp.path, 'inputs');
    await Directory(inputDir).create();
    inputJar = p.join(inputDir, 'app.jar');
    await File(inputJar).writeAsBytes([0x50, 0x4b, 0x03, 0x04]);
  });

  tearDown(() async {
    for (final service in services) {
      await service.close();
    }
    services.clear();
    await temp.delete(recursive: true);
  });

  group('create', () {
    test('creates the DB and lock in a new directory and opens the workspace', () async {
      final service = newService();
      final now = DateTime.utc(2026, 12, 2, 10, 30);

      final ws = await service.create(
        directory: wsPath('new/ws'),
        name: 'Acme',
        inputs: [inputDir, inputJar],
        now: now,
      );

      expect(ws.path, WorkspaceStoreService.canonicalPath(wsPath('new/ws')));
      expect(ws.name, 'Acme');
      expect(ws.createdAt, now);
      expect(ws.inputs.map((i) => (i.path, i.kind)), [(inputDir, InputKindIn.directory), (inputJar, InputKindIn.file)]);
      expect(ws.inputs.first.addedAt, now);
      expect(File(p.join(ws.path, WorkspaceStoreService.databaseFileName)).existsSync(), isTrue);
      expect(File(p.join(ws.path, WorkspaceStoreService.lockFileName)).existsSync(), isTrue);
      expect(service.currentPath, ws.path);
      expect(service.database, isNotNull);
    });

    test('accepts an existing empty directory', () async {
      await Directory(wsPath('empty')).create();
      final ws = await newService().create(directory: wsPath('empty'), name: 'x', inputs: const []);
      expect(ws.inputs, isEmpty);
    });

    test('rejects a non-empty directory', () async {
      await Directory(wsPath('full')).create();
      await File(p.join(wsPath('full'), 'something.txt')).writeAsString('x');

      await expectLater(
        newService().create(directory: wsPath('full'), name: 'x', inputs: const []),
        throwsA(isA<WorkspaceDirectoryNotEmpty>()),
      );
    });

    test('rejects a missing input before touching the disk', () async {
      final missing = p.join(temp.path, 'missing.jar');

      await expectLater(
        newService().create(directory: wsPath('ws'), name: 'x', inputs: [missing]),
        throwsA(isA<InputNotFound>().having((e) => e.inputPath, 'inputPath', missing)),
      );
      expect(Directory(wsPath('ws')).existsSync(), isFalse);
    });

    test('stores an input listed twice only once', () async {
      final ws = await newService().create(directory: wsPath('ws'), name: 'x', inputs: [inputJar, inputJar]);
      expect(ws.inputs, hasLength(1));
    });
  });

  group('open', () {
    test('reopens a closed workspace without losing anything (F10.1)', () async {
      final first = newService();
      final created = await first.create(directory: wsPath('ws'), name: 'Acme', inputs: [inputDir]);
      await first.close();
      expect(first.database, isNull);

      final reopened = await newService().open(wsPath('ws'));

      expect(reopened.path, created.path);
      expect(reopened.name, 'Acme');
      expect(reopened.createdAt, created.createdAt);
      expect(reopened.inputs.single.path, inputDir);
      expect(reopened.inputs.single.kind, InputKindIn.directory);
    });

    test('rejects a directory without a workspace', () async {
      await Directory(wsPath('plain')).create();
      await expectLater(newService().open(wsPath('plain')), throwsA(isA<WorkspaceNotFound>()));
    });

    test('rejects a workspace.db that is not a SQLite file', () async {
      await Directory(wsPath('bad')).create();
      await File(p.join(wsPath('bad'), WorkspaceStoreService.databaseFileName)).writeAsString('not a database' * 100);

      final service = newService();
      await expectLater(service.open(wsPath('bad')), throwsA(isA<WorkspaceCorrupt>()));
      expect(service.currentPath, isNull);
    });

    test('rejects a SQLite file of another application', () async {
      await Directory(wsPath('foreign')).create();
      sqlite.sqlite3.open(p.join(wsPath('foreign'), WorkspaceStoreService.databaseFileName))
        ..execute('CREATE TABLE t (x)')
        ..close();

      await expectLater(newService().open(wsPath('foreign')), throwsA(isA<WorkspaceNotFound>()));
    });

    test('rejects a workspace from a newer app version', () async {
      final creator = newService();
      await creator.create(directory: wsPath('ws'), name: 'x', inputs: const []);
      await creator.close();
      sqlite.sqlite3.open(p.join(wsPath('ws'), WorkspaceStoreService.databaseFileName))
        ..execute('PRAGMA user_version = 99')
        ..close();

      await expectLater(
        newService().open(wsPath('ws')),
        throwsA(
          isA<WorkspaceSchemaMismatch>()
              .having((e) => e.foundVersion, 'found', 99)
              .having((e) => e.expectedVersion, 'expected', WorkspaceDatabase.currentSchemaVersion),
        ),
      );
    });

    test('opening the current workspace again returns it', () async {
      final service = newService();
      final created = await service.create(directory: wsPath('ws'), name: 'x', inputs: const []);
      final again = await service.open(wsPath('ws'));
      expect(again.path, created.path);
      expect(service.currentPath, created.path);
    });

    test('switching workspaces closes (and unlocks) the previous one', () async {
      final service = newService();
      await service.create(directory: wsPath('a'), name: 'a', inputs: const []);
      await service.create(directory: wsPath('b'), name: 'b', inputs: const []);

      expect(service.currentPath, WorkspaceStoreService.canonicalPath(wsPath('b')));
      final other = await newService().open(wsPath('a')); // 'a' is no longer locked
      expect(other.name, 'a');
    });

    test('a failed open keeps the current workspace open', () async {
      final service = newService();
      final current = await service.create(directory: wsPath('ws'), name: 'x', inputs: const []);
      await Directory(wsPath('plain')).create();

      await expectLater(service.open(wsPath('plain')), throwsA(isA<WorkspaceNotFound>()));

      expect(service.currentPath, current.path);
      expect(await service.addInputs([inputJar]), isA<WorkspaceIn>());
    });
  });

  group('lock', () {
    test('a second instance cannot open a workspace that is open', () async {
      final first = newService();
      await first.create(directory: wsPath('ws'), name: 'x', inputs: const []);

      final second = newService();
      await expectLater(second.open(wsPath('ws')), throwsA(isA<WorkspaceLocked>()));

      await first.close();
      expect((await second.open(wsPath('ws'))).name, 'x');
    });

    test(
      'the lock is held at OS level (another handle cannot lock the file)',
      () async {
        final service = newService();
        final ws = await service.create(directory: wsPath('ws'), name: 'x', inputs: const []);

        final handle = await File(p.join(ws.path, WorkspaceStoreService.lockFileName)).open(mode: FileMode.append);
        addTearDown(handle.close);
        await expectLater(handle.lock(FileLock.exclusive), throwsA(isA<FileSystemException>()));
      },
      // fcntl locks (POSIX) never conflict within one process; the in-process set covers that case.
      skip: !Platform.isWindows,
    );
  });

  group('addInputs', () {
    test('adds new inputs and ignores known ones', () async {
      final service = newService();
      await service.create(directory: wsPath('ws'), name: 'x', inputs: [inputJar]);

      final ws = await service.addInputs([inputJar, inputDir]);

      expect(ws.inputs.map((i) => i.path), [inputJar, inputDir]);
    });

    test('rejects missing inputs', () async {
      final service = newService();
      await service.create(directory: wsPath('ws'), name: 'x', inputs: const []);

      await expectLater(service.addInputs([p.join(temp.path, 'nope')]), throwsA(isA<InputNotFound>()));
    });

    test('fails when no workspace is open', () async {
      await expectLater(newService().addInputs([inputJar]), throwsA(isA<StateError>()));
    });
  });

  test('close without an open workspace is a no-op', () async {
    await newService().close();
  });
}
