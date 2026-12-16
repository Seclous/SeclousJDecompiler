import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_detail_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_query.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_outline.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/inspection_usecases.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/maven_coordinates_entity.dart';

import '../../../helpers/fake_inspection_repo.dart';

ArchiveEntryEntity _e(int index, String name, {bool dir = false, bool? verified}) =>
    ArchiveEntryEntity(index: index, name: name, isDirectory: dir, size: index * 10, verified: verified);

void main() {
  group('ArchiveEntryEntity', () {
    test('derives names, kind and release', () {
      final cls = _e(0, 'META-INF/versions/21/com/acme/Foo\$Inner.class');
      expect((cls.isClass, cls.release, cls.className), (true, 21, r'com.acme.Foo$Inner'));
      expect((cls.packageName, cls.simpleClassName, cls.baseName), ('com.acme', r'Foo$Inner', r'Foo$Inner.class'));
      expect(_e(1, 'Top.class').packageName, '');
      expect(_e(2, 'META-INF/', dir: true).baseName, 'META-INF');
      expect(_e(3, 'lib/core.JAR').looksLikeArchive, isTrue);
      expect(_e(4, 'lib/readme').looksLikeArchive, isFalse);
      expect(_e(5, 'lib.jar/', dir: true).looksLikeArchive, isFalse);
      expect(_e(6, 'a.txt'), _e(6, 'a.txt'));
      expect(_e(6, 'a.txt').hashCode, _e(6, 'a.txt').hashCode);
      expect(_e(6, 'a.txt') == _e(6, 'a.txt', verified: true), isFalse);
    });
  });

  group('ArchiveContentEntity', () {
    final content = ArchiveContentEntity(
      entries: [
        _e(0, 'META-INF/', dir: true),
        _e(1, 'META-INF/MANIFEST.MF', verified: true),
        _e(2, 'META-INF/CERT.SF', verified: false),
        _e(3, 'com/acme/A.class'),
        _e(4, 'com/acme/B.class'),
        _e(5, 'org/x/C.class'),
        _e(6, 'META-INF/versions/17/com/acme/A.class'),
        _e(7, 'META-INF/versions/11/X.class'),
      ],
      manifestAttributes: const {'Automatic-Module-Name': 'com.acme'},
    );

    test('aggregates packages, releases, signatures and verification', () {
      expect(content.classEntries.length, 5);
      expect(content.fileCount, 7);
      expect(content.uncompressedSize, 280);
      expect(content.packages, [('com.acme', 2), ('org.x', 1)]);
      expect(content.releases, [11, 17]);
      expect(content.signatureFiles, ['META-INF/CERT.SF']);
      expect(content.manifestAttribute('automatic-module-name'), 'com.acme');
      expect(content.manifestAttribute('Main-Class'), isNull);
      expect((content.unverifiedCount, content.hasVerification), (1, true));
      expect(const ArchiveContentEntity(entries: []).hasVerification, isFalse);
    });
  });

  group('EntryTree', () {
    final entries = [
      _e(0, 'b/y.txt'),
      _e(1, 'b/z.txt'),
      _e(2, 'a/deep/x.class'),
      _e(3, 'Root.txt'),
      _e(4, 'a/B.txt'),
      _e(5, 'b/', dir: true),
    ];

    test('files: implied directories, folders first, directory entries attached', () {
      final tree = EntryTree.files(entries);
      expect(tree.roots.map((n) => n.label), ['a', 'b', 'Root.txt']);
      final b = tree.roots[1];
      expect(b.entry?.index, 5);
      expect(b.children.map((c) => c.label), ['y.txt', 'z.txt']);
      expect(tree.leafCount, 5);
      expect(EntryTree.files([_e(0, '/')]).roots.single.label, '/');
    });

    test('rows follow the expansion; a filter shows matches with their folders', () {
      final tree = EntryTree.files(entries);
      expect(tree.rows().map((r) => r.node.label), ['a', 'b', 'Root.txt']);
      final expanded = tree.rows(expanded: {'d:a/'});
      expect(expanded.map((r) => (r.node.label, r.depth)), [
        ('a', 0),
        ('deep', 1),
        ('B.txt', 1),
        ('b', 0),
        ('Root.txt', 0),
      ]);
      expect(expanded.first.expanded, isTrue);
      expect(tree.rows(filter: ' X.CLASS ').map((r) => r.node.label), ['a', 'deep', 'x.class']);
    });

    test('classes: grouped by package, multi-release groups after the base', () {
      final tree = EntryTree.classes([
        _e(0, 'com/b/Z.class'),
        _e(1, 'com/b/A.class'),
        _e(2, 'META-INF/versions/21/com/b/A.class'),
        _e(3, 'Top.class'),
        _e(4, 'readme.txt'),
      ]);
      expect(tree.roots.map((n) => (n.label, n.release)), [('', null), ('com.b', null), ('com.b', 21)]);
      expect(tree.roots[1].children.map((c) => c.label), ['A', 'Z']);
      expect(tree.roots[2].key, 'p:21:com.b');
      expect(tree.pathOfKey('p::com.b'), ['p::com.b']);
    });

    test('classes nested: sub-packages before classes, multi-release trees after the base', () {
      final tree = EntryTree.classes([
        _e(0, 'com/b/Z.class'),
        _e(1, 'com/b/A.class'),
        _e(2, 'META-INF/versions/21/com/b/A.class'),
        _e(3, 'Top.class'),
        _e(4, 'readme.txt'),
        _e(5, 'com/Base.class'),
        _e(6, 'com/a/c/Deep.class'),
      ], nested: true);
      expect(tree.roots.map((n) => (n.key, n.label, n.release)), [
        ('p::', '', null),
        ('p::com', 'com', null),
        ('p:21:com', 'com', 21),
      ]);
      expect(tree.roots[0].children.map((c) => c.label), ['Top']);
      final com = tree.roots[1];
      expect(com.children.map((c) => (c.key, c.label)), [('p::com.a', 'a'), ('p::com.b', 'b'), ('e:5', 'Base')]);
      expect(com.children[0].children.single.key, 'p::com.a.c');
      expect(com.children[1].children.map((c) => c.label), ['A', 'Z']);
      expect(com.leafCount, 4);
      expect(tree.roots[2].children.single.key, 'p:21:com.b');
      expect(tree.leafCount, 6);
      expect(tree.folderKeys, {'p::', 'p::com', 'p::com.a', 'p::com.a.c', 'p::com.b', 'p:21:com', 'p:21:com.b'});

      // Only expanded packages show their children.
      expect(tree.rows(expanded: {'p::com'}).map((r) => (r.node.key, r.depth)), [
        ('p::', 0),
        ('p::com', 0),
        ('p::com.a', 1),
        ('p::com.b', 1),
        ('e:5', 1),
        ('p:21:com', 0),
      ]);
      expect(tree.pathOfKey('p::com.a.c'), ['p::com', 'p::com.a', 'p::com.a.c']);
      expect(tree.pathOfKey('p::missing'), isNull);
    });

    test('pathOf: folder keys down to the leaf, null when absent', () {
      final files = EntryTree.files(entries);
      expect(files.pathOf(_e(2, 'a/deep/x.class')), ['d:a/', 'd:a/deep/', 'e:2']);
      expect(files.pathOf(_e(3, 'Root.txt')), ['e:3']);
      expect(files.pathOf(_e(9, 'missing.txt')), isNull);
      final classes = EntryTree.classes([_e(0, 'com/b/Z.class'), _e(1, 'META-INF/versions/21/com/b/Z.class')]);
      expect(classes.pathOf(_e(1, 'META-INF/versions/21/com/b/Z.class')), ['p:21:com.b', 'e:1']);
    });
  });

  group('JavaDescriptors via ClassOutline', () {
    const info = ClassInfoEntity(
      major: 65,
      minor: 0,
      accessFlags: AccessFlags.public | AccessFlags.finalFlag | AccessFlags.superOrSynchronized,
      internalName: 'com/acme/InvoiceService',
      superName: 'com/acme/Base',
      interfaces: ['java/io/Serializable', 'com/acme/Api'],
      fields: [
        MemberEntity(
          accessFlags: AccessFlags.private | AccessFlags.finalFlag,
          name: 'repo',
          descriptor: 'Lcom/acme/Repo;',
        ),
        MemberEntity(accessFlags: AccessFlags.static | AccessFlags.synthetic, name: r'$assertions', descriptor: 'Z'),
      ],
      methods: [
        MemberEntity(
          accessFlags: AccessFlags.public,
          name: '<init>',
          descriptor: '(Lcom/acme/Repo;)V',
          codeAttributes: ['LineNumberTable'],
        ),
        MemberEntity(
          accessFlags: AccessFlags.public | AccessFlags.transientOrVarargs,
          name: 'find',
          descriptor: '(J[Ljava/lang/String;)[[I',
        ),
        MemberEntity(accessFlags: 0, name: 'bad', descriptor: '(Q)V'),
        MemberEntity(accessFlags: AccessFlags.static, name: '<clinit>', descriptor: '()V'),
      ],
      sourceFile: 'InvoiceService.java',
      attributes: ['Deprecated'],
      constantPoolCount: 42,
      size: 900,
    );

    test('render produces a Java-like outline', () {
      expect(ClassOutline.render(info), '''
package com.acme;

public final class InvoiceService extends com.acme.Base implements java.io.Serializable, com.acme.Api {
    private final com.acme.Repo repo;

    public InvoiceService(com.acme.Repo);
    public int[][] find(long, java.lang.String...);
    bad (Q)V;
    static { … }
}''');
    });

    test('member labels are short', () {
      expect(ClassOutline.memberLabel(info.fields.first, isMethod: false, simpleClassName: 'X'), 'repo : Repo');
      expect(ClassOutline.memberLabel(info.methods[1], isMethod: true, simpleClassName: 'X'), 'find(long, String[])');
      expect(ClassOutline.memberLabel(info.methods[0], isMethod: true, simpleClassName: r'Outer$In'), 'In(Repo)');
      expect(ClassOutline.memberLabel(info.methods[2], isMethod: true, simpleClassName: 'X'), 'bad(Q)V');
    });

    test('class facts', () {
      expect(
        (info.name, info.simpleName, info.superClassName),
        ('com.acme.InvoiceService', 'InvoiceService', 'com.acme.Base'),
      );
      expect(info.interfaceNames, ['java.io.Serializable', 'com.acme.Api']);
      expect((info.javaVersion, info.kind, info.isDeprecated), ('21', ClassKind.classType, true));
      expect((info.hasLineNumbers, info.hasLocalVariables, info.usesPreviewFeatures), (true, false, false));
      expect(AccessFlags.classFlagNames(info.accessFlags), ['public', 'final', 'super']);
      expect(info.fields[1].isSynthetic, isTrue);
      expect(info.fields.map((f) => f.visibility), ['-', '~']);
      expect(info.methods[3].isStatic, isTrue);
    });

    ClassInfoEntity kindOf(int flags, {String? superName, String name = 'a/B'}) =>
        ClassInfoEntity(major: 52, minor: 0, accessFlags: flags, internalName: name, superName: superName);

    test('kinds and their headers', () {
      final iface = kindOf(AccessFlags.public | AccessFlags.interface | AccessFlags.abstract);
      expect(iface.kind, ClassKind.interfaceType);
      expect(ClassOutline.render(iface), 'package a;\n\npublic interface B {\n}');

      const annotation = ClassInfoEntity(
        major: 52,
        minor: 0,
        accessFlags: AccessFlags.interface | AccessFlags.annotation,
        internalName: 'B',
        interfaces: ['java/lang/annotation/Annotation'],
      );
      expect(annotation.kind, ClassKind.annotationType);
      expect(ClassOutline.render(annotation), '@interface B {\n}');

      final enumType = kindOf(AccessFlags.enumFlag | AccessFlags.finalFlag, superName: 'java/lang/Enum');
      expect(enumType.kind, ClassKind.enumType);
      expect(ClassOutline.render(enumType), 'package a;\n\nfinal enum B {\n}');

      final record = kindOf(AccessFlags.finalFlag, superName: 'java/lang/Record');
      expect(record.kind, ClassKind.recordType);
      final module = kindOf(AccessFlags.module, name: 'module-info');
      expect(module.kind, ClassKind.module);
      expect(ClassOutline.render(module), 'module module-info {\n}');

      final abstractClass = kindOf(AccessFlags.abstract, superName: 'java/lang/Object');
      expect(ClassOutline.render(abstractClass), 'package a;\n\nabstract class B {\n}');
      expect(kindOf(0).javaVersion, '8');
    });

    test('descriptors in source notation', () {
      const f = MemberEntity(accessFlags: AccessFlags.protected, name: 'x', descriptor: '[[Ljava/lang/String;');
      expect(ClassOutline.field(f), 'protected java.lang.String[][] x');
      const broken = MemberEntity(accessFlags: AccessFlags.public, name: 'y', descriptor: 'L;');
      expect(ClassOutline.field(broken), 'public L; y');
      expect(broken.visibility, '+');
      for (final d in ['V', '()', '(I', '()[V', '()VV', 'I']) {
        expect(ClassOutline.method(MemberEntity(accessFlags: 0, name: 'm', descriptor: d), 'C'), 'm $d');
      }
      expect(
        ClassOutline.method(
          const MemberEntity(
            accessFlags: AccessFlags.protected | AccessFlags.static,
            name: 'm',
            descriptor: '(BCDFSZ)V',
          ),
          'C',
        ),
        'protected static void m(byte, char, double, float, short, boolean)',
      );
    });
  });

  group('EntryContentEntity', () {
    EntryContentEntity of(List<int> bytes, [int? total]) =>
        EntryContentEntity(bytes: Uint8List.fromList(bytes), totalSize: total ?? bytes.length);

    test('detects text, tolerating a cut UTF-8 sequence at the end', () {
      expect(of(utf8.encode('héllo\r\n\tworld')).isText, isTrue);
      expect(of([]).isText, isTrue);
      expect(of([0x41, 0]).isText, isFalse);
      expect(of([0x41, 0x7F]).isText, isFalse);
      expect(of([0xFF, 0xFE]).isText, isFalse);
      final euro = utf8.encode('€'); // 3 bytes
      expect(of([0x41, euro[0], euro[1]], 10).isText, isTrue);
      expect(of([0x41, euro[0], euro[1]]).truncated, isFalse);
      expect(of([0x41], 2).truncated, isTrue);
      expect(of([0x41, 0xC3]).isText, isTrue);
      expect(of([0x41, 0xF0, 0x9F]).isText, isTrue);
      expect(of(utf8.encode('ok')).text, 'ok');
    });
  });

  group('ArchiveListQuery / ArchiveListing', () {
    const gav = MavenCoordinatesEntity(groupId: 'com.acme', artifactId: 'core', version: '1.0');
    const ear = ArchiveListItemEntity(
      locationId: 1,
      sha256: 'aaa',
      path: '/in/app.ear',
      depth: 0,
      kind: 'ear',
      size: 300,
      entryCount: 3,
      classCount: 0,
      findingCount: 2,
    );
    const war = ArchiveListItemEntity(
      locationId: 2,
      parentLocationId: 1,
      sha256: 'bbb',
      path: '/in/app.ear!/web.war',
      depth: 1,
      kind: 'war',
      size: 200,
      entryCount: 5,
      classCount: 3,
      minClassMajor: 52,
      maxClassMajor: 52,
    );
    const core = ArchiveListItemEntity(
      locationId: 3,
      parentLocationId: 2,
      sha256: 'ccc',
      path: '/in/app.ear!/web.war!/WEB-INF/lib/core.jar',
      depth: 2,
      kind: 'jar',
      size: 100,
      entryCount: 9,
      classCount: 7,
      minClassMajor: 61,
      maxClassMajor: 65,
      coordinates: gav,
      multiRelease: true,
      signed: true,
      locationCount: 2,
      extracted: true,
    );
    const coreCopy = ArchiveListItemEntity(
      locationId: 4,
      sha256: 'ccc',
      path: '/in/core-copy.jar',
      depth: 0,
      kind: 'jar',
      size: 100,
      entryCount: 9,
      classCount: 7,
      locationCount: 2,
    );
    const items = [ear, war, core, coreCopy];

    test('item basics', () {
      expect((core.name, core.isDuplicate, core.javaRange), ('core.jar', true, '17–21'));
      expect(ear.javaRange, isNull);
      expect(
        const ArchiveListItemEntity(
          locationId: 9,
          sha256: 'x',
          path: '/',
          depth: 0,
          kind: 'jar',
          size: 0,
          entryCount: 0,
          classCount: 0,
        ).name,
        '/',
      );
    });

    test('matches text, kinds, Java versions and status facets', () {
      expect(const ArchiveListQuery().isEmpty, isTrue);
      expect(const ArchiveListQuery(text: 'CORE').matches(core), isTrue);
      expect(const ArchiveListQuery(text: 'com.acme:core').matches(core), isTrue);
      expect(const ArchiveListQuery(text: 'cc').matches(core), isTrue);
      expect(const ArchiveListQuery(text: 'nothing').matches(core), isFalse);
      expect(const ArchiveListQuery(kinds: {'war'}).matches(core), isFalse);
      expect(const ArchiveListQuery(javaMajors: {65}).matches(core), isTrue);
      expect(const ArchiveListQuery(javaMajors: {null}).matches(ear), isTrue);
      for (final s in ArchiveStatusFilter.values) {
        expect(ArchiveListQuery(status: {s}).matches(core), s != ArchiveStatusFilter.findings, reason: '$s');
      }
      expect(const ArchiveListQuery(status: {ArchiveStatusFilter.findings}).matches(ear), isTrue);
      final copy = const ArchiveListQuery().copyWith(text: 'x', kinds: {'jar'}, javaMajors: {52}, status: {});
      expect(copy.text, 'x');
      expect(copy.kinds, {'jar'});
      expect(copy.javaMajors, {52});
    });

    test('flat: unique archives, sorted by any column', () {
      expect(ArchiveListing.flat(items, const ArchiveListQuery()).map((i) => i.name), [
        'app.ear',
        'core.jar',
        'web.war',
      ]);
      for (final column in ArchiveSortColumn.values) {
        expect(ArchiveListing.flat(items, const ArchiveListQuery(), sort: column), hasLength(3), reason: '$column');
      }
      expect(
        ArchiveListing.flat(items, const ArchiveListQuery(), sort: ArchiveSortColumn.size, ascending: false).first,
        ear,
      );
      expect(ArchiveListing.flat(items, const ArchiveListQuery(), sort: ArchiveSortColumn.gav).last, core);
      expect(ArchiveListing.flat(items, const ArchiveListQuery(), sort: ArchiveSortColumn.java).first, ear);
    });

    test('nested: expansion, and filter shows ancestors', () {
      expect(ArchiveListing.nested(items, const ArchiveListQuery()).map((r) => r.item.locationId), [1, 4]);
      final open = ArchiveListing.nested(items, const ArchiveListQuery(), expanded: ArchiveListing.parents(items));
      expect(open.map((r) => (r.item.locationId, r.depth)), [(1, 0), (2, 1), (3, 2), (4, 0)]);
      expect((open.first.hasChildren, open.first.expanded, open[2].hasChildren), (true, true, false));
      final filtered = ArchiveListing.nested(items, const ArchiveListQuery(text: 'core.jar'));
      expect(filtered.map((r) => r.item.locationId), [1, 2, 3]);
    });

    test('facets count unique archives', () {
      final facets = ArchiveListing.facets(items);
      expect(facets.kinds, {'ear': 1, 'war': 1, 'jar': 1});
      expect(facets.javaMajors, {null: 1, 52: 1, 65: 1});
      expect(facets.status[ArchiveStatusFilter.duplicates], 1);
      expect(facets.status[ArchiveStatusFilter.findings], 1);
    });
  });

  test('ArchiveDetailEntity derives the Java range', () {
    const detail = ArchiveDetailEntity(
      sha256: 's',
      kind: 'jar',
      size: 1,
      entryCount: 1,
      classCount: 3,
      classVersions: {61: 1, 65: 2},
    );
    expect((detail.minClassMajor, detail.maxClassMajor, detail.javaRange), (61, 65, '17–21'));
    const empty = ArchiveDetailEntity(sha256: 's', kind: 'jar', size: 1, entryCount: 1, classCount: 0);
    expect((empty.minClassMajor, empty.maxClassMajor, empty.javaRange), (null, null, null));
  });

  test('MavenCoordinatesEntity equality', () {
    const a = MavenCoordinatesEntity(groupId: 'g', artifactId: 'a', version: '1');
    expect(a, const MavenCoordinatesEntity(groupId: 'g', artifactId: 'a', version: '1'));
    expect(a.hashCode, const MavenCoordinatesEntity(groupId: 'g', artifactId: 'a', version: '1').hashCode);
    expect(a == const MavenCoordinatesEntity(groupId: 'g', artifactId: 'a', version: '2'), isFalse);
  });

  test('use cases delegate to the repo', () async {
    final repo = FakeInspectionRepo();
    const entry = FakeInspectionRepo.classEntry;
    expect(await LoadArchivesUseCase(repo).call(), FakeInspectionRepo.archives);
    expect((await LoadArchiveUseCase(repo).call(FakeInspectionRepo.coreSha)).sha256, FakeInspectionRepo.coreSha);
    expect((await LoadArchiveContentUseCase(repo).call(FakeInspectionRepo.coreSha)).entries, isNotEmpty);
    expect((await ReadEntryUseCase(repo).call(FakeInspectionRepo.coreSha, entry)).bytes, isNotEmpty);
    expect((await LoadClassUseCase(repo).call(FakeInspectionRepo.coreSha, entry)).simpleName, 'InvoiceService');
    expect(repo.calls, ['loadArchives', 'loadArchive', 'loadContent', 'readEntry', 'loadClass']);
  });
}
