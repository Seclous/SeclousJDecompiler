import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/scan/archive_scanner.dart';
import 'package:seclous_jdecompiler/services/scan/scan_in.dart';

import '../../helpers/zip_builder.dart';
import 'scan_fixtures.dart';

void main() {
  late Directory temp;
  late ScanFixtures fixtures;
  late String tempDir;
  late List<ScanProgressIn> progress;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('archive_scanner_test_');
    fixtures = ScanFixtures(temp.path);
    await fixtures.create();
    tempDir = p.join(temp.path, 'ws', 'tmp');
    progress = [];
  });

  tearDown(() => temp.delete(recursive: true));

  ArchiveScanner scanner({int maxDepth = 10, int memoryLimit = 1 << 30, bool Function()? isCancelled}) =>
      ArchiveScanner(
        tempDirectory: tempDir,
        onProgress: progress.add,
        isCancelled: isCancelled ?? () => false,
        maxDepth: maxDepth,
        memoryLimit: memoryLimit,
      );

  Future<ScanResultIn> scanAll(ArchiveScanner s) =>
      s.scan([ScanInputIn(id: 1, path: fixtures.inputDir), ScanInputIn(id: 2, path: fixtures.extraJar)]);

  String sep(String path) => path.replaceAll('/', Platform.pathSeparator);

  test('finds archives by magic bytes, recurses into nested ones and dedups by SHA-256', () async {
    final result = await scanAll(scanner());

    final ear = fixtures.ear;
    expect(result.locations.map((l) => l.path).toSet(), {
      ear,
      '$ear!/web.war',
      '$ear!/web.war!/WEB-INF/lib/core.jar',
      '$ear!/lib/core.jar',
      sep('${fixtures.inputDir}/secret.zip'),
      sep('${fixtures.inputDir}/broken.jar'),
      sep('${fixtures.inputDir}/sub/java.base.jmod'),
      sep('${fixtures.inputDir}/sub/renamed.bin'),
      fixtures.extraJar,
    });
    // Parents come before their children.
    for (final (index, l) in result.locations.indexed) {
      if (l.parentIndex != null) expect(l.parentIndex, lessThan(index));
    }

    final byPath = {for (final l in result.locations) l.path: l};
    expect(byPath.keys, containsAll(['$ear!/web.war', '$ear!/web.war!/WEB-INF/lib/core.jar', '$ear!/lib/core.jar']));
    expect(byPath[ear]!.depth, 0);
    expect(byPath['$ear!/web.war']!.depth, 1);
    expect(byPath['$ear!/web.war!/WEB-INF/lib/core.jar']!.depth, 2);
    expect(byPath['$ear!/web.war']!.parentIndex, result.locations.indexOf(byPath[ear]!));
    expect(byPath[fixtures.extraJar]!.inputId, 2);

    // core.jar occurs three times but is one archive.
    final coreSha = sha256.convert(fixtures.coreJar).toString();
    final coreIndex = result.archives.indexWhere((a) => a.sha256 == coreSha);
    expect(result.locations.where((l) => l.archiveIndex == coreIndex), hasLength(3));
    expect(result.archives.where((a) => a.sha256 == coreSha), hasLength(1));

    final core = result.archives[coreIndex];
    expect(core.kind, 'jar');
    expect(core.entryCount, 5);
    expect(core.classVersions, {61: 1, 65: 2});
    expect(core.size, fixtures.coreJar.length);

    final kinds = {
      for (final l in result.locations) p.basename(l.path.split('!/').last): result.archives[l.archiveIndex].kind,
    };
    expect(kinds['app.ear'], 'ear');
    expect(kinds['web.war'], 'war');
    expect(kinds['java.base.jmod'], 'jmod');
    expect(kinds['renamed.bin'], 'zip');

    final jmod = result.archives[byPath[sep('${fixtures.inputDir}/sub/java.base.jmod')]!.archiveIndex];
    expect(jmod.classVersions, {65: 1});

    expect(byPath.keys.where((k) => k.endsWith('notes.txt') || k.endsWith('tiny') || k.endsWith('.class')), isEmpty);
    expect(result.looseClasses.single.path, sep('${fixtures.inputDir}/Loose.class'));
    expect((result.looseClasses.single.major, result.looseClasses.single.minor), (55, 3));
    expect(result.filesScanned, 9);
  });

  test('reports zip slip, corrupt and encrypted archives as findings and continues', () async {
    final result = await scanAll(scanner());

    final findings = {for (final f in result.findings) (f.kind, f.path)};
    expect(findings, {
      (FindingKindIn.pathTraversal, '${fixtures.ear}!/../../etc/passwd'),
      (FindingKindIn.archiveCorrupt, sep('${fixtures.inputDir}/broken.jar')),
      (FindingKindIn.unsupportedArchive, sep('${fixtures.inputDir}/secret.zip')),
    });
    // The readable class next to the encrypted one is still counted.
    final secret = result.locations.firstWhere((l) => l.path.endsWith('secret.zip'));
    expect(result.archives[secret.archiveIndex].classVersions, {52: 1});
  });

  test('stops at the nesting limit with a finding', () async {
    final file = File(p.join(temp.path, 'deep.jar'))..writeAsBytesSync(ScanFixtures.nested(4));

    final result = await scanner(maxDepth: 2).scan([ScanInputIn(id: 1, path: file.path)]);

    expect(result.locations.map((l) => l.depth), [0, 1, 2]);
    final finding = result.findings.single;
    expect(finding.kind, FindingKindIn.nestingTooDeep);
    expect(finding.path, '${file.path}!/level1.jar!/level2.jar!/level3.jar');
  });

  test('scans large nested archives via temporary files and removes them', () async {
    final result = await scanAll(scanner(memoryLimit: 0));

    expect(result.locations, hasLength(9));
    final tempFiles = Directory(tempDir).existsSync() ? Directory(tempDir).listSync() : const <FileSystemEntity>[];
    expect(tempFiles, isEmpty);
  });

  test('detects ZIPs without a leading local header by their end-of-central-directory record', () async {
    final dir = Directory(p.join(temp.path, 'eocd'))..createSync();
    final inner = buildZip([ZipTestEntry('A.class', classBytes(52))], prefix: [0x50, 0x4b, 0x07, 0x08]);
    final outer = buildZip([
      ZipTestEntry('lib/spanned.zip', inner),
      ZipTestEntry('data/spanned.dat', inner), // not named like an archive: not probed
      ZipTestEntry('lib/fake.zip', List.filled(64, 1)),
    ], prefix: '#!/bin/sh\nexec java -jar "\$0"\n'.codeUnits);
    File(p.join(dir.path, 'launcher.jar')).writeAsBytesSync(outer);
    File(p.join(dir.path, 'empty.zip')).writeAsBytesSync(buildZip(const []));
    File(p.join(dir.path, 'random.bin')).writeAsBytesSync(List.filled(4096, 3));

    Future<void> check(ScanResultIn result) async {
      final launcher = p.join(dir.path, 'launcher.jar');
      expect(result.locations.map((l) => l.path).toSet(), {
        launcher,
        '$launcher!/lib/spanned.zip',
        p.join(dir.path, 'empty.zip'),
      });
      final nested = result.locations.firstWhere((l) => l.path.endsWith('spanned.zip'));
      expect(result.archives[nested.archiveIndex].kind, 'zip');
      expect(result.archives[nested.archiveIndex].classVersions, {52: 1});
      expect(result.findings, isEmpty);
    }

    await check(await scanner().scan([ScanInputIn(id: 1, path: dir.path)]));
    await check(await scanner(memoryLimit: 0).scan([ScanInputIn(id: 1, path: dir.path)]));
  });

  test('hasArchiveExtension knows the archive kinds', () {
    expect(ArchiveScanner.hasArchiveExtension('lib/a.ZIP'), isTrue);
    expect(ArchiveScanner.hasArchiveExtension('a.jar'), isTrue);
    expect(ArchiveScanner.hasArchiveExtension('a.dat'), isFalse);
    expect(ArchiveScanner.hasArchiveExtension('zip'), isFalse);
  });

  test('missing inputs become findings', () async {
    final missing = p.join(temp.path, 'gone');
    final result = await scanner().scan([ScanInputIn(id: 1, path: missing)]);
    expect(result.findings.single.kind, FindingKindIn.inputNotFound);
    expect(result.findings.single.path, missing);
  });

  test('reports progress with a final total', () async {
    await scanAll(scanner());
    expect(progress, isNotEmpty);
    final last = progress.last;
    expect((last.discovering, last.filesDone, last.filesTotal, last.archivesFound, last.findings), (false, 9, 9, 9, 3));
  });

  test('throws ScanCancelledException once cancelled', () async {
    var calls = 0;
    final s = scanner(isCancelled: () => ++calls > 3);
    await expectLater(scanAll(s), throwsA(isA<ScanCancelledException>()));
  });

  test('isUnsafeEntryName detects zip-slip names', () {
    for (final name in ['../a', 'a/../../b', r'..\a', '/etc/passwd', r'\x', 'C:/x', 'c:x', 'a/..']) {
      expect(ArchiveScanner.isUnsafeEntryName(name), isTrue, reason: name);
    }
    for (final name in ['a/b.class', '..a/b', 'a..b', 'META-INF/', '.hidden']) {
      expect(ArchiveScanner.isUnsafeEntryName(name), isFalse, reason: name);
    }
  });

  test('kindOf uses the jmod header and known extensions', () {
    expect(ArchiveScanner.kindOf('x/y.JAR'), 'jar');
    expect(ArchiveScanner.kindOf(r'C:\a\b.war'), 'war');
    expect(ArchiveScanner.kindOf('a.bin'), 'zip');
    expect(ArchiveScanner.kindOf('noext'), 'zip');
    expect(ArchiveScanner.kindOf('a.zip', jmodHeader: true), 'jmod');
  });
}
