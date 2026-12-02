import 'dart:convert';
import 'dart:typed_data';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_detail_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/inspection_repo.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/maven_coordinates_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';

/// In-memory [InspectionRepo]: `app.ear` → `web.war` → `billing-core-3.4.1.jar`, plus a copy of the
/// jar on disk. Riverpod retries failed providers, so [failWith] stays set until cleared.
final class FakeInspectionRepo implements InspectionRepo {
  static const earSha = 'e0a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f';
  static const warSha = 'aa01b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f';
  static const coreSha = 'c0de0000d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f';

  static const earPath = '/data/app.ear';
  static const warPath = '/data/app.ear!/web.war';
  static const corePath = '/data/app.ear!/web.war!/WEB-INF/lib/billing-core-3.4.1.jar';

  static const gav = MavenCoordinatesEntity(groupId: 'com.acme', artifactId: 'billing-core', version: '3.4.1');

  static const classEntry = ArchiveEntryEntity(
    index: 3,
    name: 'com/acme/billing/InvoiceService.class',
    size: 1834,
    compressedSize: 900,
    crc32: 0x1a2b3c4d,
    verified: true,
  );
  static const textEntry = ArchiveEntryEntity(
    index: 1,
    name: 'META-INF/MANIFEST.MF',
    size: 80,
    compressedSize: 70,
    crc32: 0xdeadbeef,
    method: 0,
  );
  static const binaryEntry = ArchiveEntryEntity(index: 6, name: 'logo.png', size: 40, compressedSize: 40);

  static const manifest = 'Manifest-Version: 1.0\nAutomatic-Module-Name: com.acme.billing\n';

  static final archives = <ArchiveListItemEntity>[
    const ArchiveListItemEntity(
      locationId: 1,
      sha256: earSha,
      path: earPath,
      depth: 0,
      kind: 'ear',
      size: 5000,
      entryCount: 2,
      classCount: 0,
      findingCount: 1,
    ),
    const ArchiveListItemEntity(
      locationId: 2,
      parentLocationId: 1,
      sha256: warSha,
      path: warPath,
      depth: 1,
      kind: 'war',
      size: 4000,
      entryCount: 3,
      classCount: 1,
      minClassMajor: 52,
      maxClassMajor: 52,
    ),
    const ArchiveListItemEntity(
      locationId: 3,
      parentLocationId: 2,
      sha256: coreSha,
      path: corePath,
      depth: 2,
      kind: 'jar',
      size: 3000,
      entryCount: 7,
      classCount: 3,
      minClassMajor: 61,
      maxClassMajor: 65,
      coordinates: gav,
      multiRelease: true,
      signed: true,
      locationCount: 2,
      extracted: true,
    ),
    const ArchiveListItemEntity(
      locationId: 4,
      sha256: coreSha,
      path: '/data/copy-of-core.jar',
      depth: 0,
      kind: 'jar',
      size: 3000,
      entryCount: 7,
      classCount: 3,
      minClassMajor: 61,
      maxClassMajor: 65,
      coordinates: gav,
      multiRelease: true,
      signed: true,
      locationCount: 2,
      extracted: true,
    ),
  ];

  static final details = <String, ArchiveDetailEntity>{
    earSha: ArchiveDetailEntity(
      sha256: earSha,
      kind: 'ear',
      size: 5000,
      entryCount: 2,
      classCount: 0,
      locations: const [ArchiveLocationEntity(id: 1, path: earPath, depth: 0)],
      nested: const [
        NestedArchiveEntity(sha256: warSha, path: warPath, entryName: 'web.war', kind: 'war', classCount: 1),
      ],
      findings: [
        FindingEntity(
          problem: const PathTraversalRejected(entryName: '../evil.txt'),
          path: '$earPath!/../evil.txt',
          createdAt: DateTime(2026, 12, 2, 10),
        ),
      ],
    ),
    warSha: const ArchiveDetailEntity(
      sha256: warSha,
      kind: 'war',
      size: 4000,
      entryCount: 3,
      classCount: 1,
      classVersions: {52: 1},
      locations: [ArchiveLocationEntity(id: 2, path: warPath, depth: 1)],
      nested: [
        NestedArchiveEntity(
          sha256: coreSha,
          path: corePath,
          entryName: 'WEB-INF/lib/billing-core-3.4.1.jar',
          kind: 'jar',
          classCount: 3,
        ),
      ],
    ),
    coreSha: ArchiveDetailEntity(
      sha256: coreSha,
      kind: 'jar',
      size: 3000,
      entryCount: 7,
      classCount: 3,
      classVersions: const {61: 1, 65: 2},
      coordinates: gav,
      multiRelease: true,
      signed: true,
      locations: const [
        ArchiveLocationEntity(id: 4, path: '/data/copy-of-core.jar', depth: 0),
        ArchiveLocationEntity(id: 3, path: corePath, depth: 2),
      ],
      extraction: ArchiveExtractionEntity(
        directory: '/analysis/acme-prod/extracted/$coreSha',
        extractedAt: DateTime(2026, 12, 2, 11),
        fileCount: 6,
        byteCount: 2500,
        problemCount: 1,
      ),
    ),
  };

