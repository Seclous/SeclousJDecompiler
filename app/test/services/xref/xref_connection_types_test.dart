import 'dart:convert';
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

/// Connection types (F12.2, F12.5–F12.7) over a real index:
///
/// * `api.jar`: interface `Service`; `Caller` has a field of type `Service`.
/// * `impl.jar`: `ServiceImpl implements Service` and calls `Repo.save()`; `Repo` has a `List<Entity>` field
///   (generic only); `Entity` is annotated `@Table`; `Loader` has the string `"com.impl.Plugin"` (reflection);
///   `META-INF/services/com.api.Service` lists `Plugin`; `beans.xml` wires `Loader` → `Repo`.
/// * `many.jar`: `Base` with 201 subclasses `Sub0`…`Sub200`; `User` has a field of type `Base`.
void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late XrefRepoImpl repo;
  late XrefService service;
  final shas = <String, String>{};

  ZipTestEntry cls(
    String name, {
    String superName = 'java/lang/Object',
    List<String> interfaces = const [],
    List<TestMember> fields = const [],
    List<TestRef> refs = const [],
    List<TestAnnotation> annotations = const [],
    List<String> strings = const [],
  }) => ZipTestEntry(
    '$name.class',
    buildClassFile(
      name: name,
      superName: superName,
      interfaces: interfaces,
      fields: fields,
      refs: refs,
      annotations: annotations,
      strings: strings,
    ),
  );

  ZipTestEntry text(String name, String content) => ZipTestEntry(name, utf8.encode(content));

  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('xref_connection_types_test_');
    final inputs = await Directory(p.join(temp.path, 'inputs')).create();
    final jars = {
      'api.jar': [
        cls('com/api/Service'),
        cls('com/api/Caller', fields: const [TestMember(0x0002, 's', 'Lcom/api/Service;')]),
      ],
      'impl.jar': [
        cls(
          'com/impl/ServiceImpl',
          interfaces: ['com/api/Service'],
          refs: const [TestRef(TestRefKind.method, 'com/impl/Repo', 'save', '()V')],
        ),
        cls(
          'com/impl/Repo',
          fields: const [
            TestMember(0x0002, 'all', 'Ljava/util/List;', signature: 'Ljava/util/List<Lcom/impl/Entity;>;'),
          ],
        ),
        cls('com/impl/Entity', annotations: const [TestAnnotation('Lcom/impl/Table;')]),
        cls('com/impl/Table'),
        cls('com/impl/Loader', strings: ['com.impl.Plugin']),
        cls('com/impl/Plugin'),
        text('META-INF/services/com.api.Service', '# plugins\ncom.impl.Plugin\n'),
        text(
          'beans.xml',
          '<beans xmlns="http://www.springframework.org/schema/beans">\n'
              '  <bean id="loader" class="com.impl.Loader">\n'
              '    <property name="repo" ref="repo"/>\n'
              '  </bean>\n'
              '  <bean id="repo" class="com.impl.Repo"/>\n'
              '</beans>\n',
        ),
      ],
      'many.jar': [
        cls('com/many/Base'),
        cls('com/many/User', fields: const [TestMember(0x0002, 'b', 'Lcom/many/Base;')]),
        for (var i = 0; i <= XrefConnections.dispatchLimit; i++) cls('com/many/Sub$i', superName: 'com/many/Base'),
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
    service = XrefService(store);
    expect(await service.index(onProgress: (_) {}), isTrue);
    repo = XrefRepoImpl(service, XrefConnections(store));
  });

  tearDownAll(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  ConnectionClassRef ref(String jar, String className) =>
      ConnectionClassRef(sha256: shas[jar]!, archivePath: '/$jar', entryName: '$className.class');

  Future<ConnectionResultEntity> find(
    String fromJar,
    String from,
    String toJar,
    String to, {
    Set<ConnectionType> types = ConnectionType.defaults,
    int maxHops = 6,
  }) => repo.findConnections(
    ConnectionQuery(from: ref(fromJar, from), to: ref(toJar, to), types: types, maxHops: maxHops),
  );

  List<String> names(ConnectionResultEntity result) => [
    for (final path in result.paths) path.map((i) => result.classes[i].simpleName).join(' > '),
  ];

  /// Types of every hop of the first chain.
  List<Set<ConnectionType>> hops(ConnectionResultEntity result) {
    final path = result.paths.first;
    return [for (var i = 0; i + 1 < path.length; i++) result.typesOf(path[i], path[i + 1])];
  }

  test('dispatch is on by default: a supertype links to its implementations; off, the chain is gone', () async {
    expect(ConnectionType.defaults, contains(ConnectionType.dispatch));
    final off = await find(
      'api.jar',
      'com/api/Caller',
      'impl.jar',
      'com/impl/Table',
      types: ConnectionType.defaults.difference({ConnectionType.dispatch}),
    );
    expect(off.paths, isEmpty);

    final on = await find('api.jar', 'com/api/Caller', 'impl.jar', 'com/impl/Table');
    expect(names(on), ['Caller > Service > ServiceImpl > Repo > Entity > Table']);
    expect(hops(on), [
      {ConnectionType.typeUse},
      {ConnectionType.dispatch},
      {ConnectionType.method},
      {ConnectionType.generic},
      {ConnectionType.annotation},
    ]);
    expect(on.skippedDispatch, isEmpty);
  });

  test('both directions: an implementation and a user of its interface are connected whichever is class A', () async {
    // Class A = the implementation, class B = the class using the interface (the user's report).
    final search = await FindConnectionsUseCase(repo)
        .call(ConnectionQuery(from: ref('impl.jar', 'com/impl/ServiceImpl'), to: ref('api.jar', 'com/api/Caller')));
    expect(search.problem, isNull);
    expect(search.forward.paths, isEmpty); // ServiceImpl reaches only Service, which doesn't reference Caller.
    expect(names(search.backward), ['Caller > Service > ServiceImpl']);
    expect(hops(search.backward), [
      {ConnectionType.typeUse},
      {ConnectionType.dispatch},
    ]);
  });

  test('red-flagged classes are stored per workspace; malformed data counts as none', () async {
    expect(await repo.flaggedClasses(), isEmpty);
    final flags = [ref('impl.jar', 'com/impl/ServiceImpl'), ref('api.jar', 'com/api/Caller')];
    await repo.saveFlaggedClasses(flags);
    final loaded = await repo.flaggedClasses();
    expect(loaded, flags);
    expect(loaded.first.archivePath, '/impl.jar');
    await store.database!.customStatement(
      "INSERT OR REPLACE INTO workspace_meta (key, value) VALUES ('connectionFlags', '{not json')",
    );
    expect(await repo.flaggedClasses(), isEmpty);
    await store.database!.customStatement(
      "INSERT OR REPLACE INTO workspace_meta (key, value) VALUES ('connectionFlags', '[1, {\"sha256\": 2}]')",
    );
    expect(await repo.flaggedClasses(), isEmpty);
  });

  test('the filter limits the types a chain may use', () async {
    final all = {...ConnectionType.defaults, ConnectionType.dispatch};
    final noGeneric = await find(
      'api.jar',
      'com/api/Caller',
      'impl.jar',
      'com/impl/Table',
      types: all.difference({ConnectionType.generic}),
    );
    expect(noGeneric.paths, isEmpty);
    final inheritance = await find(
      'impl.jar',
      'com/impl/ServiceImpl',
      'api.jar',
      'com/api/Service',
      types: {ConnectionType.inheritance},
    );
    expect(names(inheritance), ['ServiceImpl > Service']);
    expect(hops(inheritance), [
      {ConnectionType.inheritance},
    ]);
    final none = await find('impl.jar', 'com/impl/ServiceImpl', 'api.jar', 'com/api/Service', types: const {});
    expect(none.paths, isEmpty);
  });

  test('reflection strings and configuration files link classes', () async {
    final reflection = await find('impl.jar', 'com/impl/Loader', 'impl.jar', 'com/impl/Plugin');
    expect(names(reflection), ['Loader > Plugin']);
    expect(hops(reflection), [
      {ConnectionType.reflection},
    ]);

    final services = await find('api.jar', 'com/api/Service', 'impl.jar', 'com/impl/Plugin');
    expect(names(services), ['Service > Plugin']);
    expect(hops(services), [
      {ConnectionType.configuration},
    ]);

    final spring = await find('impl.jar', 'com/impl/Loader', 'impl.jar', 'com/impl/Repo');
    expect(names(spring), ['Loader > Repo']);
    expect(hops(spring), [
      {ConnectionType.configuration},
    ]);
    final sites = await repo.configLinkSites(
      spring.classes[spring.paths.first.first],
      spring.classes[spring.paths.first.last],
    );
    expect([for (final s in sites) (s.sha256, s.entryName, s.line)], [(shas['impl.jar'], 'beans.xml', 3)]);
    expect(sites.single.archivePath, endsWith('impl.jar'));

    // Without the configuration type, the same search finds nothing.
    final noConfig = await find(
      'impl.jar',
      'com/impl/Loader',
      'impl.jar',
      'com/impl/Repo',
      types: ConnectionType.defaults.difference({ConnectionType.configuration}),
    );
    expect(noConfig.paths, isEmpty);
  });

  test('a supertype with more subtypes than the limit gets no dispatch hops (both search directions)', () async {
    final types = {...ConnectionType.defaults, ConnectionType.dispatch};
    for (final maxHops in [2, 3]) {
      final result = await find(
        'many.jar',
        'com/many/User',
        'many.jar',
        'com/many/Sub7',
        types: types,
        maxHops: maxHops,
      );
      expect(result.paths, isEmpty, reason: '$maxHops');
      expect([for (final c in result.skippedDispatch) c.simpleName], ['Base'], reason: '$maxHops');
    }
  });

  test('implicit references stay out of Usages, uses and the archive dependencies', () async {
    expect(await service.usedBy('com/impl/Plugin'), isEmpty);
    expect(await service.usedBy('com/impl/Entity'), isEmpty);
    final uses = await service.uses(shas['impl.jar']!, 'com/impl/Repo.class');
    expect([for (final u in uses) u.className], isNot(contains('com/impl/Entity')));
    expect([for (final u in await service.usedBy('com/impl/Table')) u.className], ['com/impl/Entity']);
    expect(
      [for (final u in await service.usedBy('com/api/Service')) u.className],
      ['com/api/Caller', 'com/impl/ServiceImpl'],
    );
  });

  test('the domain and the service agree on the dispatch limit; types map to bits and back', () {
    expect(ConnectionQuery.dispatchLimit, XrefConnections.dispatchLimit);
    expect(XrefRepoImpl.bitsOf(ConnectionType.values.toSet()), ConnectionLinkIn.all);
    for (final type in ConnectionType.values) {
      expect(XrefRepoImpl.typesOf(XrefRepoImpl.bitsOf({type})), {type});
    }
  });

  test('the index summary counts explicit references only', () async {
    final summary = await service.loadSummary();
    expect(summary.refCount, greaterThan(0));
    final implicit = await store.database!
        .customSelect('SELECT COUNT(*) AS n FROM xref_refs WHERE kind = ${XrefService.kindImplicitType}')
        .getSingle();
    expect(implicit.read<int>('n'), greaterThanOrEqualTo(2)); // Entity (generic) and Plugin (reflection) at least
  });
}
