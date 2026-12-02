import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_exception_message.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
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
                  _FindingRow(finding: finding),
                ],
              ],
            ),
    );
  }
}

final class _FindingRow extends StatelessWidget {
  final FindingEntity finding;

  const _FindingRow({required this.finding});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final isError = finding.severity == FindingSeverity.error;
    final detail = finding.detail;

    return Tooltip(
      message: detail == null ? finding.path : '${finding.path}\n$detail',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.warning_amber_outlined,
              size: 16,
              color: isError ? status.danger : status.warning,
            ),
            const SizedBox(width: Spacing.xs),
            SizedBox(
              width: 72,
              child: Text(
                isError ? l10n.findingSeverityError : l10n.findingSeverityWarning,
                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: Text(
                appExceptionMessage(finding.problem, l10n),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
