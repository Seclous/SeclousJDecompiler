import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/xref/xref_isolate_runner.dart';
import 'package:seclous_jdecompiler/services/xref/xref_service.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'xref_fixtures.dart';

void main() {
  late Directory temp;
  late XrefFixtures fixtures;
  late WorkspaceStoreService store;
  late ScanService scan;
  late XrefService service;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('xref_service_test_');
    fixtures = XrefFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    scan = ScanService(store);
    service = XrefService(store);
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir]);
    await scan.scan(onProgress: (_) {});
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  String sha(List<int> bytes) => sha256.convert(bytes).toString();
  final progress = <IndexProgressIn>[];
  Future<bool> index({Future<void>? cancel}) => service.index(onProgress: progress.add, cancel: cancel);

  test('before indexing the summary shows nothing indexed', () async {
    final summary = await service.loadSummary();
    expect(summary.uniqueArchiveCount, 5); // ear, war, util, core, plugin
    expect((summary.indexedArchiveCount, summary.classCount, summary.refCount), (0, 0, 0));
    expect(summary.indexedAt, isNull);
    expect(await service.isIndexed(sha(fixtures.coreJar)), isFalse);
  });

  test('indexes every unique archive, nested ones through their parents', () async {
    expect(await index(), isTrue);

    final summary = await service.loadSummary();
    expect(summary.indexedArchiveCount, 5);
    // Repo, Entity, Key, Strings, Controller, Plugin (multi-release copy, module-info, corrupt class left out).
    expect(summary.classCount, 6);
    expect(summary.refCount, greaterThan(10));
    expect(summary.indexedAt, isNotNull);
    expect(summary.dependencyCount, 3); // war → core, war → util, plugin → core
    expect(summary.unresolvedCount, 2); // javax/servlet/Servlet, com/missing/Gone
    expect(await service.isIndexed(sha(fixtures.coreJar)), isTrue);
    expect(progress.last.archivesDone, progress.last.archivesTotal);
    expect(progress.last.classesIndexed, 6);

    final db = store.database!;
    final findings = await (db.select(db.findings)..where((t) => t.source.equals(XrefService.findingSource))).get();
    expect(findings.map((f) => (f.kind, f.path.endsWith('util.jar!/com/acme/util/Broken.class'))), [
      ('classFileCorrupt', true),
    ]);
  });

  test('used by: class and member level, across archives', () async {
    await index();

    final repoUsers = await service.usedBy('com/acme/core/Repo');
    expect(repoUsers.map((u) => u.className), ['com/acme/plugin/Plugin', 'com/acme/web/Controller']);
    final controller = repoUsers.last;
    expect(controller.archiveSha256, sha(fixtures.war));
    expect(controller.entryName, XrefFixtures.controller);
    expect(controller.archivePath, endsWith('app.ear!/web.war'));

    final loadUsers = await service.usedBy(
      'com/acme/core/Repo',
      memberKind: MemberRefKindIn.method,
      memberName: 'load',
      memberDescriptor: '(Lcom/acme/core/Key;)Lcom/acme/core/Entity;',
    );
    expect(loadUsers.map((u) => u.className), ['com/acme/web/Controller']);
    expect(
      await service.usedBy(
        'com/acme/core/Repo',
        memberKind: MemberRefKindIn.field,
        memberName: 'load',
        memberDescriptor: 'I',
      ),
      isEmpty,
    );
    // Key is only used in descriptors of members (Repo declares load(Key), Controller calls it).
    expect((await service.usedBy('com/acme/core/Key')).map((u) => u.className), [
      'com/acme/core/Repo',
      'com/acme/web/Controller',
    ]);
    expect(await service.usedBy('com/acme/unknown/Nothing'), isEmpty);
    expect(await service.usedBy('com/acme/core/Repo', limit: 1), hasLength(1));
  });

  test('uses: referenced classes with the archive that defines them', () async {
    await index();

    final uses = await service.uses(sha(fixtures.war), XrefFixtures.controller);
    final byName = {for (final u in uses) u.className: u};
    expect(byName.keys, containsAll(['com/acme/core/Repo', 'com/acme/util/Strings', 'java/lang/String']));
    expect(byName['com/acme/core/Repo']!.archiveSha256, sha(fixtures.coreJar));
    expect(byName['com/acme/core/Repo']!.entryName, 'com/acme/core/Repo.class');
    // The core jar's shallowest location is the copy on disk.
    expect(byName['com/acme/core/Repo']!.archivePath, endsWith('copy-of-core.jar'));
    expect(byName['com/acme/core/Repo']!.refCount, 2); // the class + load(Key)
    expect(byName['com/acme/util/Strings']!.archivePath, endsWith('web.war!/WEB-INF/lib/util.jar'));
    expect(byName['java/lang/String']!.platform, isTrue);
    expect(byName['java/lang/String']!.archiveSha256, isNull);
    expect(byName['javax/servlet/Servlet']!.archiveSha256, isNull);
    expect(byName['javax/servlet/Servlet']!.platform, isFalse);
    expect(uses.map((u) => u.className).toList(), [...uses.map((u) => u.className)]..sort());
  });

  test('dependency graph, edge details and unresolved references', () async {
    await index();

    final graph = await service.loadGraph();
    expect(graph.nodes, hasLength(5));
    final war = graph.nodes.singleWhere((n) => n.sha256 == sha(fixtures.war));
    expect((war.kind, war.classCount, war.unresolvedCount), ('war', 1, 2));
    expect(war.path, endsWith('app.ear!/web.war'));
    final edges = {for (final e in graph.edges) (e.fromSha256, e.toSha256): e};
    expect(edges.keys.toSet(), {
      (sha(fixtures.war), sha(fixtures.coreJar)),
      (sha(fixtures.war), sha(fixtures.utilJar)),
      (sha(fixtures.pluginJar), sha(fixtures.coreJar)),
    });
    final warToCore = edges[(sha(fixtures.war), sha(fixtures.coreJar))]!;
    expect(warToCore.classCount, 3); // Repo, Entity and Key (from the load descriptor)
    expect(warToCore.refCount, greaterThanOrEqualTo(warToCore.classCount));

    final unresolved = await service.loadUnresolved();
    expect(unresolved.map((u) => u.className).toSet(), {'javax/servlet/Servlet', 'com/missing/Gone'});
    expect(unresolved.every((u) => u.archiveCount == 1), isTrue);
    expect(await service.loadUnresolved(sha256: sha(fixtures.coreJar)), isEmpty);
    expect(await service.loadUnresolved(sha256: sha(fixtures.war)), hasLength(2));
  });

  test('a second run has nothing to do; a rescan without an input drops its archive', () async {
    await index();
    progress.clear();
    expect(await index(), isTrue);
    expect(progress, isEmpty);

    await File(fixtures.plugin).delete();
    await scan.scan(onProgress: (_) {});
    expect(await index(), isTrue);
    final summary = await service.loadSummary();
    expect((summary.indexedArchiveCount, summary.dependencyCount), (4, 2));
    expect(await service.usedBy('com/acme/core/Repo'), hasLength(1));
  });

  test('a changed input becomes a finding and stays pending', () async {
    await File(fixtures.plugin).writeAsBytes([...fixtures.pluginJar, 0, 0, 0]);
    expect(await index(), isTrue);

    final summary = await service.loadSummary();
    expect(summary.indexedArchiveCount, 4);
    final db = store.database!;
    final findings = await (db.select(db.findings)..where((t) => t.kind.equals('archiveChanged'))).get();
    expect(findings.single.path, fixtures.plugin);
    expect(findings.single.source, XrefService.findingSource);
  });

  test('cancelling keeps what was stored', () async {
    final runner = _GatedRunner();
    service = XrefService(store, runner: runner);
    final cancel = Completer<void>();
    final run = service.index(onProgress: (_) {}, cancel: cancel.future);
    await runner.firstArchive.future;
    cancel.complete();
    expect(await run, isFalse);
    final summary = await service.loadSummary();
    expect(summary.indexedArchiveCount, inInclusiveRange(1, 4));
  });

  for (final version in [6, 7, 9]) {
    test('a v$version index (older reference data) is dropped on open, rebuilt by the next run', () async {
      expect(await index(), isTrue);
      final before = (await service.loadSummary()).refCount;
      final dir = store.currentPath!;
      await store.close();
      sqlite.sqlite3.open(p.join(dir, WorkspaceStoreService.databaseFileName))
        ..execute('DROP TABLE xref_config_links')
        ..execute('ALTER TABLE xref_refs DROP COLUMN flags')
        ..execute(version < 8 ? 'ALTER TABLE xref_refs DROP COLUMN use_count' : 'SELECT 1')
        ..execute('PRAGMA user_version = $version')
        ..close();

      await store.open(dir);
      final dropped = await service.loadSummary();
      expect((dropped.indexedArchiveCount, dropped.refCount, dropped.dependencyCount), (0, 0, 0));
      expect(await service.isIndexed(sha(fixtures.coreJar)), isFalse);
      expect(await index(), isTrue);
      expect((await service.loadSummary()).refCount, before);
    });
  }

  test('fails without an open workspace', () async {
    await store.close();
    expect(() => service.loadSummary(), throwsStateError);
    expect(() => index(), throwsStateError);
  });
}

/// Lets the real isolate run but completes [firstArchive] when the first archive arrives.
final class _GatedRunner extends XrefIsolateRunner {
  final firstArchive = Completer<void>();

  @override
  Future<int?> run({
    required List<IndexNodeIn> roots,
    required String tempDirectory,
    required void Function(IndexedArchiveIn archive) onArchive,
    required void Function(IndexProgressIn progress) onProgress,
    Future<void>? cancel,
  }) => super.run(
    roots: roots,
    tempDirectory: tempDirectory,
    onArchive: (archive) {
      onArchive(archive);
      if (!firstArchive.isCompleted) firstArchive.complete();
    },
    onProgress: onProgress,
    cancel: cancel,
  );
}
