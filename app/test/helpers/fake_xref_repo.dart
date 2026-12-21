import 'dart:async';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_repo.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';

/// In-memory [XrefRepo] for use-case, ViewModel and widget tests.
///
/// By default nothing is indexed; [indexed] gives a small indexed workspace (core.jar ← web.war, util.jar,
/// plugin.jar) with usages of `com.acme.core.Repo`. An index run reports [progressSteps], waits for
/// [release] (if set) or a cancel, then switches to [nextSummary].
final class FakeXrefRepo implements XrefRepo {
  XrefSummaryEntity summary;
  XrefSummaryEntity nextSummary;
  DependencyGraph graph;
  Set<String> indexedArchives;
  List<XrefProgressEntity> progressSteps = const [progress];

  /// When set, the index run waits for it (or a cancellation) before finishing.
  Completer<void>? release;

  /// When set, the next operation throws this.
  AppException? failNext;

  /// While set, every graph load throws this (Riverpod retries would consume [failNext]).
  AppException? failGraph;

  /// What `uses` returns.
  List<ClassDependencyEntity> classDependencies = dependencies;

  /// What `memberReferences` returns.
  List<MemberReferenceEntity> memberReferenceList = const [];

  /// What `usedBy` returns for a member target.
  List<ClassUsageEntity> memberUsageList = memberUsages;

  final calls = <String>[];

  FakeXrefRepo({XrefSummaryEntity? summary, DependencyGraph? graph, Set<String>? indexedArchives})
    : summary = summary ?? pendingSummary,
      nextSummary = doneSummary,
      graph = graph ?? DependencyGraph(nodes: const [], edges: const []),
      indexedArchives = indexedArchives ?? {};

  /// A fully indexed workspace.
  FakeXrefRepo.indexed()
    : this(summary: doneSummary, graph: sampleGraph, indexedArchives: sampleGraph.nodes.map((n) => n.sha256).toSet());

  static const core = ArchiveNodeEntity(
    sha256: 'core',
    path: '/data/app.ear!/lib/core.jar',
    kind: 'jar',
    classCount: 120,
    unresolvedCount: 0,
  );
  static const web = ArchiveNodeEntity(
    sha256: 'web',
    path: '/data/app.ear!/web.war',
    kind: 'war',
    classCount: 40,
    unresolvedCount: 2,
  );
  static const util = ArchiveNodeEntity(sha256: 'util', path: '/data/util.jar', kind: 'jar', classCount: 8);
  static const plugin = ArchiveNodeEntity(sha256: 'plugin', path: '/data/plugin.jar', kind: 'jar', classCount: 3);
  static const base = ArchiveNodeEntity(sha256: 'base', path: '/jdk/java.base.jmod', kind: 'jmod', classCount: 900);

  static final sampleGraph = DependencyGraph(
    nodes: const [core, web, util, plugin, base],
    edges: const [
      DependencyEdgeEntity(fromSha256: 'web', toSha256: 'core', refCount: 58, classCount: 12),
      DependencyEdgeEntity(fromSha256: 'web', toSha256: 'util', refCount: 9, classCount: 2),
      DependencyEdgeEntity(fromSha256: 'plugin', toSha256: 'core', refCount: 3, classCount: 1),
      DependencyEdgeEntity(fromSha256: 'core', toSha256: 'util', refCount: 21, classCount: 4),
      DependencyEdgeEntity(fromSha256: 'core', toSha256: 'base', refCount: 400, classCount: 30),
    ],
  );

  static const progress = XrefProgressEntity(
    archivesDone: 2,
    archivesTotal: 5,
    classesIndexed: 160,
    currentPath: '/data/app.ear!/web.war',
  );

  static const pendingSummary = XrefSummaryEntity(uniqueArchiveCount: 5);

  static final doneSummary = XrefSummaryEntity(
    uniqueArchiveCount: 5,
    indexedArchiveCount: 5,
    classCount: 1071,
    refCount: 48210,
    dependencyCount: 5,
    unresolvedCount: 2,
    indexedAt: DateTime.utc(2026, 12, 3, 10),
  );

  static const usages = [
    ClassUsageEntity(
      archiveSha256: 'web',
      archivePath: '/data/app.ear!/web.war',
      entryName: 'WEB-INF/classes/com/acme/web/Controller.class',
      className: 'com/acme/web/Controller',
    ),
    ClassUsageEntity(
      archiveSha256: 'core',
      archivePath: '/data/app.ear!/lib/core.jar',
      entryName: 'com/acme/core/Service.class',
      className: 'com/acme/core/Service',
    ),
  ];

