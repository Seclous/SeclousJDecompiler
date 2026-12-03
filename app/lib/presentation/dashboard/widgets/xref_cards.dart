import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/job_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// Running index job: archives done/total, classes indexed, elapsed time, current archive.
final class XrefJobCard extends StatelessWidget {
  final XrefProgressEntity? progress;
  final DateTime startedAt;
  final bool cancelling;
  final VoidCallback onCancel;

  const XrefJobCard({
    required this.progress,
    required this.startedAt,
    required this.cancelling,
    required this.onCancel,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final progress = this.progress;
    return JobCard(
      jobKey: 'xrefJob',
      title: context.l10n.xrefJobTitle,
      fraction: progress?.fraction,
      currentPath: progress?.currentPath,
      startedAt: startedAt,
      cancelling: cancelling,
      onCancel: onCancel,
      status: (context, elapsed) {
        final locale = Localizations.localeOf(context).toLanguageTag();
        String n(int value) => Formatters.count(value, locale);
        return context.l10n.xrefProgress(
          n(progress?.archivesDone ?? 0),
          n(progress?.archivesTotal ?? 0),
          n(progress?.classesIndexed ?? 0),
          Formatters.elapsed(elapsed),
        );
      },
    );
  }
}

/// How much of the inventory is indexed, the size of the index, dependencies and unresolved classes.
final class XrefStatusCard extends StatelessWidget {
  final XrefSummaryEntity summary;

  const XrefStatusCard({required this.summary, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(int value) => Formatters.count(value, locale);
    final total = summary.uniqueArchiveCount;
    final done = summary.indexedArchiveCount;

    return OverviewCard(
      key: const Key('overview.xref'),
      title: l10n.xrefCardTitle,
      child: !summary.isIndexed
          ? Text(l10n.xrefNoneMessage, style: theme.textTheme.bodySmall)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(l10n.xrefStatus(n(done), n(total)), style: theme.textTheme.bodyMedium)),
                    Text(
                      l10n.xrefCounts(n(summary.classCount), n(summary.refCount), n(summary.dependencyCount)),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.s),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Styling.controlRadius),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 1 : done / total,
                    minHeight: 6,
                    color: done >= total ? status.success : null,
                  ),
                ),
                if (summary.unresolvedCount > 0) ...[
                  const SizedBox(height: Spacing.s),
                  Row(
                    children: [
                      Icon(Icons.help_outline, size: 16, color: status.warning),
                      const SizedBox(width: Spacing.xs),
                      Expanded(
                        child: Text(
                          l10n.xrefUnresolvedCount(summary.unresolvedCount),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}
