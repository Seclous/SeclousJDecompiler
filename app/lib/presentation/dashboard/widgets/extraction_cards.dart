import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_progress_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/job_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// Running extraction: archives done/total, files and bytes written, elapsed time, current archive.
final class ExtractionJobCard extends StatelessWidget {
  final ExtractionProgressEntity? progress;
  final DateTime startedAt;
  final bool cancelling;
  final VoidCallback onCancel;

  const ExtractionJobCard({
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
      jobKey: 'extractionJob',
      title: context.l10n.extractJobTitle,
      fraction: progress?.fraction,
      currentPath: progress?.currentPath,
      startedAt: startedAt,
      cancelling: cancelling,
      onCancel: onCancel,
      status: (context, elapsed) {
        final locale = Localizations.localeOf(context).toLanguageTag();
        String n(int value) => Formatters.count(value, locale);
        return context.l10n.extractProgress(
          n(progress?.archivesDone ?? 0),
          n(progress?.archivesTotal ?? 0),
          n(progress?.filesWritten ?? 0),
          Formatters.bytes(progress?.bytesWritten ?? 0, locale),
          Formatters.elapsed(elapsed),
        );
      },
    );
  }
}

/// How much of the inventory is extracted, the size on disk, skipped entries and the folder.
final class ExtractionStatusCard extends StatelessWidget {
  final ExtractionSummaryEntity summary;

  const ExtractionStatusCard({required this.summary, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(int value) => Formatters.count(value, locale);
    final total = summary.uniqueArchiveCount;
    final done = summary.extractedArchiveCount;

    return OverviewCard(
      key: const Key('overview.extraction'),
      title: l10n.extractionCardTitle,
      child: done == 0
          ? Text(l10n.extractionNoneMessage, style: theme.textTheme.bodySmall)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(l10n.extractionStatus(n(done), n(total)), style: theme.textTheme.bodyMedium)),
                    Text(
                      l10n.extractionFiles(n(summary.fileCount), Formatters.bytes(summary.byteCount, locale)),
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
                if (summary.problemCount > 0) ...[
                  const SizedBox(height: Spacing.s),
                  Row(
                    children: [
                      Icon(Icons.warning_amber_outlined, size: 16, color: status.warning),
                      const SizedBox(width: Spacing.xs),
                      Expanded(
                        child: Text(l10n.extractionProblems(summary.problemCount), style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: Spacing.s),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${l10n.extractionFolder}: ', style: theme.textTheme.bodySmall),
                    Expanded(
                      child: SelectableText(
                        summary.directory,
                        style: theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