  static const memberUsages = [
    ClassUsageEntity(
      archiveSha256: 'plugin',
      archivePath: '/data/plugin.jar',
      entryName: 'com/acme/plugin/Plugin.class',
      className: 'com/acme/plugin/Plugin',
    ),
    // A second user: with exactly one, opening the member's usages jumps to that use instead.
    ClassUsageEntity(
      archiveSha256: 'plugin',
      archivePath: '/data/plugin.jar',
      entryName: 'com/acme/plugin/Tool.class',
      className: 'com/acme/plugin/Tool',
    ),
  ];

  static const dependencies = [
    ClassDependencyEntity(
      className: 'com/acme/core/Entity',
      refCount: 3,
      resolution: ClassResolution.archive,
      archiveSha256: 'core',
      archivePath: '/data/app.ear!/lib/core.jar',
      entryName: 'com/acme/core/Entity.class',
    ),
    ClassDependencyEntity(
      className: 'com/acme/util/Strings',
      refCount: 1,
      resolution: ClassResolution.archive,
      archiveSha256: 'util',
      archivePath: '/data/util.jar',
      entryName: 'com/acme/util/Strings.class',
    ),
    ClassDependencyEntity(className: 'java/lang/String', refCount: 4, resolution: ClassResolution.platform),
    ClassDependencyEntity(className: 'javax/servlet/Servlet', refCount: 1, resolution: ClassResolution.unresolved),
  ];

  static const unresolved = [
    UnresolvedClassEntity(className: 'javax/servlet/Servlet', refCount: 5, archiveCount: 1),
    UnresolvedClassEntity(className: 'com/missing/Gone', refCount: 1, archiveCount: 1),
  ];

  void _maybeFail() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  @override
  Future<bool> index({required void Function(XrefProgressEntity progress) onProgress, Future<void>? cancel}) async {
    calls.add('index');
    _maybeFail();
    progressSteps.forEach(onProgress);
    var cancelled = false;
    final waits = <Future<void>>[
      if (release != null) release!.future,
      if (cancel != null) cancel.then((_) => cancelled = true),
    ];
    if (release != null) await Future.any(waits);
    if (cancelled) return false;
    summary = nextSummary;
    graph = sampleGraph;
    indexedArchives = sampleGraph.nodes.map((n) => n.sha256).toSet();
    return true;
  }

  @override
  Future<XrefSummaryEntity> loadSummary() async {
    calls.add('loadSummary');
    _maybeFail();
    return summary;
  }

  @override
  Future<List<ClassUsageEntity>> usedBy(XrefTarget target) async {
    calls.add('usedBy ${target.className} ${target.memberName ?? ''}');
    _maybeFail();
    return target.isMember ? memberUsageList : usages;
  }

  @override
  Future<List<ClassDependencyEntity>> uses(String sha256, String entryName, {bool withNested = false}) async {
    calls.add('uses $sha256 $entryName${withNested ? ' +nested' : ''}');
    _maybeFail();
    return classDependencies;
  }

  @override
  Future<List<MemberReferenceEntity>> memberReferences(String sha256, String entryName) async {
    calls.add('memberReferences $sha256 $entryName');
    _maybeFail();
    return memberReferenceList;
  }

  @override
  Future<bool> isIndexed(String sha256) async {
    _maybeFail();
    return indexedArchives.contains(sha256);
  }

  @override
  Future<DependencyGraph> loadGraph() async {
    calls.add('loadGraph');
    _maybeFail();
    if (failGraph case final failure?) throw failure;
    return graph;
  }

  @override
  Future<List<UnresolvedClassEntity>> loadUnresolved({String? sha256}) async {
    calls.add('loadUnresolved ${sha256 ?? '*'}');
    _maybeFail();
    return sha256 == null || (graph.node(sha256)?.unresolvedCount ?? 0) > 0 ? unresolved : const [];
  }

  /// What `findConnections` returns for the A → B direction (A and B as in the first query ever made).
  ConnectionResultEntity connectionResult = sampleConnections;

  /// What `findConnections` returns for the B → A direction (so swapping A and B shows it).
  ConnectionResultEntity reverseConnectionResult = const ConnectionResultEntity(classes: [], paths: []);

  /// When set, `findConnections` waits for it (or a cancellation) before answering.
  Completer<void>? connectionRelease;

  /// While set, `findConnections` throws this (Riverpod retries would consume [failNext]).
  AppException? failConnections;

  /// Queries `findConnections` was called with.
  final connectionQueries = <ConnectionQuery>[];

  @override
  Future<ConnectionResultEntity> findConnections(ConnectionQuery query, {Future<void>? cancel}) async {
    calls.add('findConnections ${query.from.simpleName} -> ${query.to.simpleName} ${query.maxHops}');
    // B → A = the classes of the first query swapped; when A = B, the second query of each search.
    final first = connectionQueries.firstOrNull ?? query;
    final reverse = first.from != first.to
        ? query.from == first.to && query.to == first.from
        : connectionQueries.lastOrNull == query.reversed;
    connectionQueries.add(query);
    _maybeFail();
    if (failConnections case final e?) throw e;
    if (connectionRelease case final release?) await Future.any([release.future, ?cancel]);
    return reverse ? reverseConnectionResult : connectionResult;
  }

