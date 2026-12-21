import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/search/data/search_repo_impl.dart';
import 'package:seclous_jdecompiler/core/search/domain/file_mask.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_usecases.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/search/search_schema.dart';
import 'package:seclous_jdecompiler/services/search/search_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/xref/xref_service.dart';

import 'search_fixtures.dart';

void main() {
  late Directory temp;
  late SearchFixtures fixtures;
  late WorkspaceStoreService store;
  late SearchService service;
  late SearchRepoImpl repo;

  String sha(List<int> bytes) => sha256.convert(bytes).toString();

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('search_service_test_');
    fixtures = SearchFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir]);
    await ScanService(store).scan(onProgress: (_) {});
    service = SearchService(store, InspectionService(store));
    repo = SearchRepoImpl(service);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  Future<void> index() => XrefService(store).index(onProgress: (_) {});

  Future<List<NameHitEntity>> names(String query, NameSearchTab tab) async =>
      SearchNamesUseCase(repo).call(NameQuery.parse(query), tab, archivePaths: await service.archivePaths());

  Future<TextSearchResultEntity> find(
    String text, {
    SearchScope scope = const AllScope(),
    String mask = '',
    bool regex = false,
    bool wholeWords = false,
    bool matchCase = false,
  }) async => SearchTextUseCase(repo).call(
    TextQuery(text, regex: regex, wholeWords: wholeWords, matchCase: matchCase),
    scope,
    FileMask.parse(mask),
    archivePaths: await service.archivePaths(),
  );

  test(
    'the index job stores file, class and member names; anonymous classes and synthetic members are left out',
    () async {
      await index();
      final db = store.database!;
      final rows = await db
          .customSelect(
            'SELECT kind, name, path, detail FROM search_names WHERE archive_sha256 = ? ORDER BY kind, name',
            variables: [Variable.withString(sha(fixtures.appJar))],
          )
          .get();
      final byKind = <int, List<String>>{};
      for (final r in rows) {
        byKind.putIfAbsent(r.read<int>('kind'), () => []).add(r.read<String>('name'));
      }
      expect(byKind[SearchSchema.nameClass], ['StringUtils', 'StringUtils.Inner']);
      expect(byKind[SearchSchema.nameField], ['DEFAULT_NAME']);
      expect(byKind[SearchSchema.nameMethod], ['trimAll']);
      expect(
        byKind[SearchSchema.nameFile],
        containsAll(['StringUtils.class', r'StringUtils$1.class', 'settings.xml', 'inner.jar']),
      );
    },
  );

  test('Go to File / Search Everywhere: camel humps, wildcards, paths, members, archives', () async {
    await index();

    final classes = await names('StrUt', NameSearchTab.classes);
    expect(classes.map((h) => (h.name, h.detail)), [('StringUtils', 'com.acme'), ('StringUtils.Inner', 'com.acme')]);
    expect(classes.first.entryName, SearchFixtures.stringUtils);

    expect((await names('XmlPa', NameSearchTab.classes)).single.archivePath, endsWith('other.jar'));
    expect((await names('*Inner', NameSearchTab.classes)).map((h) => h.name), ['StringUtils.Inner']);
    expect((await names('settings', NameSearchTab.files)).map((h) => h.entryName), [SearchFixtures.settings]);
    expect((await names('config/set', NameSearchTab.files)).map((h) => h.name), ['settings.xml']);
    expect((await names('readme', NameSearchTab.files)).single.archivePath, endsWith('app.jar!/lib/inner.jar'));

    final members = await names('trimAll', NameSearchTab.members);
    expect(members.map((h) => (h.kind, h.name, h.memberName)), [
      (NameHitKind.method, 'trimAll(String, int)', 'trimAll'),
    ]);
    expect((await names('StringUtils.DEF', NameSearchTab.members)).map((h) => h.name), ['DEFAULT_NAME']);
    expect(await names('XmlParser.DEF', NameSearchTab.members), isEmpty);

    final archives = await names('inner', NameSearchTab.archives);
    expect(archives.map((h) => h.name), ['inner.jar']);

    final all = await names('StringUtils', NameSearchTab.all);
    expect(all.map((h) => h.kind).toSet(), {NameHitKind.classType, NameHitKind.file});
    expect(all.first.kind, NameHitKind.classType);
  });

  test('short queries use a prefix lookup', () async {
    await index();
    expect((await names('Xm', NameSearchTab.classes)).map((h) => h.name), ['XmlParser']);
  });

  test('Find in Files: text files, constants of classes, binaries skipped, file masks', () async {
    await index();

    final result = await find('jdbc:mysql');
    expect(result.files.map((f) => (f.entryName, f.kind)), [
      (SearchFixtures.properties, SearchedTextKind.text),
      (SearchFixtures.stringUtils, SearchedTextKind.constants),
      (SearchFixtures.settings, SearchedTextKind.text),
    ]);
    expect(result.files.last.lines.single.line, 3);
    expect(result.files.last.lines.single.text, '  <url>jdbc:mysql://prod</url>');
    expect(result.constantsOnlyCount, greaterThan(0));
    expect((result.archiveCount, result.indexedCount), (3, 3));

    // ISO-8859-1 properties and escaped line breaks in constants.
    expect((await find('Grüße')).files.single.entryName, SearchFixtures.properties);
    expect((await find(r'multi\nline')).files.single.entryName, SearchFixtures.stringUtils);

    expect((await find('jdbc:mysql', mask: '*.xml')).files.map((f) => f.entryName), [SearchFixtures.settings]);
    expect((await find('jdbc:mysql', mask: '!*.xml, !*.properties')).files.map((f) => f.entryName), [
      SearchFixtures.stringUtils,
    ]);
    expect((await find('jdbc:mysql', mask: '*.java')).files.map((f) => f.entryName), [SearchFixtures.stringUtils]);
  });

  test('Find in Files: wildcard, regex, whole words, match case', () async {
    await index();
    expect((await find('<time*>')).files.single.lines.single.ranges, [(2, 11)]);
    expect((await find(r'time\w+>', regex: true)).files.single.entryName, SearchFixtures.settings);
    expect((await find('secre', wholeWords: true)).files, isEmpty);
    expect((await find('secret', wholeWords: true)).files.length, 2); // inner class constant, nested readme
    expect((await find('hello world', matchCase: true)).files, isEmpty);
    expect((await find('Hello World', matchCase: true)).files.single.entryName, SearchFixtures.stringUtils);
  });

  test('scopes: one archive with or without nested archives, one file', () async {
    await index();
    final app = sha(fixtures.appJar);
    final path = (await service.archivePaths())[app]!;

    final nested = await find(
      'secret',
      scope: ArchiveScope(sha256: app, path: path),
    );
    expect(nested.files.map((f) => f.entryName), [SearchFixtures.inner, 'readme.txt']);
    final flat = await find(
      'secret',
      scope: ArchiveScope(sha256: app, path: path, includeNested: false),
    );
    expect(flat.files.map((f) => f.entryName), [SearchFixtures.inner]);

    final file = await find(
      'mysql',
      scope: FileScope(sha256: app, archivePath: path, entryName: SearchFixtures.settings),
    );
    expect(file.files.single.entryName, SearchFixtures.settings);
    expect(file.readDirectly, isFalse);
  });

  test('a file of an archive that is not indexed is read directly', () async {
    final app = sha(fixtures.appJar);
    final path = (await service.archivePaths())[app]!;
    final text = await find(
      'timeout',
      scope: FileScope(sha256: app, archivePath: path, entryName: SearchFixtures.settings),
    );
    expect(text.readDirectly, isTrue);
    expect(text.files.single.lines.map((l) => l.line), [2]);

    final constants = await find(
      'mysql',
      scope: FileScope(sha256: app, archivePath: path, entryName: SearchFixtures.stringUtils),
    );
    expect(constants.files.single.kind, SearchedTextKind.constants);
    expect(constants.constantsOnlyCount, 1);
    expect(
      await find(
        'mysql',
        scope: FileScope(sha256: app, archivePath: path, entryName: 'blob'),
      ),
      isA<TextSearchResultEntity>(),
    );

    final all = await find('timeout');
    expect(all.files, isEmpty);
    expect((all.archiveCount, all.indexedCount), (3, 0));
  });

  test('a decompiled source replaces the constants of its class and nested classes', () async {
    await index();
    final db = store.database!;
    final app = sha(fixtures.appJar);
    Future<void> decompiled(String? source) => db
        .into(db.decompiledClasses)
        .insertOnConflictUpdate(
          DecompiledClassesCompanion.insert(
            archiveSha256: app,
            entryName: SearchFixtures.stringUtils,
            engine: 'vineflower',
            source: Value(source),
            decompiledAt: DateTime.utc(2026),
          ),
        );

    await decompiled('class StringUtils {\n  String x = "Hello World";\n}\n');
    final hello = await find('Hello World');
    expect(hello.files.map((f) => (f.entryName, f.kind)), [(SearchFixtures.stringUtils, SearchedTextKind.source)]);
    expect(hello.files.single.lines.single.line, 2);
    // The nested class's constants are part of the source now.
    expect((await find('inner secret')).files, isEmpty);

    // Re-decompiled (upsert): the new text is searched.
    await decompiled('class StringUtils { /* changed */ }');
    expect((await find('changed')).files.single.kind, SearchedTextKind.source);
    expect((await find('Hello World')).files, isEmpty);

    // A rebuilt index keeps the decompiled source.
    await db.customStatement('DELETE FROM indexed_archives');
    await index();
    expect((await find('changed')).files.single.kind, SearchedTextKind.source);

    // Dropped from the cache: the constants are back.
    await db.customStatement('DELETE FROM decompiled_classes');
    expect((await find('Hello World')).files.single.kind, SearchedTextKind.constants);
  });

  test('archives that left the inventory leave the search index', () async {
    await index();
    await File(p.join(fixtures.inputDir, 'other.jar')).delete();
    await ScanService(store).scan(onProgress: (_) {});
    await index();
    expect(await names('XmlParser', NameSearchTab.classes), isEmpty);
    final left = await store.database!.customSelect('SELECT COUNT(*) AS n FROM search_names_fts').getSingle();
    final rows = await store.database!.customSelect('SELECT COUNT(*) AS n FROM search_names').getSingle();
    expect(left.read<int>('n'), rows.read<int>('n'));
  });

  test('a v8 workspace gets the search tables, its decompiled sources and a dropped index', () async {
    final db = store.database!;
    await index();
    await db
        .into(db.decompiledClasses)
        .insert(
          DecompiledClassesCompanion.insert(
            archiveSha256: sha(fixtures.appJar),
            entryName: SearchFixtures.stringUtils,
            engine: 'vineflower',
            source: const Value('class StringUtils {}'),
            decompiledAt: DateTime.utc(2026),
          ),
        );
    for (final statement in [
      'DROP TRIGGER decompiled_classes_search_ai',
      'DROP TRIGGER decompiled_classes_search_au',
      'DROP TRIGGER decompiled_classes_search_ad',
      'DROP TABLE search_names',
      'DROP TABLE search_names_fts',
      'DROP TABLE search_docs',
      'DROP TABLE search_docs_fts',
      'DROP TABLE xref_config_links',
      'ALTER TABLE xref_refs DROP COLUMN flags',
      'PRAGMA user_version = 8',
    ]) {
      await db.customStatement(statement);
    }
    final dir = store.currentPath!;
    await store.close();
    await store.open(dir);

    final reopened = store.database!;
    final indexed = await reopened.customSelect('SELECT COUNT(*) AS n FROM indexed_archives').getSingle();
    expect(indexed.read<int>('n'), 0);
    expect(WorkspaceDatabase.currentSchemaVersion, 10);
    final source = await find('StringUtils {}', scope: const AllScope());
    expect(source.files.single.kind, SearchedTextKind.source);
  });

  test('recent searches are stored in the workspace and survive reopening it', () async {
    expect(await repo.searchHistory(), isEmpty);
    final history = await RecordSearchUseCase(repo).call(const [], 'InvoiceService');
    await RecordSearchUseCase(repo).call(history, 'Foo:42');
    expect(await LoadSearchHistoryUseCase(repo).call(), ['Foo:42', 'InvoiceService']);

    await store.close();
    await store.open(p.join(temp.path, 'ws'));
    expect(await repo.searchHistory(), ['Foo:42', 'InvoiceService']);

    await ClearSearchHistoryUseCase(repo).call();
    expect(await repo.searchHistory(), isEmpty);

    // Malformed data counts as no history.
    await store.database!
        .into(store.database!.workspaceMeta)
        .insertOnConflictUpdate(WorkspaceMetaCompanion.insert(key: SearchService.historyKey, value: '{oops'));
    expect(await repo.searchHistory(), isEmpty);
  });
}
