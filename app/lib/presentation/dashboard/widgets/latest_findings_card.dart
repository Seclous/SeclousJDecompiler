import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/finding_row.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// The most recent findings: severity (icon + label), localized message; path/details in the tooltip.
final class LatestFindingsCard extends StatelessWidget {
  final List<FindingEntity> findings;

  const LatestFindingsCard({required this.findings, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return OverviewCard(
      title: l10n.overviewLatestFindings,
      flush: true,
      child: findings.isEmpty
          ? OverviewEmptyText(l10n.overviewNoFindings)
          : Column(
              children: [
                for (final (i, finding) in findings.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  FindingRow(finding: finding),
                ],
              ],
            ),
    );
  }
}
