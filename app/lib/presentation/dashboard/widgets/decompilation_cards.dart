import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/job_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// Running batch decompilation (F4.3): classes and archives done, failures, elapsed time, current class.
final class DecompileJobCard extends StatelessWidget {
  final DecompileProgressEntity? progress;
  final DateTime startedAt;
  final bool cancelling;
  final VoidCallback onCancel;

  const DecompileJobCard({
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
      jobKey: 'decompileJob',
      title: context.l10n.decompileJobTitle,
      fraction: progress?.fraction,
      currentPath: progress?.currentPath,
      startedAt: startedAt,
      cancelling: cancelling,
      onCancel: onCancel,
      status: (context, elapsed) {
        final locale = Localizations.localeOf(context).toLanguageTag();
        String n(int value) => Formatters.count(value, locale);
        return context.l10n.decompileProgress(
          n(progress?.classesDone ?? 0),
          n(progress?.classesTotal ?? 0),
          n(progress?.archivesDone ?? 0),
          n(progress?.archivesTotal ?? 0),
          n(progress?.failed ?? 0),
          Formatters.elapsed(elapsed),
        );
      },
    );
  }
}

/// How much of the workspace is decompiled: archives finished by batch runs, cached classes, CFR
/// fallbacks and failures.
final class DecompilationStatusCard extends StatelessWidget {
  final DecompilationSummaryEntity summary;

  const DecompilationStatusCard({required this.summary, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(int value) => Formatters.count(value, locale);
    final total = summary.archiveCount;
    final done = summary.decompiledArchiveCount;

    return OverviewCard(
      key: const Key('overview.decompilation'),
      title: l10n.decompilationCardTitle,
      child: summary.classCount == 0
          ? Text(l10n.decompilationNoneMessage, style: theme.textTheme.bodySmall)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.decompilationStatus(n(done), n(total)), style: theme.textTheme.bodyMedium),
                    ),
                    Text(
                      l10n.decompilationClasses(n(summary.classCount), n(summary.fallbackCount)),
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
                if (summary.failedCount > 0) ...[
                  const SizedBox(height: Spacing.s),
                  Row(
                    children: [
                      Icon(Icons.warning_amber_outlined, size: 16, color: status.warning),
                      const SizedBox(width: Spacing.xs),
                      Expanded(
                        child: Text(l10n.decompilationFailed(summary.failedCount), style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}
