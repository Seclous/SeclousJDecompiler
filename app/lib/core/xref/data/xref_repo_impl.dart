import 'dart:async';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_repo.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';
import 'package:seclous_jdecompiler/services/xref/xref_connections.dart';
import 'package:seclous_jdecompiler/services/xref/xref_service.dart';

final class XrefRepoImpl implements XrefRepo {
  final XrefService _service;
  final XrefConnections _connections;

  const XrefRepoImpl(this._service, this._connections);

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

  @override
  Future<ConnectionResultEntity> findConnections(ConnectionQuery query, {Future<void>? cancel}) => guardExceptions(
    () async {
      var cancelled = false;
      unawaited(cancel?.then((_) => cancelled = true));
      final collected = await _connections.collect(
        fromSha256: query.from.sha256,
        fromEntry: query.from.entryName,
        toSha256: query.to.sha256,
        toEntry: query.to.entryName,
        maxHops: query.maxHops,
        types: bitsOf(query.types),
        isCancelled: () => cancelled,
      );
      if (collected == null) {
        final fromIndexed = await _connections.isIndexed(query.from.sha256, query.from.entryName);
        return ConnectionResultEntity.problem(
          !fromIndexed ? ConnectionProblem.fromNotIndexed : ConnectionProblem.toNotIndexed,
        );
      }
      if (collected.fromId == collected.toId) return const ConnectionResultEntity.problem(ConnectionProblem.sameClass);
      final listing = await Isolate.run(_listTask(collected, query.maxHops));
      final ids = {for (final path in listing.paths) ...path};
      final nodes = {
        for (final n in await _connections.nodes({...ids, ...collected.skippedDispatch})) n.id: n,
      };
      final paths = [
        for (final path in listing.paths)
          if (path.every(nodes.containsKey)) path,
      ];
      String nameOf(int id) => nodes[id]!.className;
      int compare(List<int> a, List<int> b) {
        if (a.length != b.length) return a.length - b.length;
        for (var i = 0; i < a.length; i++) {
          final c = nameOf(a[i]).compareTo(nameOf(b[i]));
          if (c != 0) return c;
        }
        return 0;
      }

      paths.sort(compare);
      final index = <int, int>{};
      final classes = <ConnectionClassEntity>[];
      for (final path in paths) {
        for (final id in path) {
          index.putIfAbsent(id, () {
            final n = nodes[id]!;
            classes.add(
              ConnectionClassEntity(
                sha256: n.archiveSha256,
                archivePath: n.archivePath,
                entryName: n.entryName,
                className: n.className,
              ),
            );
            return classes.length - 1;
          });
        }
      }
      final links = <(int, int), Set<ConnectionType>>{};
      for (final path in paths) {
        for (var i = 0; i + 1 < path.length; i++) {
          links.putIfAbsent((
            index[path[i]]!,
            index[path[i + 1]]!,
          ), () => typesOf(collected.edges[path[i]]?[path[i + 1]] ?? 0));
        }
      }
      ConnectionClassEntity entityOf(ConnectionNodeIn n) => ConnectionClassEntity(
        sha256: n.archiveSha256,
        archivePath: n.archivePath,
        entryName: n.entryName,
        className: n.className,
      );
      return ConnectionResultEntity(
        classes: classes,
        paths: [
          for (final path in paths) [for (final id in path) index[id]!],
        ],
        links: links,
        skippedDispatch: [
          for (final id in collected.skippedDispatch)
            if (nodes[id] case final n?) entityOf(n),
        ]..sort((a, b) => a.className.compareTo(b.className)),
        truncated: listing.truncated || cancelled,
      );
    },
  );

