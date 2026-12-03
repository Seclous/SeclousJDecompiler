import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_repo.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';
import 'package:seclous_jdecompiler/services/xref/xref_service.dart';

final class XrefRepoImpl implements XrefRepo {
  final XrefService _service;

  const XrefRepoImpl(this._service);

  @override
  Future<bool> index({required void Function(XrefProgressEntity progress) onProgress, Future<void>? cancel}) =>
      guardExceptions(
        () => _service.index(
          cancel: cancel,
          onProgress: (p) => onProgress(
            XrefProgressEntity(
              archivesDone: p.archivesDone,
              archivesTotal: p.archivesTotal,
              classesIndexed: p.classesIndexed,
              currentPath: p.currentPath,
            ),
          ),
        ),
      );

  @override
  Future<XrefSummaryEntity> loadSummary() => guardExceptions(() async {
    final s = await _service.loadSummary();
    return XrefSummaryEntity(
      uniqueArchiveCount: s.uniqueArchiveCount,
      indexedArchiveCount: s.indexedArchiveCount,
      classCount: s.classCount,
      refCount: s.refCount,
      dependencyCount: s.dependencyCount,
      unresolvedCount: s.unresolvedCount,
      indexedAt: s.indexedAt,
    );
  });

  @override
  Future<List<ClassUsageEntity>> usedBy(XrefTarget target) => guardExceptions(() async {
    final rows = await _service.usedBy(
      target.className,
      memberKind: switch (target.memberKind) {
        XrefMemberKind.field => MemberRefKindIn.field,
        XrefMemberKind.method => MemberRefKindIn.method,
        null => null,
      },
      memberName: target.memberName,
      memberDescriptor: target.memberDescriptor,
    );
    return [
      for (final r in rows)
        ClassUsageEntity(
          archiveSha256: r.archiveSha256,
          archivePath: r.archivePath,
          entryName: r.entryName,
          className: r.className,
          useCount: r.useCount,
        ),
    ];
  });

  @override
  Future<List<ClassDependencyEntity>> uses(String sha256, String entryName, {bool withNested = false}) =>
      guardExceptions(() async {
        final rows = await _service.uses(sha256, entryName, withNested: withNested);
        return [
          for (final r in rows)
            ClassDependencyEntity(
              className: r.className,
              refCount: r.refCount,
              resolution: r.archiveSha256 != null
                  ? ClassResolution.archive
                  : r.platform
                  ? ClassResolution.platform
                  : ClassResolution.unresolved,
              archiveSha256: r.archiveSha256,
              archivePath: r.archivePath,
              entryName: r.entryName,
            ),
        ];
      });

  @override
  Future<List<MemberReferenceEntity>> memberReferences(String sha256, String entryName) => guardExceptions(() async {
    final rows = await _service.memberReferences(sha256, entryName);
    return [
      for (final r in rows)
        MemberReferenceEntity(
          ownerClass: r.ownerClass,
          kind: r.kind == MemberRefKindIn.field ? XrefMemberKind.field : XrefMemberKind.method,
          name: r.name,
          descriptor: r.descriptor,
          archiveSha256: r.archiveSha256,
          archivePath: r.archivePath,
          entryName: r.entryName,
        ),
    ];
  });

  @override
  Future<bool> isIndexed(String sha256) => guardExceptions(() => _service.isIndexed(sha256));

  @override
  Future<DependencyGraph> loadGraph() => guardExceptions(() async {
    final graph = await _service.loadGraph();
    return DependencyGraph(
      nodes: [
        for (final n in graph.nodes)
          ArchiveNodeEntity(
            sha256: n.sha256,
            path: n.path,
            kind: n.kind,
            classCount: n.classCount,
            unresolvedCount: n.unresolvedCount,
          ),
      ],
      edges: [
        for (final e in graph.edges)
          DependencyEdgeEntity(
            fromSha256: e.fromSha256,
            toSha256: e.toSha256,
            refCount: e.refCount,
            classCount: e.classCount,
          ),
      ],
    );
  });

  @override
  Future<List<UnresolvedClassEntity>> loadUnresolved({String? sha256}) => guardExceptions(() async {
    final rows = await _service.loadUnresolved(sha256: sha256);
    return [
      for (final r in rows)
        UnresolvedClassEntity(className: r.className, refCount: r.refCount, archiveCount: r.archiveCount),
    ];
  });
}

final xrefRepoProvider = Provider<XrefRepo>((Ref ref) => XrefRepoImpl(ref.watch(xrefServiceProvider)));
