import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';

import 'package:seclous_jdecompiler/services/workspace/finding_kind_in.dart';

/// An archive location in the plan of an index run: a file on disk (root, [filePath]) or entry
/// [entryName] of its parent node. [index] marks the archives to index; the other nodes are only
/// opened to reach nested archives below them.
final class IndexNodeIn {
  final String sha256;

  /// Display path (`/in/app.ear!/lib/core.jar`).
  final String displayPath;
  final String? filePath;
  final String? entryName;

  /// Size recorded by the scan; a root file of another size changed since.
  final int size;
  final bool index;
  final List<IndexNodeIn> children;

  const IndexNodeIn({
    required this.sha256,
    required this.displayPath,
    required this.size,
    required this.index,
    this.filePath,
    this.entryName,
    this.children = const [],
  });

  /// Number of nodes to index in this subtree.
  int get indexCount => (index ? 1 : 0) + children.fold(0, (sum, c) => sum + c.indexCount);
}

/// A per-item problem found while indexing.
final class IndexFindingIn {
  final FindingKindIn kind;
  final String path;
  final String? detail;

  const IndexFindingIn({required this.kind, required this.path, this.detail});
}

/// The index data of one archive, sent as soon as it is read. The rows are JSON arrays (built in the
/// indexing isolate, inserted by SQLite's `json_each`), with names interned per archive:
///
/// * [namesJson]: `[[name, platform 0/1], …]`; the position is the local name index.
/// * [classesJson]: `[[entryName, nameIndex, accessFlags, major], …]`; the position is the local class index.
/// * [refsJson]: `[[classIndex, kind 0/1/2, ownerIndex, nameIndex or -1, descriptorIndex or -1, useCount], …]`.
/// How a class names a class it references (`xref_refs.flags` of class references, F12); bits.
abstract final class RefFlagsIn {
  static const inheritance = 1;
  static const annotation = 2;
  static const typeUse = 4;
  static const generic = 8;
  static const reflection = 16;
}

/// Kinds stored in `xref_refs.kind`.
abstract final class RefKindIn {
  static const type = 0;
  static const field = 1;
  static const method = 2;

  /// A class named only implicitly (generic signature, reflection string): connections only (F12).
  static const implicitType = 3;
}

final class IndexedArchiveIn {
  final String sha256;

  /// `false` if the archive could not be read because it changed since the scan; only its [findings]
  /// are stored then and it is tried again by the next run.
  final bool indexed;
  final int classCount;
  final int refCount;
  final String namesJson;
  final String classesJson;
  final String refsJson;

  /// Configuration-file links (F12.6): `[[entryName, line, fromName, toName], …]`, names as indexes into [namesJson].
  final String configLinksJson;

  /// Search index rows (F7), see `SearchDataBuilder`: `[[kind, name, path, detail], …]`.
  final String searchNamesJson;

  /// Searchable texts (F7), see `SearchDataBuilder`: `[[entryName, kind, groupEntry, content], …]`.
  final String searchDocsJson;
  final List<IndexFindingIn> findings;

  const IndexedArchiveIn({
    required this.sha256,
    required this.indexed,
    this.classCount = 0,
    this.refCount = 0,
    this.namesJson = '[]',
    this.classesJson = '[]',
    this.refsJson = '[]',
    this.configLinksJson = '[]',
    this.searchNamesJson = '[]',
    this.searchDocsJson = '[]',
    this.findings = const [],
  });
}

/// Progress of a running index job.
final class IndexProgressIn {
  final int archivesDone;
  final int archivesTotal;
  final int classesIndexed;
  final String? currentPath;

  const IndexProgressIn({
    required this.archivesDone,
    required this.archivesTotal,
    required this.classesIndexed,
    this.currentPath,
  });
}

/// Aggregates of the stored index.
final class XrefSummaryIn {
  final int uniqueArchiveCount;
  final int indexedArchiveCount;
  final int classCount;
  final int refCount;
  final int dependencyCount;

  /// Distinct unresolved classes.
  final int unresolvedCount;
  final DateTime? indexedAt;

  const XrefSummaryIn({
    required this.uniqueArchiveCount,
    required this.indexedArchiveCount,
    required this.classCount,
    required this.refCount,
    required this.dependencyCount,
    required this.unresolvedCount,
    required this.indexedAt,
  });
}

/// A class that references the queried class or member.
final class ClassUsageIn {
  final String archiveSha256;

  /// Display path of the archive's shallowest location.
  final String archivePath;
  final String entryName;

  /// Internal name.
  final String className;

  /// How often the class uses a member target (1 for a class target).
  final int useCount;

  const ClassUsageIn({
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
    required this.className,
    this.useCount = 1,
  });
}

/// A class a class references, with where it is defined.
final class ClassDependencyIn {
  /// Internal name.
  final String className;

  /// References to the class and its members.
  final int refCount;
  final bool platform;

  /// An archive defining the class (the referencing archive itself if it does), `null` if none.
  final String? archiveSha256;
  final String? archivePath;
  final String? entryName;

  const ClassDependencyIn({
    required this.className,
    required this.refCount,
    required this.platform,
    this.archiveSha256,
    this.archivePath,
    this.entryName,
  });
}

/// An indexed archive of the current inventory.
final class ArchiveNodeIn {
  final String sha256;
  final String path;
  final String kind;
  final int classCount;

  /// Distinct classes it references that are unresolved.
  final int unresolvedCount;

  const ArchiveNodeIn({
    required this.sha256,
    required this.path,
    required this.kind,
    required this.classCount,
    required this.unresolvedCount,
  });
}

/// [fromSha256] references [classCount] classes defined in [toSha256], [refCount] times.
final class ArchiveEdgeIn {
  final String fromSha256;
  final String toSha256;
  final int refCount;
  final int classCount;

  const ArchiveEdgeIn({
    required this.fromSha256,
    required this.toSha256,
    required this.refCount,
    required this.classCount,
  });
}

final class DependencyGraphIn {
  final List<ArchiveNodeIn> nodes;
  final List<ArchiveEdgeIn> edges;

  const DependencyGraphIn({required this.nodes, required this.edges});
}

/// A class referenced but not found (F6.4).
final class UnresolvedClassIn {
  /// Internal name.
  final String className;
  final int refCount;

  /// Referencing archives.
  final int archiveCount;

  const UnresolvedClassIn({required this.className, required this.refCount, required this.archiveCount});
}

/// A field or method a class references, with an archive defining its owner.
final class MemberReferenceIn {
  /// Internal name of the owner the reference was compiled against.
  final String ownerClass;
  final MemberRefKindIn kind;
  final String name;
  final String descriptor;
  final String archiveSha256;
  final String archivePath;
  final String entryName;

  const MemberReferenceIn({
    required this.ownerClass,
    required this.kind,
    required this.name,
    required this.descriptor,
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
  });
}

/// A red-flagged class of the connection finder (F12.8), stored in `workspace_meta`.
final class FlaggedClassIn {
  final String sha256;
  final String archivePath;
  final String entryName;

  const FlaggedClassIn({required this.sha256, required this.archivePath, required this.entryName});
}
