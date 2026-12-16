import 'dart:async';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_repo.dart';

import 'fake_inspection_repo.dart';

/// In-memory [SearchRepo] over the archives of [FakeInspectionRepo]: [names] and [docs] are the index; every
/// archive counts as indexed unless listed in [unindexed]. [docGate], when set, delays [docTexts] until completed
/// (a running search); [failNext] makes the next call throw.
final class FakeSearchRepo implements SearchRepo {
  static const archives = {
    FakeInspectionRepo.earSha: FakeInspectionRepo.earPath,
    FakeInspectionRepo.warSha: FakeInspectionRepo.warPath,
    FakeInspectionRepo.coreSha: FakeInspectionRepo.corePath,
  };

  static const classEntry = 'com/acme/billing/InvoiceService.class';

  final List<NameCandidateEntity> names;
  final Map<int, (SearchDocEntity, String)> docs;
  final Set<String> unindexed;
  final calls = <String>[];
  Completer<void>? docGate;
  AppException? failNext;

  /// Only this call fails with [failNext] (any call when `null`).
  String? failOn;

  /// Recent queries (most recent first), as stored by [saveSearchHistory].
  List<String> history;

  FakeSearchRepo({
    List<NameCandidateEntity>? names,
    Map<int, (SearchDocEntity, String)>? docs,
    Set<String>? unindexed,
    List<String>? history,
  }) : history = history ?? [],
       names = names ?? defaultNames,
       docs = docs ?? defaultDocs(),
       unindexed = unindexed ?? {};

  static const defaultNames = [
    NameCandidateEntity(
      kind: NameHitKind.classType,
      archiveSha256: FakeInspectionRepo.coreSha,
      name: 'InvoiceService',
      path: classEntry,
      detail: 'com.acme.billing.InvoiceService',
    ),
    NameCandidateEntity(
      kind: NameHitKind.method,
      archiveSha256: FakeInspectionRepo.coreSha,
      name: 'total',
      path: classEntry,
      detail: '()J',
    ),
    NameCandidateEntity(
      kind: NameHitKind.file,
      archiveSha256: FakeInspectionRepo.coreSha,
      name: 'MANIFEST.MF',
      path: 'META-INF/MANIFEST.MF',
    ),
    NameCandidateEntity(
      kind: NameHitKind.file,
      archiveSha256: FakeInspectionRepo.coreSha,
      name: 'InvoiceService.class',
      path: classEntry,
    ),
  ];

  static Map<int, (SearchDocEntity, String)> defaultDocs() => {
    1: (
      const SearchDocEntity(
        id: 1,
        archiveSha256: FakeInspectionRepo.coreSha,
        entryName: 'META-INF/MANIFEST.MF',
        kind: SearchedTextKind.text,
      ),
      FakeInspectionRepo.manifest,
    ),
    2: (
      const SearchDocEntity(
        id: 2,
        archiveSha256: FakeInspectionRepo.coreSha,
        entryName: classEntry,
        kind: SearchedTextKind.constants,
      ),
      'jdbc:acme://billing\ntotal',
    ),
    3: (
      const SearchDocEntity(
        id: 3,
        archiveSha256: FakeInspectionRepo.warSha,
        entryName: 'index.html',
        kind: SearchedTextKind.text,
      ),
      '<html>acme billing</html>',
    ),
  };

  Future<void> _call(String name) async {
    calls.add(name);
    await Future<void>.delayed(Duration.zero);
    if (failNext case final error? when failOn == null || failOn == name) {
      failNext = null;
      throw error;
    }
  }

  @override
  Future<Map<String, String>> archivePaths() async {
    await _call('archivePaths');
    return archives;
  }

  @override
  Future<List<({String sha256, String path})>> archiveLocations() async {
    await _call('archiveLocations');
    return [for (final e in archives.entries) (sha256: e.key, path: e.value)];
  }

  @override
  Future<List<NameCandidateEntity>> nameCandidates({
    required List<String> fragments,
    required String prefix,
    required Set<NameHitKind> kinds,
    bool inPath = false,
    Set<String>? archives,
  }) async {
    await _call('nameCandidates');
    return [
      for (final n in names)
        if (kinds.contains(n.kind) &&
            (archives?.contains(n.archiveSha256) ?? true) &&
            fragments.every((f) => (inPath ? n.path : n.name).toLowerCase().contains(f)))
          n,
    ];
  }

  @override
  Future<Set<String>> withNested(String sha256) async {
    await _call('withNested');
    final path = archives[sha256]!;
    return {
      for (final e in archives.entries)
        if (e.value == path || e.value.startsWith('$path!/')) e.key,
    };
  }

  @override
  Future<SearchCoverage> coverage(Set<String>? archives) async {
    await _call('coverage');
    final scope = archives ?? FakeSearchRepo.archives.keys.toSet();
    return (archiveCount: scope.length, indexedCount: scope.difference(unindexed).length);
  }

  @override
  Future<List<SearchDocEntity>> docCandidates({
    required List<String> fragments,
    Set<String>? archives,
    String? entryName,
  }) async {
    await _call('docCandidates');
    return [
      for (final (doc, text) in docs.values)
        if ((archives == null || archives.contains(doc.archiveSha256)) &&
            (entryName == null || doc.entryName == entryName) &&
            !unindexed.contains(doc.archiveSha256) &&
            fragments.every(text.toLowerCase().contains))
          doc,
    ];
  }

  @override
  Future<Map<int, String>> docTexts(List<int> ids) async {
    await _call('docTexts');
    if (docGate case final gate?) await gate.future;
    return {for (final id in ids) id: docs[id]!.$2};
  }

  @override
  Future<({String text, SearchedTextKind kind})?> readFile(String sha256, String entryName) async {
    await _call('readFile');
    if (entryName == 'META-INF/MANIFEST.MF') return (text: FakeInspectionRepo.manifest, kind: SearchedTextKind.text);
    return null;
  }

  @override
  Future<List<String>> searchHistory() async {
    await _call('searchHistory');
    return List.of(history);
  }

  @override
  Future<void> saveSearchHistory(List<String> queries) async {
    await _call('saveSearchHistory');
    history = List.of(queries);
  }
}
