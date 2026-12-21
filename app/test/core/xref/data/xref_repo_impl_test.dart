import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/xref/data/xref_repo_impl.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_usecases.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/xref/xref_connections.dart';
import 'package:seclous_jdecompiler/services/xref/xref_service.dart';

import '../../../services/xref/xref_fixtures.dart';

void main() {
  late Directory temp;
  late XrefFixtures fixtures;
  late WorkspaceStoreService store;
  late XrefRepoImpl repo;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('xref_repo_test_');
    fixtures = XrefFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    repo = XrefRepoImpl(XrefService(store), XrefConnections(store));
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir]);
    await ScanService(store).scan(onProgress: (_) {});
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  String sha(List<int> bytes) => sha256.convert(bytes).toString();

  test('indexes via the use cases and maps every query to entities', () async {
    expect((await LoadXrefSummaryUseCase(repo).call()).hasPending, isTrue);

    final progress = <XrefProgressEntity>[];
    expect(await BuildXrefIndexUseCase(repo).call(onProgress: progress.add), isTrue);
    expect(progress.last.fraction, 1);

    final summary = await repo.loadSummary();
    expect((summary.indexedArchiveCount, summary.hasPending, summary.unresolvedCount), (5, false, 2));
    expect(await IsArchiveIndexedUseCase(repo).call(sha(fixtures.coreJar)), isTrue);

    final users = await LoadClassUsagesUseCase(repo).call(const XrefTarget.ofClass('com/acme/core/Repo'));
    expect(users.map((u) => u.className), contains('com/acme/web/Controller'));
    final fieldUsers = await repo.usedBy(
      const XrefTarget.ofMember('com/acme/core/Repo', kind: XrefMemberKind.field, name: 'nope', descriptor: 'I'),
    );
    expect(fieldUsers, isEmpty);

    final uses = await LoadClassDependenciesUseCase(repo).call(sha(fixtures.war), XrefFixtures.controller);
    expect(uses.map((d) => d.resolution).toSet(), {
      ClassResolution.archive,
      ClassResolution.platform,
      ClassResolution.unresolved,
    });

    final graph = await LoadDependencyGraphUseCase(repo).call();
    expect(graph.edges, hasLength(3));
    expect(graph.node(sha(fixtures.war))!.unresolvedCount, greaterThan(0));

    final unresolved = await LoadUnresolvedClassesUseCase(repo).call();
    expect(unresolved.map((u) => u.className), containsAll(['javax/servlet/Servlet', 'com/missing/Gone']));
  });

  test('errors leave the repo as AppException', () async {
    await store.close();
    expect(repo.loadSummary, throwsA(isA<Unexpected>()));
    expect(() => repo.index(onProgress: (_) {}), throwsA(isA<Unexpected>()));
  });
}
