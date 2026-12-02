import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/java_version.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_usecases.dart';

import '../../../helpers/fake_scan_repo.dart';

void main() {
  test('JavaVersion maps class-file majors', () {
    expect([45, 48, 49, 52, 61, 65, 69, 30].map(JavaVersion.fromMajor), [
      '1.1',
      '1.4',
      '5',
      '8',
      '17',
      '21',
      '25',
      '?',
    ]);
    expect(JavaVersion.range(52, 52), '8');
    expect(JavaVersion.range(61, 65), '17–21');
    expect(JavaVersion.range(null, null), isNull);
  });

  test('ArchiveSummaryEntity.name is the innermost file name', () {
    ArchiveSummaryEntity a(String path) =>
        ArchiveSummaryEntity(sha256: '', kind: 'jar', size: 0, classCount: 0, path: path, locationCount: 1);
    expect(a('/opt/app.ear!/web.war!/WEB-INF/lib/core.jar').name, 'core.jar');
    expect(a(r'C:\data\app.jar').name, 'app.jar');
    expect(a('x.jar').name, 'x.jar');
  });

  test('ScanProgressEntity.fraction is null while discovering', () {
    const discovering = ScanProgressEntity(
      filesDone: 0,
      filesTotal: 5,
      discovering: true,
      archivesFound: 0,
      findings: 0,
    );
    const half = ScanProgressEntity(filesDone: 2, filesTotal: 4, discovering: false, archivesFound: 0, findings: 0);
    const empty = ScanProgressEntity(filesDone: 0, filesTotal: 0, discovering: false, archivesFound: 0, findings: 0);
    expect([discovering.fraction, half.fraction, empty.fraction], [null, 0.5, 1]);
  });

  test('finding severity: skipped items are warnings, unreadable data errors', () {
    expect(FindingEntity.severityOf(const PathTraversalRejected(entryName: 'x')), FindingSeverity.warning);
    expect(FindingEntity.severityOf(const NestingTooDeep(archivePath: 'x', maxDepth: 10)), FindingSeverity.warning);
    expect(FindingEntity.severityOf(const ArchiveCorrupt(archivePath: 'x')), FindingSeverity.error);
    expect(FindingEntity.severityOf(const PermissionDenied(path: 'x')), FindingSeverity.error);
    expect(FindingEntity.severityOf(const ArchiveChanged(archivePath: 'x')), FindingSeverity.warning);
    expect(FindingEntity.severityOf(const ChecksumMismatch(entryPath: 'x')), FindingSeverity.error);
  });

  test('ScanSummaryEntity totals', () {
    const summary = ScanSummaryEntity(lastScanAt: null, errorCount: 2, warningCount: 3);
    expect((summary.isScanned, summary.findingCount), (false, 5));
  });

  test('use cases delegate to the repo with the nesting limit', () async {
    final repo = FakeScanRepo();
    expect(await ScanWorkspaceUseCase(repo)(onProgress: (_) {}), isTrue);
    expect(repo.lastMaxDepth, ScanLimits.maxNestingDepth);
    expect((await LoadScanSummaryUseCase(repo)()).archiveCount, 4812);
  });
}
