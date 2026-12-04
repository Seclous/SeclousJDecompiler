import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/core/findings/domain/findings_repo.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/services/findings/findings_service.dart';

final class FindingsRepoImpl implements FindingsRepo {
  final FindingsService _service;

  const FindingsRepoImpl(this._service);

  @override
  Future<List<FindingItemEntity>> loadAll() => guardExceptions(() async {
    final items = [
      for (final r in await _service.loadAll())
        FindingItemEntity(
          id: r.id,
          finding: FindingEntity(
            problem: ScanRepoImpl.problemOf(r.kind, r.path),
            path: r.path,
            detail: r.detail,
            createdAt: r.createdAt,
          ),
          type: FindingType.values.asNameMap()[r.kind] ?? FindingType.unknown,
          job: jobOf(r.source),
          archiveSha256: r.archiveSha256,
          archivePath: r.archivePath,
        ),
    ];
    // Newest first; the service returns them by id descending, which keeps ties in insertion order (stable sort).
    return items..sort((a, b) => b.finding.createdAt.compareTo(a.finding.createdAt));
  });

  /// Maps a stored `findings.source` to its job.
  static FindingJob jobOf(String source) => switch (source) {
    'scan' => FindingJob.scan,
    'extract' => FindingJob.extract,
    'index' => FindingJob.indexing,
    'decompile' => FindingJob.decompile,
    _ => FindingJob.unknown,
  };
}

final findingsRepoProvider = Provider<FindingsRepo>((Ref ref) => FindingsRepoImpl(ref.watch(findingsServiceProvider)));
