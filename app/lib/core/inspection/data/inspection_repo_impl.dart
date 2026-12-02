import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_detail_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/inspection_repo.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/maven_coordinates_entity.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_parser.dart';
import 'package:seclous_jdecompiler/services/inspection/archive_metadata.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_in.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';

final class InspectionRepoImpl implements InspectionRepo {
  final InspectionService _service;

  const InspectionRepoImpl(this._service);

  @override
  Future<List<ArchiveListItemEntity>> loadArchives() => guardExceptions(() async {
    return [
      for (final r in await _service.listArchives())
        ArchiveListItemEntity(
          locationId: r.locationId,
          parentLocationId: r.parentLocationId,
          sha256: r.sha256,
          path: r.path,
          depth: r.depth,
          kind: r.kind,
          size: r.size,
          entryCount: r.entryCount,
          classCount: r.classCount,
          minClassMajor: r.minClassMajor,
          maxClassMajor: r.maxClassMajor,
          coordinates: _coordinates(r.coordinates),
          multiRelease: r.multiRelease,
          signed: r.signed,
          locationCount: r.locationCount,
          findingCount: r.findingCount,
          extracted: r.extracted,
        ),
    ];
  });

  @override
  Future<ArchiveDetailEntity> loadArchive(String sha256) => guardExceptions(() async {
    final a = await _service.loadArchive(sha256);
    return ArchiveDetailEntity(
      sha256: a.sha256,
      kind: a.kind,
      size: a.size,
      entryCount: a.entryCount,
      classCount: a.classCount,
      classVersions: Map.unmodifiable(a.classVersions),
      coordinates: _coordinates(a.coordinates),
      multiRelease: a.multiRelease,
      signed: a.signed,
      locations: [for (final l in a.locations) ArchiveLocationEntity(id: l.id, path: l.path, depth: l.depth)],
      nested: [
        for (final n in a.nested)
          NestedArchiveEntity(
            sha256: n.sha256,
            path: n.path,
            entryName: n.entryName,
            kind: n.kind,
            classCount: n.classCount,
          ),
      ],
      findings: [
        for (final f in a.findings)
          FindingEntity(
            problem: ScanRepoImpl.problemOf(f.kind, f.path),
            path: f.path,
            detail: f.detail,
            createdAt: f.createdAt,
          ),
      ],
      extraction: switch (a.extraction) {
        null => null,
        final e => ArchiveExtractionEntity(
          directory: e.directory,
          extractedAt: e.extractedAt,
          fileCount: e.fileCount,
          byteCount: e.byteCount,
          problemCount: e.problemCount,
        ),
      },
    );
  });

  @override
  Future<ArchiveContentEntity> loadContent(String sha256) => guardExceptions(() async {
    final c = await _service.loadContent(sha256);
    return ArchiveContentEntity(
      entries: [for (final e in c.entries) _entry(e)],
      manifest: c.manifest,
      manifestAttributes: Map.unmodifiable(c.manifestAttributes),
      pomProperties: [
        for (final pom in c.pomProperties)
          PomPropertiesEntity(
            entryName: pom.entryName,
            properties: Map.unmodifiable(pom.properties),
            coordinates: _coordinates(pom.coordinates),
          ),
      ],
    );
  });

  @override
  Future<EntryContentEntity> readEntry(String sha256, ArchiveEntryEntity entry) => guardExceptions(() async {
    final bytes = await _service.readEntry(sha256, entry.index, entry.name);
    return EntryContentEntity(bytes: bytes.bytes, totalSize: bytes.totalSize);
  });

  @override
  Future<ClassInfoEntity> loadClass(String sha256, ArchiveEntryEntity entry) => guardExceptions(() async {
    final c = await _service.loadClass(sha256, entry.index, entry.name);
    return ClassInfoEntity(
      major: c.major,
      minor: c.minor,
      accessFlags: c.accessFlags,
      internalName: c.thisClass,
      superName: c.superClass,
      interfaces: c.interfaces,
      fields: [for (final f in c.fields) _member(f)],
      methods: [for (final m in c.methods) _member(m)],
      sourceFile: c.sourceFile,
      signature: c.signature,
      attributes: c.attributes,
      constantPoolCount: c.constantPoolCount,
      size: entry.size,
    );
  });

  static ArchiveEntryEntity _entry(ArchiveEntryIn e) => ArchiveEntryEntity(
    index: e.index,
    name: e.name,
    isDirectory: e.isDirectory,
    size: e.size,
    compressedSize: e.compressedSize,
    crc32: e.crc32,
    method: e.method,
    encrypted: e.encrypted,
    verified: e.verified,
  );

  static MemberEntity _member(MemberIn m) => MemberEntity(
    accessFlags: m.accessFlags,
    name: m.name,
    descriptor: m.descriptor,
    signature: m.signature,
    attributes: m.attributes,
    codeAttributes: m.codeAttributes,
  );

  static MavenCoordinatesEntity? _coordinates(MavenCoordinatesIn? c) =>
      c == null ? null : MavenCoordinatesEntity(groupId: c.groupId, artifactId: c.artifactId, version: c.version);
}

final inspectionRepoProvider = Provider<InspectionRepo>(
  (Ref ref) => InspectionRepoImpl(ref.watch(inspectionServiceProvider)),
);
