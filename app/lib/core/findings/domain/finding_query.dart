import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';

/// Filter of the Findings tab: severity, type and a text that must occur in the path or the message.
final class FindingQuery {
  /// `null` = both.
  final FindingSeverity? severity;

  /// `null` = all types.
  final FindingType? type;
  final String text;

  const FindingQuery({this.severity, this.type, this.text = ''});

  bool get isEmpty => severity == null && type == null && text.trim().isEmpty;

  FindingQuery copyWith({FindingSeverity? Function()? severity, FindingType? Function()? type, String? text}) =>
      FindingQuery(
        severity: severity == null ? this.severity : severity(),
        type: type == null ? this.type : type(),
        text: text ?? this.text,
      );

  /// The [items] matching this query, in their order. [messageOf] gives the (localized) message of a finding;
  /// the text matches case-insensitively in the path, the message or the technical detail.
  List<FindingItemEntity> apply(List<FindingItemEntity> items, String Function(FindingItemEntity item) messageOf) {
    final needle = text.trim().toLowerCase();
    return [
      for (final item in items)
        if ((severity == null || item.severity == severity) &&
            (type == null || item.type == type) &&
            (needle.isEmpty ||
                item.path.toLowerCase().contains(needle) ||
                messageOf(item).toLowerCase().contains(needle) ||
                (item.finding.detail?.toLowerCase().contains(needle) ?? false)))
          item,
    ];
  }
}

/// Counts of a findings list, for the severity and type filters.
final class FindingCounts {
  final int errors;
  final int warnings;

  /// Types present, most frequent first (ties by enum order).
  final Map<FindingType, int> byType;

  const FindingCounts({required this.errors, required this.warnings, required this.byType});

  int get total => errors + warnings;

  /// Severity counts over all [items]; type counts over the items of [severity] (all when `null`), so the type
  /// filter shows what the severity filter leaves.
  factory FindingCounts.of(List<FindingItemEntity> items, {FindingSeverity? severity}) {
    var errors = 0;
    final byType = <FindingType, int>{};
    for (final item in items) {
      if (item.severity == FindingSeverity.error) errors++;
      if (severity == null || item.severity == severity) byType[item.type] = (byType[item.type] ?? 0) + 1;
    }
    final types = byType.keys.toList()
      ..sort((a, b) {
        final byCount = byType[b]!.compareTo(byType[a]!);
        return byCount != 0 ? byCount : a.index.compareTo(b.index);
      });
    return FindingCounts(
      errors: errors,
      warnings: items.length - errors,
      byType: {for (final type in types) type: byType[type]!},
    );
  }
}
