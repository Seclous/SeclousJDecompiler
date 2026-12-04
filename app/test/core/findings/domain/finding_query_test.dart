import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_query.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';

import '../../../helpers/fake_findings_repo.dart';

void main() {
  final items = FakeFindingsRepo.sample();
  String message(FindingItemEntity item) => 'message ${item.type.name}';

  group('FindingQuery', () {
    test('an empty query keeps everything in order', () {
      const query = FindingQuery();
      expect(query.isEmpty, isTrue);
      expect(query.apply(items, message).map((i) => i.id), [4, 3, 2, 1]);
    });

    test('filters by severity, type and text (path, message, detail; case-insensitive)', () {
      expect(const FindingQuery(severity: FindingSeverity.warning).apply(items, message).map((i) => i.id), [2]);
      expect(const FindingQuery(type: FindingType.archiveCorrupt).apply(items, message).map((i) => i.id), [1]);
      expect(const FindingQuery(text: ' ETC/passwd ').apply(items, message).map((i) => i.id), [2]);
      expect(const FindingQuery(text: 'decompilerTimeout').apply(items, message).map((i) => i.id), [3]);
      expect(const FindingQuery(text: 'central directory').apply(items, message).map((i) => i.id), [1]);
      expect(const FindingQuery(severity: FindingSeverity.warning, text: 'backup').apply(items, message), isEmpty);
    });

    test('copyWith keeps or clears fields', () {
      const query = FindingQuery(severity: FindingSeverity.error, type: FindingType.writeFailed, text: 'a');
      final cleared = query.copyWith(severity: () => null);
      expect((cleared.severity, cleared.type, cleared.text), (null, FindingType.writeFailed, 'a'));
      final changed = query.copyWith(type: () => FindingType.unknown, text: 'b');
      expect((changed.severity, changed.type, changed.text), (FindingSeverity.error, FindingType.unknown, 'b'));
      expect(query.isEmpty, isFalse);
    });
  });

  group('FindingCounts', () {
    test('counts severities and types, most frequent type first', () {
      final more = [
        ...items,
        FindingItemEntity(
          id: 9,
          finding: FindingEntity(
            problem: const PathTraversalRejected(entryName: 'x'),
            path: 'x',
            createdAt: FakeFindingsRepo.at,
          ),
          type: FindingType.pathTraversal,
          job: FindingJob.scan,
        ),
      ];
      final counts = FindingCounts.of(more);
      expect((counts.errors, counts.warnings, counts.total), (3, 2, 5));
      expect(counts.byType.keys.first, FindingType.pathTraversal);
      expect(counts.byType[FindingType.pathTraversal], 2);
      // Ties by enum order.
      expect(counts.byType.keys.skip(1), [
        FindingType.archiveCorrupt,
        FindingType.decompilerFailed,
        FindingType.decompilerTimeout,
      ]);
    });

    test('type counts follow the severity filter, severity counts do not', () {
      final counts = FindingCounts.of(items, severity: FindingSeverity.warning);
      expect((counts.errors, counts.warnings), (3, 1));
      expect(counts.byType, {FindingType.pathTraversal: 1});
    });
  });

  group('FindingItemEntity.classEntry', () {
    test('is the class entry of class-level findings with an openable archive', () {
      expect(items[0].classEntry, 'com/acme/billing/Invoice.class');
      expect(items[1].classEntry, isNull, reason: 'archive left the inventory');
      expect(items[2].classEntry, isNull, reason: 'not class-level');
    });

    test('needs an entry path ending in .class', () {
      FindingItemEntity item(String path) => FindingItemEntity(
        id: 1,
        finding: FindingEntity(problem: const Unexpected(), path: path, createdAt: FakeFindingsRepo.at),
        type: FindingType.classFileCorrupt,
        job: FindingJob.indexing,
        archiveSha256: 'a',
        archivePath: 'a.jar',
      );
      expect(item('a.jar!/x/Y.class').classEntry, 'x/Y.class');
      expect(item('a.jar').classEntry, isNull);
      expect(item('a.jar!/x/Y.txt').classEntry, isNull);
      expect(item('a.jar!/x/Y.class').severity, FindingSeverity.error);
    });
  });
}
