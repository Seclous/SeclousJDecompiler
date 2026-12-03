import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';

/// An indexed archive of the current inventory.
final class ArchiveNodeEntity {
  final String sha256;

  /// Display path of its shallowest location.
  final String path;
  final String kind;
  final int classCount;

  /// Distinct unresolved classes it references.
  final int unresolvedCount;

  const ArchiveNodeEntity({
    required this.sha256,
    required this.path,
    required this.kind,
    required this.classCount,
    this.unresolvedCount = 0,
  });

  /// File name of the innermost nesting level (`core.jar`).
  String get name {
    final innermost = path.split('!/').last;
    final segments = innermost.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
    return segments.isEmpty ? innermost : segments.last;
  }
}

/// Archive [fromSha256] references [classCount] classes defined in [toSha256], [refCount] times (F6.3).
final class DependencyEdgeEntity {
  final String fromSha256;
  final String toSha256;
  final int refCount;
  final int classCount;

  const DependencyEdgeEntity({
    required this.fromSha256,
    required this.toSha256,
    required this.refCount,
    required this.classCount,
  });
}

/// A direct neighbour of an archive, with the counts of the edge between them.
final class DependencyLinkEntity {
  final ArchiveNodeEntity node;
  final int refCount;
  final int classCount;

  const DependencyLinkEntity({required this.node, required this.refCount, required this.classCount});
}

/// What an archive depends on and what depends on it.
final class FocusNeighbourhood {
  final ArchiveNodeEntity focus;
  final List<DependencyLinkEntity> dependsOn;
  final List<DependencyLinkEntity> usedBy;

  const FocusNeighbourhood({required this.focus, required this.dependsOn, required this.usedBy});
}

/// The archive dependency graph of the workspace (F6.3).
final class DependencyGraph {
  final List<ArchiveNodeEntity> nodes;
  final List<DependencyEdgeEntity> edges;

  DependencyGraph({required List<ArchiveNodeEntity> nodes, required List<DependencyEdgeEntity> edges})
    : nodes = List.unmodifiable(nodes),
      edges = List.unmodifiable(edges);

  late final Map<String, ArchiveNodeEntity> _bySha = {for (final n in nodes) n.sha256: n};

  bool get isEmpty => nodes.isEmpty;

  ArchiveNodeEntity? node(String sha256) => _bySha[sha256];

  DependencyEdgeEntity? edge(String fromSha256, String toSha256) =>
      edges.where((e) => e.fromSha256 == fromSha256 && e.toSha256 == toSha256).firstOrNull;

  /// Direct dependencies of [sha256] in both directions, most referenced first (ties: by name); `null` if
  /// [sha256] isn't in the graph.
  FocusNeighbourhood? neighbourhood(String sha256) {
    final focus = _bySha[sha256];
    if (focus == null) return null;
    List<DependencyLinkEntity> links(Iterable<(String, DependencyEdgeEntity)> pairs) => [
      for (final (sha, e) in pairs)
        if (_bySha[sha] case final node? when sha != sha256)
          DependencyLinkEntity(node: node, refCount: e.refCount, classCount: e.classCount),
    ]..sort(_byRefsThenName);
    return FocusNeighbourhood(
      focus: focus,
      dependsOn: links([
        for (final e in edges)
          if (e.fromSha256 == sha256) (e.toSha256, e),
      ]),
      usedBy: links([
        for (final e in edges)
          if (e.toSha256 == sha256) (e.fromSha256, e),
      ]),
    );
  }

  static int _byRefsThenName(DependencyLinkEntity a, DependencyLinkEntity b) {
    final byRefs = b.refCount.compareTo(a.refCount);
    return byRefs != 0 ? byRefs : a.node.name.compareTo(b.node.name);
  }
}

/// A class referenced but defined in no scanned archive and not part of the JDK (F6.4).
final class UnresolvedClassEntity {
  /// Internal name.
  final String className;
  final int refCount;

  /// Referencing archives.
  final int archiveCount;

  const UnresolvedClassEntity({required this.className, required this.refCount, required this.archiveCount});

  String get name => JavaDescriptors.className(className);
}
