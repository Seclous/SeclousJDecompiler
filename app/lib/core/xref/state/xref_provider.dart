import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/data/xref_repo_impl.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_usecases.dart';

enum XrefJobStatus { idle, running, cancelling }

/// State of the index job (one per app instance, for the open workspace).
final class XrefJobState {
  final XrefJobStatus status;
  final XrefProgressEntity? progress;
  final DateTime? startedAt;

  /// Error of the last run, if it failed.
  final AppException? error;

  /// `true` if the last run was cancelled.
  final bool cancelled;

  const XrefJobState({
    this.status = XrefJobStatus.idle,
    this.progress,
    this.startedAt,
    this.error,
    this.cancelled = false,
  });

  bool get isActive => status != XrefJobStatus.idle;
}

/// ViewModel of the index job: start, progress, cancel (F6.1).
///
/// Doesn't start while a scan runs (the scan replaces the inventory the index reads). Closing or switching
/// the workspace cancels a running job. When a run ends — also cancelled or failed, since finished archives
/// are stored one by one — the index summary (and with it every xref query) and the scan summary (findings)
/// are reloaded. Errors are kept in [XrefJobState.error]; callers check it after awaiting [start].
final class XrefJobNotifier extends Notifier<XrefJobState> {
  Completer<void>? _cancel;

  @override
  XrefJobState build() {
    ref.listen(workspaceProvider.select((s) => s.value?.path), (previous, next) {
      if (previous != next) cancel();
    });
    ref.onDispose(() => _signalCancel());
    return const XrefJobState();
  }

  Future<void> start() async {
    if (state.isActive || ref.read(scanJobProvider).isActive) return;
    final index = BuildXrefIndexUseCase(ref.read(xrefRepoProvider));
    final cancel = _cancel = Completer<void>();
    state = XrefJobState(status: XrefJobStatus.running, startedAt: DateTime.now());

    void onProgress(XrefProgressEntity progress) {
      if (!ref.mounted || !identical(_cancel, cancel) || state.status != XrefJobStatus.running) return;
      state = XrefJobState(status: state.status, progress: progress, startedAt: state.startedAt);
    }

    final result = await AsyncValue.guard(() => index(onProgress: onProgress, cancel: cancel.future));
    if (!ref.mounted) return;
    _cancel = null;
    state = XrefJobState(
      error: result.hasError ? ExceptionMapper.map(result.error!, result.stackTrace) : null,
      cancelled: result.value == false,
    );
    ref
      ..invalidate(xrefSummaryProvider)
      ..invalidate(scanSummaryProvider);
  }

  /// Requests cancellation; the job stops within ~2 s (QS10). Archives finished so far stay indexed.
  void cancel() {
    if (!_signalCancel()) return;
    state = XrefJobState(status: XrefJobStatus.cancelling, progress: state.progress, startedAt: state.startedAt);
  }

  bool _signalCancel() {
    final cancel = _cancel;
    if (cancel == null || cancel.isCompleted) return false;
    cancel.complete();
    return true;
  }
}

final xrefJobProvider = NotifierProvider<XrefJobNotifier, XrefJobState>(XrefJobNotifier.new);

/// ViewModel of the stored index state of the open workspace; `null` while none is open. Reloads after
/// every completed scan (the inventory it is measured against changes) and every index run.
final class XrefSummaryNotifier extends AsyncNotifier<XrefSummaryEntity?> {
  @override
  FutureOr<XrefSummaryEntity?> build() {
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
    if (path == null) return null;
    return LoadXrefSummaryUseCase(ref.read(xrefRepoProvider)).call();
  }
}

final xrefSummaryProvider = AsyncNotifierProvider<XrefSummaryNotifier, XrefSummaryEntity?>(XrefSummaryNotifier.new);

/// Rebuilds the watching provider when the index may have changed: another workspace, a finished scan or
/// index run (both reload the summary; an unchanged summary doesn't trigger a rebuild).
void _watchIndex(Ref ref) {
  ref
    ..watch(workspaceProvider.select((s) => s.value?.path))
    ..watch(scanSummaryProvider.select((s) => s.value?.lastScanAt))
    ..watch(xrefSummaryProvider.select((s) => s.value));
}

/// ViewModel of "used by" for a class or member (F6.2).
final class ClassUsagesNotifier extends AsyncNotifier<List<ClassUsageEntity>> {
  final XrefTarget target;

  ClassUsagesNotifier(this.target);

