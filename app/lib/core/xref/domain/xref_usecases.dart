import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_repo.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';

final class BuildXrefIndexUseCase {
  final XrefRepo _repo;
  const BuildXrefIndexUseCase(this._repo);

  /// `true` if every pending archive was processed, `false` if the run was cancelled.
  Future<bool> call({required void Function(XrefProgressEntity progress) onProgress, Future<void>? cancel}) =>
      _repo.index(onProgress: onProgress, cancel: cancel);
}

final class LoadXrefSummaryUseCase {
  final XrefRepo _repo;
  const LoadXrefSummaryUseCase(this._repo);

  Future<XrefSummaryEntity> call() => _repo.loadSummary();
}

final class LoadClassUsagesUseCase {
  final XrefRepo _repo;
  const LoadClassUsagesUseCase(this._repo);

  Future<List<ClassUsageEntity>> call(XrefTarget target) => _repo.usedBy(target);
}

final class LoadClassDependenciesUseCase {
  final XrefRepo _repo;
  const LoadClassDependenciesUseCase(this._repo);

  Future<List<ClassDependencyEntity>> call(String sha256, String entryName, {bool withNested = false}) =>
      _repo.uses(sha256, entryName, withNested: withNested);
}

final class IsArchiveIndexedUseCase {
  final XrefRepo _repo;
  const IsArchiveIndexedUseCase(this._repo);

  Future<bool> call(String sha256) => _repo.isIndexed(sha256);
}

final class LoadDependencyGraphUseCase {
  final XrefRepo _repo;
  const LoadDependencyGraphUseCase(this._repo);

  Future<DependencyGraph> call() => _repo.loadGraph();
}

final class LoadUnresolvedClassesUseCase {
  final XrefRepo _repo;
  const LoadUnresolvedClassesUseCase(this._repo);

  Future<List<UnresolvedClassEntity>> call({String? sha256}) => _repo.loadUnresolved(sha256: sha256);
}

final class LoadMemberReferencesUseCase {
  final XrefRepo _repo;
  const LoadMemberReferencesUseCase(this._repo);

  Future<List<MemberReferenceEntity>> call(String sha256, String entryName) =>
      _repo.memberReferences(sha256, entryName);
}

/// Every chain between the query's classes in both directions (F12.1); both searches run at once and share [cancel].
final class FindConnectionsUseCase {
  final XrefRepo _repo;
  const FindConnectionsUseCase(this._repo);

  Future<ConnectionSearchEntity> call(ConnectionQuery query, {Future<void>? cancel}) async {
    // Future.wait handles both errors (awaiting one after the other would leave the second one unhandled).
    final [forward, backward] = await Future.wait([
      _repo.findConnections(query, cancel: cancel),
      _repo.findConnections(query.reversed, cancel: cancel),
    ]);
    return ConnectionSearchEntity(forward: forward, backward: backward);
  }
}

/// The meeting points of two classes (F12.9).
final class FindMeetingsUseCase {
  final XrefRepo _repo;
  const FindMeetingsUseCase(this._repo);

  Future<ConnectionMeetingsEntity> call(ConnectionMeetingQuery query, {Future<void>? cancel}) =>
      _repo.findMeetings(query, cancel: cancel);
}

final class LoadConfigLinkSitesUseCase {
  final XrefRepo _repo;
  const LoadConfigLinkSitesUseCase(this._repo);

  Future<List<ConfigLinkSiteEntity>> call(ConnectionClassEntity from, ConnectionClassEntity to) =>
      _repo.configLinkSites(from, to);
}

/// The red-flagged classes of the open workspace (F12.8).
final class LoadFlaggedClassesUseCase {
  final XrefRepo _repo;
  const LoadFlaggedClassesUseCase(this._repo);

  Future<List<ConnectionClassRef>> call() => _repo.flaggedClasses();
}

/// Replaces the red-flagged classes (e.g. unflag all).
final class SaveFlaggedClassesUseCase {
  final XrefRepo _repo;
  const SaveFlaggedClassesUseCase(this._repo);

  Future<void> call(List<ConnectionClassRef> classes) => _repo.saveFlaggedClasses(classes);
}
