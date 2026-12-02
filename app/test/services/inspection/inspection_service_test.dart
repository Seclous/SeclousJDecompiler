import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';
import 'package:seclous_jdecompiler/services/inspection/archive_opener.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_in.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';

import 'inspection_fixtures.dart';

void main() {
  late Directory temp;
  late InspectionFixtures fixtures;
  late WorkspaceStoreService store;
  late InspectionService service;

  String sha(List<int> bytes) => crypto.sha256.convert(bytes).toString();

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('inspection_service_test_');
    fixtures = InspectionFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    service = InspectionService(store);
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir]);
    expect(await ScanService(store).scan(onProgress: (_) {}), isTrue);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('lists every location with GAV, flags, findings and duplicates', () async {
    final rows = await service.listArchives();

    expect(rows.map((r) => p.basename(r.path.split('!/').last)), [
      'app.ear',
      'web.war',
      'billing-core-3.4.1.jar',
      'broken.jar',
      'copy-of-core.jar',
      'fat.jar',
    ]);
    final ear = rows[0];
    final war = rows[1];
    final core = rows[2];
    expect((ear.depth, ear.parentLocationId, ear.kind, ear.findingCount), (0, null, 'ear', 1)); // zip slip
    expect((war.depth, war.parentLocationId, war.kind), (1, ear.locationId, 'war'));
    expect((core.depth, core.parentLocationId), (2, war.locationId));
    expect(core.coordinates.toString(), 'com.acme:billing-core:3.4.1');
    expect((core.multiRelease, core.signed, core.locationCount, core.extracted), (true, true, 2, false));
    expect((core.classCount, core.minClassMajor, core.maxClassMajor), (3, 61, 65));
    expect(rows[4].sha256, core.sha256);
    expect(rows[3].findingCount, 1); // corrupt
    expect(rows[5].coordinates, isNull); // two unrelated pom.properties
    expect(ear.coordinates, isNull);
  });

  test('loads what the DB knows about an archive', () async {
    final coreSha = sha(fixtures.coreJar);
    final info = await service.loadArchive(coreSha);

    expect((info.kind, info.size, info.classCount), ('jar', fixtures.coreJar.length, 3));
    expect(info.classVersions, {61: 1, 65: 2});
    expect(info.locations.map((l) => l.depth), [0, 2]);
    expect(info.locations.first.path, endsWith('copy-of-core.jar'));
    expect(info.coordinates?.artifactId, 'billing-core');
    expect((info.multiRelease, info.signed), (true, true));
    expect(info.extraction, isNull);
    expect(info.nested, isEmpty);
    expect(info.findings, isEmpty);

    final ear = await service.loadArchive(sha(fixtures.earBytes));
    expect(ear.nested.single.entryName, 'web.war');
    expect(ear.nested.single.kind, 'war');
    expect(ear.findings.single.kind, 'pathTraversal');

    expect(() => service.loadArchive('0' * 64), throwsA(isA<ArchiveChanged>()));
  });

  test('reads entries and metadata of a nested archive that is not extracted', () async {
    final warSha = sha(fixtures.war);
    final content = await service.loadContent(warSha);
    expect(content.entries.map((e) => e.name), ['WEB-INF/classes/Web.class', 'WEB-INF/lib/billing-core-3.4.1.jar']);
    expect(content.entries.every((e) => e.verified == null), isTrue);
    expect(content.manifest, isNull);

    final core = await service.loadContent(sha(fixtures.coreJar));
    expect(core.entries, hasLength(8));
    expect(core.entries[3].isDirectory, isTrue);
    expect(core.entries[7].size, 16);
    expect(core.manifest, InspectionFixtures.manifest);
    expect(core.manifestAttributes['Automatic-Module-Name'], 'com.acme.billing');
    expect(core.pomProperties.single.coordinates.toString(), 'com.acme:billing-core:3.4.1');
    expect(core.pomProperties.single.properties['groupId'], 'com.acme');
  });

  test('reads entry bytes, cut off at maxBytes', () async {
    final coreSha = sha(fixtures.coreJar);
    final text = await service.readEntry(coreSha, 7, 'notes.txt');
    expect(utf8.decode(text.bytes), 'hello inspection');
    expect((text.totalSize, text.truncated), (16, false));

    final cut = await service.readEntry(coreSha, 7, 'notes.txt', maxBytes: 5);
    expect(utf8.decode(cut.bytes), 'hello');
    expect(cut.truncated, isTrue);

    final dir = await service.readEntry(coreSha, 3, 'com/acme/billing/');
    expect((dir.bytes.length, dir.totalSize), (0, 0));

    expect(() => service.readEntry(coreSha, 7, 'other.txt'), throwsA(isA<ArchiveCorrupt>()));
    expect(() => service.readEntry(coreSha, 99, 'notes.txt'), throwsA(isA<ArchiveCorrupt>()));
  });

  test('parses class entries; a broken one is ClassFileCorrupt', () async {
    final coreSha = sha(fixtures.coreJar);
    final c = await service.loadClass(coreSha, 4, 'com/acme/billing/InvoiceService.class');
    expect((c.thisClass, c.sourceFile), ('com/acme/billing/InvoiceService', 'InvoiceService.java'));

    await expectLater(
      service.loadClass(coreSha, 5, 'com/acme/billing/Broken.class'),
      throwsA(
        isA<ClassFileCorrupt>().having((e) => e.entryPath, 'entryPath', endsWith('!/com/acme/billing/Broken.class')),
      ),
    );
  });

  test('after extraction, entries carry their verification and nested archives come from disk', () async {
    expect(await ExtractionService(store).extract(onProgress: (_) {}), isTrue);

    final rows = await service.listArchives();
    expect(
      rows.where((r) => r.path.endsWith('.jar') && !r.path.endsWith('broken.jar')).every((r) => r.extracted),
      isTrue,
    );

    final info = await service.loadArchive(sha(fixtures.coreJar));
    expect(info.extraction?.fileCount, 7);
    expect(info.extraction?.directory, endsWith(sha(fixtures.coreJar)));

    final content = await service.loadContent(sha(fixtures.coreJar));
    expect(content.entries.where((e) => !e.isDirectory).every((e) => e.verified == true), isTrue);
    expect(content.entries[3].verified, isNull);

    // The war is now read from the ear's extracted folder: the input ear is no longer needed.
    await File(fixtures.ear).delete();
    expect((await service.loadContent(sha(fixtures.war))).entries, hasLength(2));
    await expectLater(service.loadContent(sha(fixtures.earBytes)), throwsA(isA<ArchiveChanged>()));
  });

  test('a changed input or a corrupt archive is reported with its path', () async {
    await expectLater(
      service.loadContent(sha([0x50, 0x4b, 0x03, 0x04, ...List.filled(100, 9)])),
      throwsA(isA<ArchiveCorrupt>().having((e) => e.archivePath, 'path', endsWith('broken.jar'))),
    );

    await File(fixtures.ear).writeAsBytes([...fixtures.earBytes, 0]);
    await expectLater(
      service.loadContent(sha(fixtures.earBytes)),
      throwsA(isA<ArchiveChanged>().having((e) => e.archivePath, 'path', endsWith('app.ear'))),
    );
    await expectLater(service.loadContent('0' * 64), throwsA(isA<ArchiveChanged>()));
  });

  test('without an open workspace every call fails', () async {
    await store.close();
    expect(service.listArchives, throwsStateError);
    expect(() => service.loadArchive('x'), throwsStateError);
  });

  group('ArchiveOpener', () {
    test('large nested archives go through a temporary file that is removed afterwards', () {
      final outer = p.join(temp.path, 'outer.zip');
      File(outer).writeAsBytesSync(fixtures.earBytes);
      final tempDir = p.join(temp.path, 'tmp-inspect');
      final opener = ArchiveOpener(tempDirectory: tempDir, memoryLimit: 10);

      final names = opener.read(
        NestedArchiveSourceIn(FileArchiveSourceIn(outer, fixtures.earBytes.length), 'web.war'),
        (reader) => [for (final e in reader.entries) e.name],
      );

      expect(names, hasLength(2));
      expect(Directory(tempDir).listSync(), isEmpty);
    });

    test('a missing nested entry is a format error', () {
      final outer = p.join(temp.path, 'outer.zip');
      File(outer).writeAsBytesSync(fixtures.earBytes);
      expect(
        () =>
            const ArchiveOpener(tempDirectory: '')
                .open(NestedArchiveSourceIn(FileArchiveSourceIn(outer, fixtures.earBytes.length), 'nope.jar')),
        throwsA(isA<ZipFormatException>()),
      );
      expect(
        () => const ArchiveOpener(tempDirectory: '').open(FileArchiveSourceIn(p.join(temp.path, 'missing'), 1)),
        throwsA(isA<ArchiveSourceChangedException>()),
      );
      expect(const ArchiveSourceChangedException('x').toString(), contains('x'));
    });
  });
}
