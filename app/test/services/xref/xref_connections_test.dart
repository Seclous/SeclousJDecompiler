import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/xref/data/xref_repo_impl.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_usecases.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/xref/xref_connections.dart';
import 'package:seclous_jdecompiler/services/xref/xref_service.dart';

import '../../helpers/class_file_builder.dart';
import '../../helpers/zip_builder.dart';

/// Connection finder (F12) over a real index:
///
/// * `a.jar`: `A` has a field of type `B`; its nested `A$Inner` has a field of type `X`.
/// * `b.jar`: `B extends C`.
/// * `c.jar`: `C` calls `D.run()` and has a field of type `Cycle`; `Cycle extends B` (a cycle B → C → Cycle → B).
/// * `d.jar`: `D` (uses `java/lang/String`, a platform class: never a link).
/// * `x.jar`: `X` has fields of type `D` and `javax/annotation/Resource` (`ann.jar`: a JDK package in a jar).
/// * `dup.jar`: another `com/d/D` and `com/dup/Y` with a field of type `D` (resolves to its own archive's `D`).
void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late XrefRepoImpl repo;
  late XrefConnections connections;
  final shas = <String, String>{};

  ZipTestEntry cls(
    String name, {
    String? superName,
    List<String> fieldTypes = const [],
    List<TestRef> refs = const [],
  }) => ZipTestEntry(
    '$name.class',
    buildClassFile(
      name: name,
      superName: superName ?? 'java/lang/Object',
      fields: [for (var i = 0; i < fieldTypes.length; i++) TestMember(0x0002, 'f$i', 'L${fieldTypes[i]};')],
      refs: refs,
    ),
  );

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('xref_connections_test_');
    final inputs = await Directory(p.join(temp.path, 'inputs')).create();
    final jars = {
      'a.jar': [
        cls('com/a/A', fieldTypes: ['com/b/B']),
        cls(r'com/a/A$Inner', fieldTypes: ['com/x/X']),
      ],
      'b.jar': [cls('com/b/B', superName: 'com/c/C')],
      'c.jar': [
        cls('com/c/C', fieldTypes: ['com/c/Cycle'], refs: const [TestRef(TestRefKind.method, 'com/d/D', 'run', '()V')]),
        cls('com/c/Cycle', superName: 'com/b/B'),
      ],
      'd.jar': [
        cls('com/d/D', fieldTypes: ['java/lang/String']),
      ],
      'x.jar': [
        cls('com/x/X', fieldTypes: ['com/d/D', 'javax/annotation/Resource']),
      ],
      'ann.jar': [cls('javax/annotation/Resource')],
      'dup.jar': [
        cls('com/d/D'),
        cls('com/dup/Y', fieldTypes: ['com/d/D']),
      ],
    };
    for (final MapEntry(key: name, value: entries) in jars.entries) {
      final bytes = buildZip(entries);
      await File(p.join(inputs.path, name)).writeAsBytes(bytes);
      shas[name] = crypto.sha256.convert(bytes).toString();
    }
    store = WorkspaceStoreService();
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [inputs.path]);
    expect(await ScanService(store).scan(onProgress: (_) {}), isTrue);
    expect(await XrefService(store).index(onProgress: (_) {}), isTrue);
    connections = XrefConnections(store);
    repo = XrefRepoImpl(XrefService(store), connections);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  ConnectionClassRef ref(String jar, String entry) =>
      ConnectionClassRef(sha256: shas[jar]!, archivePath: '/$jar', entryName: entry);

  List<String> names(ConnectionResultEntity result) => [
    for (final path in result.paths) path.map((i) => result.classes[i].simpleName).join(' > '),
  ];

  test('every chain up to maxHops, shortest first, nested classes merged into their outer class', () async {
    final search = await FindConnectionsUseCase(repo)
        .call(ConnectionQuery(from: ref('a.jar', 'com/a/A.class'), to: ref('d.jar', 'com/d/D.class')));
    expect(search.problem, isNull);
    // D references nothing that leads back to A.
    expect(search.backward.paths, isEmpty);
    final result = search.forward;
    expect(names(result), ['A > X > D', 'A > B > C > D']);
    expect(result.truncated, isFalse);
    expect(result.shortestHops, 2);
    final d = result.classes[result.paths.first.last];
    expect((d.sha256, d.entryName, d.className), (shas['d.jar'], 'com/d/D.class', 'com/d/D'));
    expect(d.archivePath, endsWith('d.jar'));
  });

  test('a nested class as start counts as its outer class', () async {
    final result = await repo.findConnections(
      ConnectionQuery(from: ref('a.jar', r'com/a/A$Inner.class'), to: ref('d.jar', 'com/d/D.class'), maxHops: 2),
    );
    expect(names(result), ['A > X > D']);
  });

  test('maxHops limits the chains; the reverse direction is not searched', () async {
    final short = await repo.findConnections(
      ConnectionQuery(from: ref('a.jar', 'com/a/A.class'), to: ref('d.jar', 'com/d/D.class'), maxHops: 1),
    );
    expect(short.paths, isEmpty);
    expect(short.problem, isNull);
    final reverse = await repo.findConnections(
      ConnectionQuery(from: ref('d.jar', 'com/d/D.class'), to: ref('a.jar', 'com/a/A.class'), maxHops: 12),
    );
    expect(reverse.paths, isEmpty);
  });

  test('a class name defined twice resolves to the referencing archive first', () async {
    final own = await repo.findConnections(
      ConnectionQuery(from: ref('dup.jar', 'com/dup/Y.class'), to: ref('dup.jar', 'com/d/D.class')),
    );
    expect(names(own), ['Y > D']);
    final other = await repo.findConnections(
      ConnectionQuery(from: ref('dup.jar', 'com/dup/Y.class'), to: ref('d.jar', 'com/d/D.class')),
    );
    expect(other.paths, isEmpty);
    // An archive that doesn't define the name reaches every class of that name (like *Usages*).
    for (final jar in ['d.jar', 'dup.jar']) {
      final any = await repo.findConnections(
        ConnectionQuery(from: ref('x.jar', 'com/x/X.class'), to: ref(jar, 'com/d/D.class'), maxHops: 1),
      );
      expect(names(any), ['X > D'], reason: jar);
    }
  });

  test('a JDK-package class from a jar is a link (only .jmod classes are not)', () async {
    final result = await repo.findConnections(
      ConnectionQuery(from: ref('a.jar', 'com/a/A.class'), to: ref('ann.jar', 'javax/annotation/Resource.class')),
    );
    expect(names(result), ['A > X > Resource']);
  });

  test('cycles: chains never visit a class twice', () async {
    final result = await repo.findConnections(
      ConnectionQuery(from: ref('b.jar', 'com/b/B.class'), to: ref('c.jar', 'com/c/Cycle.class'), maxHops: 12),
    );
    // B > Cycle = possible dispatch (Cycle extends B, on by default).
    expect(names(result), ['B > Cycle', 'B > C > Cycle']);
  });

  test('problems: classes not in the index, the same class', () async {
    final missingFrom = await repo.findConnections(
      ConnectionQuery(from: ref('a.jar', 'com/a/Nope.class'), to: ref('d.jar', 'com/d/D.class')),
    );
    expect(missingFrom.problem, ConnectionProblem.fromNotIndexed);
    final missingTo = await repo.findConnections(
      ConnectionQuery(from: ref('a.jar', 'com/a/A.class'), to: ref('d.jar', 'com/d/Nope.class')),
    );
    expect(missingTo.problem, ConnectionProblem.toNotIndexed);
    final same = await repo.findConnections(
      ConnectionQuery(from: ref('a.jar', r'com/a/A$Inner.class'), to: ref('a.jar', 'com/a/A.class')),
    );
    expect(same.problem, ConnectionProblem.sameClass);
  });

  test('a cancelled search returns what it found as truncated', () async {
    final result = await repo.findConnections(
      ConnectionQuery(from: ref('a.jar', 'com/a/A.class'), to: ref('d.jar', 'com/d/D.class')),
      cancel: Future<void>.value(),
    );
    expect(result.truncated, isTrue);
  });

  group('meeting points (F12.9)', () {
    String chain(ConnectionMeetingsEntity m, List<int> c) => c.map((i) => m.classes[i].simpleName).join(' > ');
    List<(String, String)> chains(ConnectionMeetingsEntity m, List<ConnectionMeeting> list) => [
      for (final x in list) (chain(m, x.first), chain(m, x.second)),
    ];

    test('common users and dependencies, chains in the direction of the links', () async {
      final query = ConnectionQuery(from: ref('b.jar', 'com/b/B.class'), to: ref('x.jar', 'com/x/X.class'));
      final m = await FindMeetingsUseCase(repo).call(ConnectionMeetingQuery(query));
      expect(m.problem, isNull);
      expect(m.classes.take(2).map((c) => c.simpleName), ['B', 'X']);
      // A uses B and (through A$Inner) X; B and X both lead to D.
      expect(chains(m, m.users), [('A > B', 'A > X')]);
      // C and X name com/d/D, which d.jar and dup.jar both define (F12.3): two meeting points.
      expect(chains(m, m.dependencies), [('B > C > D', 'X > D'), ('B > C > D', 'X > D')]);
      expect({for (final d in m.dependencies) m.classes[d.point].sha256}, {shas['d.jar'], shas['dup.jar']});
      final user = m.users.single;
      expect(m.typesOf(user.first[0], user.first[1]), isNotEmpty);
      expect(m.typesOf(m.dependencies.first.first[0], m.dependencies.first.first[1]), {ConnectionType.inheritance});
      expect(m.truncated, isFalse);

      // A flagged class is never part of a chain (nor a meeting point).
      final flagged = await repo.findMeetings(ConnectionMeetingQuery(query, flags: {ref('a.jar', 'com/a/A.class')}));
      expect(flagged.users, isEmpty);
      expect(flagged.dependencies, hasLength(2));
      // Flagging class A or B itself leaves nothing.
      final self = await repo.findMeetings(ConnectionMeetingQuery(query, flags: {query.from}));
      expect((self.isEmpty, self.problem), (true, null));
    });

    test('a chain never runs through the other class', () async {
      final query = ConnectionQuery(from: ref('c.jar', 'com/c/C.class'), to: ref('d.jar', 'com/d/D.class'));
      final m = await repo.findMeetings(ConnectionMeetingQuery(query));
      // B > C > D would reach D through C: B and Cycle are no common users, A is (through X).
      expect(chains(m, m.users), [('A > B > C', 'A > X > D')]);
      final noX = await repo.findMeetings(ConnectionMeetingQuery(query, flags: {ref('x.jar', 'com/x/X.class')}));
      expect(noX.users, isEmpty);
    });

    test('problems and cancel', () async {
      final missing = await repo.findMeetings(
        ConnectionMeetingQuery(
          ConnectionQuery(from: ref('a.jar', 'com/a/Nope.class'), to: ref('d.jar', 'com/d/D.class')),
        ),
      );
      expect(missing.problem, ConnectionProblem.fromNotIndexed);
      final missingTo = await repo.findMeetings(
        ConnectionMeetingQuery(
          ConnectionQuery(from: ref('a.jar', 'com/a/A.class'), to: ref('d.jar', 'com/d/Nope.class')),
        ),
      );
      expect(missingTo.problem, ConnectionProblem.toNotIndexed);
      final same = await repo.findMeetings(
        ConnectionMeetingQuery(
          ConnectionQuery(from: ref('a.jar', r'com/a/A$Inner.class'), to: ref('a.jar', 'com/a/A.class')),
        ),
      );
      expect(same.problem, ConnectionProblem.sameClass);
      final cancelled = await repo.findMeetings(
        ConnectionMeetingQuery(ConnectionQuery(from: ref('b.jar', 'com/b/B.class'), to: ref('x.jar', 'com/x/X.class'))),
        cancel: Future<void>.value(),
      );
      expect(cancelled.truncated, isTrue);
    });
  });

  test('service: collect returns null for unknown classes, nodes leaves unknown ids out', () async {
    expect(
      await connections.collect(
        fromSha256: 'nope',
        fromEntry: 'X.class',
        toSha256: shas['d.jar']!,
        toEntry: 'com/d/D.class',
        maxHops: 3,
      ),
      isNull,
    );
    expect(await connections.isIndexed(shas['d.jar']!, 'com/d/D.class'), isTrue);
    expect(await connections.nodes([-1]), isEmpty);
  });
}
