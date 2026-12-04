import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_limits.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/core/findings/domain/findings_repo.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';

import 'fake_inspection_repo.dart';

/// In-memory [FindingsRepo] for ViewModel and widget tests.
final class FakeFindingsRepo implements FindingsRepo {
  List<FindingItemEntity> items;

  /// When set, `loadAll` keeps throwing this (Riverpod retries failed providers).
  AppException? fail;

  int loads = 0;

  FakeFindingsRepo({List<FindingItemEntity>? items}) : items = items ?? sample();

  static final at = DateTime.utc(2026, 12, 2, 9, 38);

  /// The archive of the decompiler failure: `FakeInspectionRepo`'s core jar, so its class opens in widget tests.
  static const archiveSha256 = FakeInspectionRepo.coreSha;
  static const archivePath = FakeInspectionRepo.corePath;

  /// Newest first: a decompiler failure with an open-class action (error), a decompiler timeout whose archive
  /// left the inventory (error), a zip-slip entry (warning) and a corrupt archive without archive hash (error).
  static List<FindingItemEntity> sample() => [
    FindingItemEntity(
      id: 4,
      finding: FindingEntity(
        problem: const DecompilerFailed(className: '$archivePath!/com/acme/billing/Invoice.class'),
        path: '$archivePath!/com/acme/billing/Invoice.class',
        detail: 'java.lang.IllegalStateException: boom',
        createdAt: at.add(const Duration(minutes: 15)),
      ),
      type: FindingType.decompilerFailed,
      job: FindingJob.decompile,
      archiveSha256: archiveSha256,
      archivePath: archivePath,
    ),
    FindingItemEntity(
      id: 3,
      finding: FindingEntity(
        problem: const DecompilerTimeout(className: '/gone.jar!/x/Y.class', timeout: DecompilationLimits.timeout),
        path: '/gone.jar!/x/Y.class',
        createdAt: at.add(const Duration(minutes: 14)),
      ),
      type: FindingType.decompilerTimeout,
      job: FindingJob.decompile,
      archiveSha256: 'gone',
    ),
    FindingItemEntity(
      id: 2,
      finding: FindingEntity(
        problem: const PathTraversalRejected(entryName: '/opt/apps/legacy.jar!/../../etc/passwd'),
        path: '/opt/apps/legacy.jar!/../../etc/passwd',
        createdAt: at,
      ),
      type: FindingType.pathTraversal,
      job: FindingJob.scan,
      archiveSha256: 'aa11',
      archivePath: '/opt/apps/legacy.jar',
    ),
    FindingItemEntity(
      id: 1,
      finding: FindingEntity(
        problem: const ArchiveCorrupt(archivePath: '/opt/apps/old/backup-2019.zip'),
        path: '/opt/apps/old/backup-2019.zip',
        detail: 'ZipFormatException: End of central directory record not found',
        createdAt: at,
      ),
      type: FindingType.archiveCorrupt,
      job: FindingJob.scan,
    ),
  ];

  @override
  Future<List<FindingItemEntity>> loadAll() async {
    loads++;
    if (fail case final error?) throw error;
    return items;
  }
}