  static final contents = <String, ArchiveContentEntity>{
    earSha: const ArchiveContentEntity(
      entries: [
        ArchiveEntryEntity(index: 0, name: 'web.war', size: 4000, compressedSize: 4000, method: 0),
        ArchiveEntryEntity(index: 1, name: '../evil.txt', size: 1),
      ],
    ),
    warSha: const ArchiveContentEntity(
      entries: [
        ArchiveEntryEntity(index: 0, name: 'WEB-INF/classes/Web.class', size: 300),
        ArchiveEntryEntity(index: 1, name: 'WEB-INF/lib/billing-core-3.4.1.jar', size: 3000),
        ArchiveEntryEntity(index: 2, name: 'index.html', size: 20),
      ],
    ),
    coreSha: const ArchiveContentEntity(
      entries: [
        ArchiveEntryEntity(index: 0, name: 'META-INF/', isDirectory: true),
        textEntry,
        ArchiveEntryEntity(index: 2, name: 'META-INF/maven/com.acme/billing-core/pom.properties', size: 60),
        classEntry,
        ArchiveEntryEntity(index: 4, name: 'com/acme/billing/Invoice.class', size: 700, verified: false),
        ArchiveEntryEntity(index: 5, name: 'META-INF/versions/21/com/acme/billing/InvoiceService.class', size: 1900),
        binaryEntry,
        ArchiveEntryEntity(index: 7, name: 'META-INF/CERT.SF', size: 30),
      ],
      manifest: manifest,
      manifestAttributes: {'Manifest-Version': '1.0', 'Automatic-Module-Name': 'com.acme.billing'},
      pomProperties: [
        PomPropertiesEntity(
          entryName: 'META-INF/maven/com.acme/billing-core/pom.properties',
          properties: {'groupId': 'com.acme', 'artifactId': 'billing-core', 'version': '3.4.1'},
          coordinates: gav,
        ),
      ],
    ),
  };

  static const classInfo = ClassInfoEntity(
    major: 65,
    minor: 0,
    accessFlags: AccessFlags.public | AccessFlags.superOrSynchronized,
    internalName: 'com/acme/billing/InvoiceService',
    superName: 'java/lang/Object',
    interfaces: ['java/io/Serializable'],
    fields: [
      MemberEntity(
        accessFlags: AccessFlags.private | AccessFlags.finalFlag,
        name: 'repository',
        descriptor: 'Lcom/acme/billing/InvoiceRepository;',
      ),
      MemberEntity(
        accessFlags: AccessFlags.public | AccessFlags.static | AccessFlags.finalFlag,
        name: 'LIMIT',
        descriptor: 'I',
      ),
    ],
    methods: [
      MemberEntity(
        accessFlags: AccessFlags.public,
        name: '<init>',
        descriptor: '(Lcom/acme/billing/InvoiceRepository;)V',
        codeAttributes: ['LineNumberTable', 'LocalVariableTable'],
      ),
      MemberEntity(accessFlags: AccessFlags.public, name: 'finalize', descriptor: '(J)Lcom/acme/billing/Invoice;'),
      MemberEntity(accessFlags: AccessFlags.synthetic, name: r'lambda$0', descriptor: '()V'),
    ],
    sourceFile: 'InvoiceService.java',
    signature: 'Ljava/lang/Object;',
    attributes: ['SourceFile', 'Deprecated'],
    constantPoolCount: 87,
    size: 1834,
  );

  /// Bytes returned by [readEntry]: text for [textEntry], binary for everything else.
  static final binary = Uint8List.fromList([0xCA, 0xFE, 0xBA, 0xBE, 0, 0, 0, 65, ...List.generate(40, (i) => i)]);

  /// When set, every call throws it.
  AppException? failWith;

  /// Bytes size reported for [readEntry] (larger than the bytes → truncated).
  int? readTotalSize;

  final calls = <String>[];

  void _call(String name) {
    calls.add(name);
    final failure = failWith;
    if (failure != null) throw failure;
  }

  @override
  Future<List<ArchiveListItemEntity>> loadArchives() async {
    _call('loadArchives');
    return archives;
  }

  @override
  Future<ArchiveDetailEntity> loadArchive(String sha256) async {
    _call('loadArchive');
    return details[sha256] ?? (throw ArchiveChanged(archivePath: sha256));
  }

  @override
  Future<ArchiveContentEntity> loadContent(String sha256) async {
    _call('loadContent');
    return contents[sha256] ?? (throw ArchiveChanged(archivePath: sha256));
  }

  @override
  Future<EntryContentEntity> readEntry(String sha256, ArchiveEntryEntity entry) async {
    _call('readEntry');
    final bytes = entry.index == textEntry.index ? Uint8List.fromList(utf8.encode(manifest)) : binary;
    return EntryContentEntity(bytes: bytes, totalSize: readTotalSize ?? bytes.length);
  }

  @override
  Future<ClassInfoEntity> loadClass(String sha256, ArchiveEntryEntity entry) async {
    _call('loadClass');
    return classInfo;
  }
}
