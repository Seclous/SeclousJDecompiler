import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';

abstract interface class XrefRepo {
  /// Indexes every scanned archive of the open workspace that isn't indexed yet, in the background.
  ///
  /// Returns `false` if it was cancelled (when [cancel] completes, or when the workspace was
  /// closed/switched meanwhile); archives finished until then stay indexed.
  Future<bool> index({required void Function(XrefProgressEntity progress) onProgress, Future<void>? cancel});

  /// The stored index state of the open workspace.
  Future<XrefSummaryEntity> loadSummary();

  /// Classes referencing [target] (F6.2), by class name.
  Future<List<ClassUsageEntity>> usedBy(XrefTarget target);

  /// Classes the class [entryName] of archive [sha256] references.
  /// Fields and methods the class [entryName] of archive [sha256] and its nested classes reference, whose
  /// owner a scanned archive defines (references to its own members are not indexed).
  Future<List<MemberReferenceEntity>> memberReferences(String sha256, String entryName);

  /// [withNested] adds the references of its nested classes (shown together in one decompiled source).
  Future<List<ClassDependencyEntity>> uses(String sha256, String entryName, {bool withNested = false});

  /// `true` if the archive [sha256] is indexed.
  Future<bool> isIndexed(String sha256);

  /// Archive dependencies of the open workspace (F6.3).
  Future<DependencyGraph> loadGraph();

  /// Unresolved classes (F6.4) of the archive [sha256], or of the whole workspace; most referenced first.
  Future<List<UnresolvedClassEntity>> loadUnresolved({String? sha256});

  /// Every chain of class references from the query's start class to its target (F12), shortest first. Stops early
  /// (returning what it has) when [cancel] completes.
  Future<ConnectionResultEntity> findConnections(ConnectionQuery query, {Future<void>? cancel});

  /// The meeting points of the query's two classes (F12.9): common users and common dependencies. Stops early
  /// (returning what it has) when [cancel] completes.
  Future<ConnectionMeetingsEntity> findMeetings(ConnectionMeetingQuery query, {Future<void>? cancel});

  /// Configuration-file lines that link [from] to [to] (F12.6), by file and line.
  Future<List<ConfigLinkSiteEntity>> configLinkSites(ConnectionClassEntity from, ConnectionClassEntity to);

  /// The red-flagged classes of the open workspace (F12.8), in the order they were flagged.
  Future<List<ConnectionClassRef>> flaggedClasses();

  /// Replaces the red-flagged classes of the open workspace.
  Future<void> saveFlaggedClasses(List<ConnectionClassRef> classes);
}