  /// What `findMeetings` returns.
  ConnectionMeetingsEntity meetingsResult = sampleMeetings;

  /// Queries `findMeetings` was called with.
  final meetingQueries = <ConnectionMeetingQuery>[];

  @override
  Future<ConnectionMeetingsEntity> findMeetings(ConnectionMeetingQuery query, {Future<void>? cancel}) async {
    calls.add('findMeetings ${query.query.from.simpleName} ${query.query.to.simpleName} ${query.flags.length}');
    meetingQueries.add(query);
    _maybeFail();
    if (failConnections case final e?) throw e;
    if (connectionRelease case final release?) await Future.any([release.future, ?cancel]);
    return meetingsResult;
  }

  /// The stored red-flagged classes (F12.8); `saveFlaggedClasses` replaces them.
  List<ConnectionClassRef> flagged = const [];

  @override
  Future<List<ConnectionClassRef>> flaggedClasses() async {
    calls.add('flaggedClasses');
    _maybeFail();
    return flagged;
  }

  @override
  Future<void> saveFlaggedClasses(List<ConnectionClassRef> classes) async {
    calls.add('saveFlaggedClasses ${classes.map((c) => c.simpleName).join(',')}');
    flagged = classes;
  }

  /// What `configLinkSites` returns.
  List<ConfigLinkSiteEntity> configSites = const [
    ConfigLinkSiteEntity(
      sha256: 'web',
      archivePath: '/data/app.ear!/web.war',
      entryName: 'WEB-INF/applicationContext.xml',
      line: 12,
    ),
  ];

  @override
  Future<List<ConfigLinkSiteEntity>> configLinkSites(ConnectionClassEntity from, ConnectionClassEntity to) async {
    calls.add('configLinkSites ${from.simpleName} -> ${to.simpleName}');
    _maybeFail();
    return configSites;
  }

  static const connectionA = ConnectionClassEntity(
    sha256: 'web',
    archivePath: '/data/app.ear!/web.war',
    entryName: 'WEB-INF/classes/com/acme/web/Controller.class',
    className: 'com/acme/web/Controller',
  );
  static const connectionB = ConnectionClassEntity(
    sha256: 'core',
    archivePath: '/data/app.ear!/lib/core.jar',
    entryName: 'com/acme/core/Repo.class',
    className: 'com/acme/core/Repo',
  );
  static const connectionC = ConnectionClassEntity(
    sha256: 'util',
    archivePath: '/data/app.ear!/web.war!/WEB-INF/lib/util.jar',
    entryName: 'com/acme/util/Strings.class',
    className: 'com/acme/util/Strings',
  );
  static const connectionD = ConnectionClassEntity(
    sha256: 'core',
    archivePath: '/data/app.ear!/lib/core.jar',
    entryName: 'com/acme/core/Entity.class',
    className: 'com/acme/core/Entity',
  );

  static const meetingPoint = ConnectionClassEntity(
    sha256: 'util',
    archivePath: '/data/app.ear!/web.war!/WEB-INF/lib/util.jar',
    entryName: 'com/acme/util/Ids.class',
    className: 'com/acme/util/Ids',
  );

  /// Meeting points of Controller and Entity: Strings uses both (Strings → Controller, Strings → Repo → Entity);
  /// both use Ids (Controller → Ids, Entity → Ids).
  static const sampleMeetings = ConnectionMeetingsEntity(
    classes: [connectionA, connectionD, connectionC, connectionB, meetingPoint],
    users: [
      ConnectionMeeting(point: 2, first: [2, 0], second: [2, 3, 1]),
    ],
    dependencies: [
      ConnectionMeeting(point: 4, first: [0, 4], second: [1, 4]),
    ],
    links: {
      (2, 0): {ConnectionType.method},
      (2, 3): {ConnectionType.typeUse},
      (3, 1): {ConnectionType.typeUse},
      (0, 4): {ConnectionType.method},
      (1, 4): {ConnectionType.field},
    },
  );

  /// Controller → Repo → Entity and Controller → Strings → Repo → Entity.
  static const sampleConnections = ConnectionResultEntity(
    classes: [connectionA, connectionB, connectionD, connectionC],
    paths: [
      [0, 1, 2],
      [0, 3, 1, 2],
    ],
    links: {
      (0, 1): {ConnectionType.method},
      (1, 2): {ConnectionType.typeUse, ConnectionType.generic},
      (0, 3): {ConnectionType.configuration},
      (3, 1): {ConnectionType.reflection},
    },
  );
}
