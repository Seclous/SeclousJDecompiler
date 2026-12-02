import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/extraction/state/extraction_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_detail_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/inspection_usecases.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

/// Identifies an entry of an archive for the per-entry providers.
typedef EntryKey = ({String sha256, ArchiveEntryEntity entry});

/// Rebuilds the watching provider when the inventory or the extraction state changes: another
/// workspace, a finished scan, archives extracted (new verification results and findings).
void _watchInventory(Ref ref) {
  ref
    ..watch(workspaceProvider.select((s) => s.value?.path))
    ..watch(scanSummaryProvider.select((s) => s.value?.lastScanAt))
    ..watch(extractionSummaryProvider.select((s) => (s.value?.extractedArchiveCount, s.value?.problemCount)));
}

/// ViewModel of the archives list (F3): every archive location of the open workspace; `null` while
/// none is open or it hasn't been scanned.
final class ArchiveListNotifier extends AsyncNotifier<List<ArchiveListItemEntity>?> {
  @override
  FutureOr<List<ArchiveListItemEntity>?> build() {
    _watchInventory(ref);
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    final scannedAt = ref.watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
    if (path == null || scannedAt == null) return null;
    return LoadArchivesUseCase(ref.read(inspectionRepoProvider)).call();
  }
}

final archiveListProvider = AsyncNotifierProvider<ArchiveListNotifier, List<ArchiveListItemEntity>?>(
  ArchiveListNotifier.new,
);

/// ViewModel of one archive's stored facts (header, stats, locations, nested archives, findings).
final class ArchiveDetailNotifier extends AsyncNotifier<ArchiveDetailEntity> {
  final String sha256;

  ArchiveDetailNotifier(this.sha256);

  @override
  FutureOr<ArchiveDetailEntity> build() {
    _watchInventory(ref);
    return LoadArchiveUseCase(ref.read(inspectionRepoProvider)).call(sha256);
  }
}

final archiveDetailProvider = AsyncNotifierProvider.autoDispose
    .family<ArchiveDetailNotifier, ArchiveDetailEntity, String>(ArchiveDetailNotifier.new);

/// ViewModel of what is read from an archive itself: entries, manifest, `pom.properties`.
final class ArchiveContentNotifier extends AsyncNotifier<ArchiveContentEntity> {
  final String sha256;

  ArchiveContentNotifier(this.sha256);

  @override
  FutureOr<ArchiveContentEntity> build() {
    _watchInventory(ref);
    return LoadArchiveContentUseCase(ref.read(inspectionRepoProvider)).call(sha256);
  }
}

final archiveContentProvider = AsyncNotifierProvider.autoDispose
    .family<ArchiveContentNotifier, ArchiveContentEntity, String>(ArchiveContentNotifier.new);

/// ViewModel of an entry's bytes (hex/text view, F3.3).
final class EntryContentNotifier extends AsyncNotifier<EntryContentEntity> {
  final EntryKey key;

  EntryContentNotifier(this.key);

  @override
  FutureOr<EntryContentEntity> build() {
    _watchInventory(ref);
    return ReadEntryUseCase(ref.read(inspectionRepoProvider)).call(key.sha256, key.entry);
  }
}

final entryContentProvider = AsyncNotifierProvider.autoDispose
    .family<EntryContentNotifier, EntryContentEntity, EntryKey>(EntryContentNotifier.new);

/// ViewModel of a parsed class file (F3.2).
final class ClassInfoNotifier extends AsyncNotifier<ClassInfoEntity> {
  final EntryKey key;

  ClassInfoNotifier(this.key);

  @override
  FutureOr<ClassInfoEntity> build() {
    _watchInventory(ref);
    return LoadClassUseCase(ref.read(inspectionRepoProvider)).call(key.sha256, key.entry);
  }
}

final classInfoProvider = AsyncNotifierProvider.autoDispose.family<ClassInfoNotifier, ClassInfoEntity, EntryKey>(
  ClassInfoNotifier.new,
);