  @override
  FutureOr<List<ClassUsageEntity>> build() {
    _watchIndex(ref);
    return LoadClassUsagesUseCase(ref.read(xrefRepoProvider)).call(target);
  }
}

final classUsagesProvider = AsyncNotifierProvider.autoDispose
    .family<ClassUsagesNotifier, List<ClassUsageEntity>, XrefTarget>(ClassUsagesNotifier.new);

/// Identifies a class entry of an archive for the "uses" provider.
typedef ClassEntryKey = ({String sha256, String entryName});

/// ViewModel of the classes a class references ("uses").
final class ClassDependenciesNotifier extends AsyncNotifier<List<ClassDependencyEntity>> {
  final ClassEntryKey key;

  ClassDependenciesNotifier(this.key);

  @override
  FutureOr<List<ClassDependencyEntity>> build() {
    _watchIndex(ref);
    return LoadClassDependenciesUseCase(ref.read(xrefRepoProvider)).call(key.sha256, key.entryName);
  }
}

final classDependenciesProvider = AsyncNotifierProvider.autoDispose
    .family<ClassDependenciesNotifier, List<ClassDependencyEntity>, ClassEntryKey>(ClassDependenciesNotifier.new);

/// ViewModel of the classes a decompiled source can link to (F5.3): those the top-level class [key] and its
/// nested classes reference that a scanned archive defines. Empty while the archive isn't indexed.
final class SourceLinkTargetsNotifier extends AsyncNotifier<List<ClassDependencyEntity>> {
  final ClassEntryKey key;

  SourceLinkTargetsNotifier(this.key);

  @override
  FutureOr<List<ClassDependencyEntity>> build() async {
    _watchIndex(ref);
    final all = await LoadClassDependenciesUseCase(ref.read(xrefRepoProvider))
        .call(key.sha256, key.entryName, withNested: true);
    return [
      for (final d in all)
        if (d.resolution == ClassResolution.archive && d.entryName != null) d,
    ];
  }
}

final sourceLinkTargetsProvider = AsyncNotifierProvider.autoDispose
    .family<SourceLinkTargetsNotifier, List<ClassDependencyEntity>, ClassEntryKey>(SourceLinkTargetsNotifier.new);

/// ViewModel of the fields and methods a decompiled source can link to through its references (F5.3): those
/// the top-level class [key] and its nested classes use, owned by classes of scanned archives.
final class SourceMemberTargetsNotifier extends AsyncNotifier<List<MemberReferenceEntity>> {
  final ClassEntryKey key;

  SourceMemberTargetsNotifier(this.key);

  @override
  FutureOr<List<MemberReferenceEntity>> build() {
    _watchIndex(ref);
    return LoadMemberReferencesUseCase(ref.read(xrefRepoProvider)).call(key.sha256, key.entryName);
  }
}

final sourceMemberTargetsProvider = AsyncNotifierProvider.autoDispose
    .family<SourceMemberTargetsNotifier, List<MemberReferenceEntity>, ClassEntryKey>(SourceMemberTargetsNotifier.new);

/// Whether an archive is in the index (the class view explains missing usages otherwise).
final class ArchiveIndexedNotifier extends AsyncNotifier<bool> {
  final String sha256;

  ArchiveIndexedNotifier(this.sha256);

  @override
  FutureOr<bool> build() {
    _watchIndex(ref);
    return IsArchiveIndexedUseCase(ref.read(xrefRepoProvider)).call(sha256);
  }
}

final archiveIndexedProvider = AsyncNotifierProvider.autoDispose.family<ArchiveIndexedNotifier, bool, String>(
  ArchiveIndexedNotifier.new,
);

/// ViewModel of the archive dependency graph (F6.3); `null` while no workspace is open or it isn't scanned.
final class DependencyGraphNotifier extends AsyncNotifier<DependencyGraph?> {
  @override
  FutureOr<DependencyGraph?> build() {
    _watchIndex(ref);
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    final scannedAt = ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
    if (path == null || scannedAt == null) return null;
    return LoadDependencyGraphUseCase(ref.read(xrefRepoProvider)).call();
  }
}

final dependencyGraphProvider = AsyncNotifierProvider<DependencyGraphNotifier, DependencyGraph?>(
  DependencyGraphNotifier.new,
);

/// ViewModel of the unresolved classes (F6.4) of one archive, or of the workspace (`null`).
final class UnresolvedClassesNotifier extends AsyncNotifier<List<UnresolvedClassEntity>> {
  final String? sha256;