  @override
  Future<ConnectionMeetingsEntity> findMeetings(ConnectionMeetingQuery meetingQuery, {Future<void>? cancel}) =>
      guardExceptions(() async {
        final query = meetingQuery.query;
        var cancelled = false;
        unawaited(cancel?.then((_) => cancelled = true));
        final trees = await _connections.collectMeetings(
          fromSha256: query.from.sha256,
          fromEntry: query.from.entryName,
          toSha256: query.to.sha256,
          toEntry: query.to.entryName,
          maxHops: query.maxHops,
          types: bitsOf(query.types),
          blocked: [for (final f in meetingQuery.flags) (f.sha256, f.entryName)],
          isCancelled: () => cancelled,
        );
        if (trees == null) {
          final fromIndexed = await _connections.isIndexed(query.from.sha256, query.from.entryName);
          return ConnectionMeetingsEntity.problem(
            !fromIndexed ? ConnectionProblem.fromNotIndexed : ConnectionProblem.toNotIndexed,
          );
        }
        if (trees.fromId == trees.toId) return const ConnectionMeetingsEntity.problem(ConnectionProblem.sameClass);

        Map<int, int> next(Map<int, (int, int)> tree) => {
          for (final MapEntry(:key, :value) in tree.entries) key: value.$1,
        };
        final users = ConnectionMeetings.find(
          first: trees.fromId,
          second: trees.toId,
          firstTree: next(trees.usersOfFrom),
          secondTree: next(trees.usersOfTo),
        );
        final dependencies = ConnectionMeetings.find(
          first: trees.fromId,
          second: trees.toId,
          firstTree: next(trees.dependenciesOfFrom),
          secondTree: next(trees.dependenciesOfTo),
        );
        final ids = {
          trees.fromId,
          trees.toId,
          for (final m in [...users.meetings, ...dependencies.meetings]) ...[...m.first, ...m.second],
        };
        final nodes = {
          for (final n in await _connections.nodes({...ids, ...trees.skippedDispatch})) n.id: n,
        };
        if (!nodes.containsKey(trees.fromId) || !nodes.containsKey(trees.toId)) {
          return const ConnectionMeetingsEntity(classes: []);
        }
        ConnectionClassEntity entityOf(ConnectionNodeIn n) => ConnectionClassEntity(
          sha256: n.archiveSha256,
          archivePath: n.archivePath,
          entryName: n.entryName,
          className: n.className,
        );
        final index = <int, int>{};
        final classes = <ConnectionClassEntity>[];
        int indexOf(int id) => index.putIfAbsent(id, () {
          classes.add(entityOf(nodes[id]!));
          return classes.length - 1;
        });
        indexOf(trees.fromId);
        indexOf(trees.toId);
        final links = <(int, int), Set<ConnectionType>>{};

        // A users chain (point … root) already points along the links; a dependency chain is turned around.
        List<ConnectionMeeting> meetingsOf(MeetingListing listing, {required bool users}) {
          final (firstTree, secondTree) = users
              ? (trees.usersOfFrom, trees.usersOfTo)
              : (trees.dependenciesOfFrom, trees.dependenciesOfTo);
          List<int> along(List<int> chain, Map<int, (int, int)> tree) {
            for (var i = 0; i + 1 < chain.length; i++) {
              // The tree entry of the class further from the root holds the hop's bits.
              final bits = tree[chain[i]]!.$2;
              final (a, b) = users ? (chain[i], chain[i + 1]) : (chain[i + 1], chain[i]);
              links[(indexOf(a), indexOf(b))] = typesOf(bits);
            }
            final ordered = users ? chain : chain.reversed.toList();
            return [for (final id in ordered) indexOf(id)];
          }

          final known = [
            for (final m in listing.meetings)
              if ([...m.first, ...m.second].every(nodes.containsKey)) m,
          ];
          int total(({int point, List<int> first, List<int> second}) m) => m.first.length + m.second.length;
          known.sort((x, y) {
            final t = total(x) - total(y);
            return t != 0 ? t : nodes[x.point]!.className.compareTo(nodes[y.point]!.className);
          });
          return [
            for (final m in known)
              ConnectionMeeting(
                point: indexOf(m.point),
                first: along(m.first, firstTree),
                second: along(m.second, secondTree),
              ),
          ];
        }

        return ConnectionMeetingsEntity(
          classes: classes,
          users: meetingsOf(users, users: true),
          dependencies: meetingsOf(dependencies, users: false),
          links: links,
          skippedDispatch: [
            for (final id in trees.skippedDispatch)
              if (nodes[id] case final n?) entityOf(n),
          ]..sort((a, b) => a.className.compareTo(b.className)),
          truncated: users.truncated || dependencies.truncated || trees.cancelled || cancelled,
        );
      });

  @override
  Future<List<ConfigLinkSiteEntity>> configLinkSites(ConnectionClassEntity from, ConnectionClassEntity to) =>
      guardExceptions(() async {
        final sites = await _connections.configLinkSites(
          fromSha256: from.sha256,
          fromEntry: from.entryName,
          toSha256: to.sha256,
          toEntry: to.entryName,
        );
        return [
          for (final s in sites)
            ConfigLinkSiteEntity(
              sha256: s.archiveSha256,
              archivePath: s.archivePath,
              entryName: s.entryName,
              line: s.line,
            ),
        ];
      });

  static const _bits = {
    ConnectionType.inheritance: ConnectionLinkIn.inheritance,
    ConnectionType.annotation: ConnectionLinkIn.annotation,
    ConnectionType.typeUse: ConnectionLinkIn.typeUse,
    ConnectionType.field: ConnectionLinkIn.field,
    ConnectionType.method: ConnectionLinkIn.method,
    ConnectionType.generic: ConnectionLinkIn.generic,
    ConnectionType.reflection: ConnectionLinkIn.reflection,
    ConnectionType.configuration: ConnectionLinkIn.configuration,
    ConnectionType.dispatch: ConnectionLinkIn.dispatch,
  };

  /// The [ConnectionLinkIn] bits of [types].
  static int bitsOf(Set<ConnectionType> types) => types.fold(0, (bits, t) => bits | _bits[t]!);

  /// The connection types of [ConnectionLinkIn] [bits].
  static Set<ConnectionType> typesOf(int bits) => {
    for (final MapEntry(key: type, value: bit) in _bits.entries)
      if (bits & bit != 0) type,
  };

  /// The path listing as an isolate task (built here so the closure captures only sendable data).
  static PathListing Function() _listTask(ConnectionEdgesIn collected, int maxHops) {
    final edges = {for (final MapEntry(:key, :value) in collected.edges.entries) key: value.keys.toSet()};
    final from = collected.fromId;
    final to = collected.toId;
    return () => ConnectionPaths.find(from: from, to: to, edges: edges, maxHops: maxHops);
  }

  @override
  Future<List<ConnectionClassRef>> flaggedClasses() => guardExceptions(() async {
    return [
      for (final c in await _service.flaggedClasses())
        ConnectionClassRef(sha256: c.sha256, archivePath: c.archivePath, entryName: c.entryName),
    ];
  });

  @override
  Future<void> saveFlaggedClasses(List<ConnectionClassRef> classes) => guardExceptions(
    () => _service.saveFlaggedClasses([
      for (final c in classes) FlaggedClassIn(sha256: c.sha256, archivePath: c.archivePath, entryName: c.entryName),
    ]),
  );
}

final xrefRepoProvider = Provider<XrefRepo>(
  (Ref ref) => XrefRepoImpl(ref.watch(xrefServiceProvider), ref.watch(xrefConnectionsProvider)),
);