  UnresolvedClassesNotifier(this.sha256);

  @override
  FutureOr<List<UnresolvedClassEntity>> build() {
    _watchIndex(ref);
    return LoadUnresolvedClassesUseCase(ref.read(xrefRepoProvider)).call(sha256: sha256);
  }
}

final unresolvedClassesProvider = AsyncNotifierProvider.autoDispose
    .family<UnresolvedClassesNotifier, List<UnresolvedClassEntity>, String?>(UnresolvedClassesNotifier.new);

/// ViewModel of a connection search (F12): every chain of class references between the query's classes, both
/// directions. Runs while watched and is cancelled (returning early) once no longer watched; reruns when the index
/// changes.
final class ConnectionsNotifier extends AsyncNotifier<ConnectionSearchEntity> {
  final ConnectionQuery query;

  ConnectionsNotifier(this.query);

  @override
  FutureOr<ConnectionSearchEntity> build() {
    _watchIndex(ref);
    final cancel = Completer<void>();
    ref.onDispose(() {
      if (!cancel.isCompleted) cancel.complete();
    });
    return FindConnectionsUseCase(ref.read(xrefRepoProvider)).call(query, cancel: cancel.future);
  }
}

final connectionsProvider = AsyncNotifierProvider.autoDispose
    .family<ConnectionsNotifier, ConnectionSearchEntity, ConnectionQuery>(ConnectionsNotifier.new);

/// ViewModel of a meeting-point search (F12.9); runs, cancels and reruns like [ConnectionsNotifier].
final class ConnectionMeetingsNotifier extends AsyncNotifier<ConnectionMeetingsEntity> {
  final ConnectionMeetingQuery query;

  ConnectionMeetingsNotifier(this.query);

  @override
  FutureOr<ConnectionMeetingsEntity> build() {
    _watchIndex(ref);
    final cancel = Completer<void>();
    ref.onDispose(() {
      if (!cancel.isCompleted) cancel.complete();
    });
    return FindMeetingsUseCase(ref.read(xrefRepoProvider)).call(query, cancel: cancel.future);
  }
}

final connectionMeetingsProvider = AsyncNotifierProvider.autoDispose
    .family<ConnectionMeetingsNotifier, ConnectionMeetingsEntity, ConnectionMeetingQuery>(
      ConnectionMeetingsNotifier.new,
    );

/// Key of [configLinkSitesProvider]: a hop of a chain.
typedef ConfigLinkSitesKey = ({ConnectionClassEntity from, ConnectionClassEntity to});

/// ViewModel of the configuration-file lines that make a hop (F12.6).
final class ConfigLinkSitesNotifier extends AsyncNotifier<List<ConfigLinkSiteEntity>> {
  final ConfigLinkSitesKey key;

  ConfigLinkSitesNotifier(this.key);

  @override
  FutureOr<List<ConfigLinkSiteEntity>> build() {
    _watchIndex(ref);
    return LoadConfigLinkSitesUseCase(ref.read(xrefRepoProvider)).call(key.from, key.to);
  }
}

final configLinkSitesProvider = AsyncNotifierProvider.autoDispose
    .family<ConfigLinkSitesNotifier, List<ConfigLinkSiteEntity>, ConfigLinkSitesKey>(ConfigLinkSitesNotifier.new);

/// The red-flagged classes of the connection finder (F12.8) of the open workspace, stored in its database; reloaded
/// on a workspace switch. Changes are shown at once; a failed save keeps them for the session.
final class FlaggedClassesNotifier extends AsyncNotifier<List<ConnectionClassRef>> {
  @override
  Future<List<ConnectionClassRef>> build() async {
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    if (path == null) return const [];
    return LoadFlaggedClassesUseCase(ref.read(xrefRepoProvider)).call();
  }

  /// Flags [cls], or unflags it when it is flagged.
  Future<void> toggle(ConnectionClassRef cls) => _set(ConnectionFlags.toggle(state.value ?? const [], cls));

  /// Unflags every class.
  Future<void> clear() => _set(const []);

  Future<void> _set(List<ConnectionClassRef> next) async {
    if (ref.read(workspaceProvider).value == null) return;
    state = AsyncData(next);
    await AsyncValue.guard(() => SaveFlaggedClassesUseCase(ref.read(xrefRepoProvider)).call(next));
  }
}

final flaggedClassesProvider = AsyncNotifierProvider<FlaggedClassesNotifier, List<ConnectionClassRef>>(
  FlaggedClassesNotifier.new,
);
