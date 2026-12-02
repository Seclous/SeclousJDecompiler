import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_usecases.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/java_version_chart.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/largest_archives_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/latest_findings_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/scan_job_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/stat_card.dart';

/// Overview tab of an open workspace (UI guidelines §9, `mockups/3-dashboard.html`): header with
/// *Add inputs* and *Scan*, the running scan job, stat cards, classes by Java version, largest archives,
/// latest findings and the inputs.
final class WorkspaceOverview extends StatelessWidget {
  final WorkspaceEntity workspace;

  /// Stored scan results (`null` while loading or on error).
  final ScanSummaryEntity? summary;
  final Object? summaryError;
  final ScanJobState job;
  final VoidCallback onAddFiles;
  final VoidCallback onAddFolder;
  final VoidCallback onScan;
  final VoidCallback onCancelScan;
  final VoidCallback onRetrySummary;

  const WorkspaceOverview({
    required this.workspace,
    required this.summary,
    required this.job,
    required this.onAddFiles,
    required this.onAddFolder,
    required this.onScan,
    required this.onCancelScan,
    required this.onRetrySummary,
    this.summaryError,
    super.key,
  });

  /// Widths at which the overview switches to more columns.
  static const _wideLayout = 900.0;
  static const _mediumLayout = 520.0;

  @override
  Widget build(BuildContext context) {
    final summary = this.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          workspace: workspace,
          summary: summary,
          job: job,
          onAddFiles: onAddFiles,
          onAddFolder: onAddFolder,
          onScan: onScan,
        ),
        const SizedBox(height: Spacing.l),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= _wideLayout;
              return ListView(
                key: const Key('overview.scroll'),
                children: [
                  if (job.isActive) ...[
                    ScanJobCard(
                      progress: job.progress,
                      startedAt: job.startedAt ?? DateTime.now(),
                      cancelling: job.status == ScanJobStatus.cancelling,
                      onCancel: onCancelScan,
                    ),
                    const SizedBox(height: Spacing.l),
                  ],
                  if (summaryError != null)
                    Card(
                      margin: EdgeInsets.zero,
                      child: AppErrorView(error: summaryError!, onRetry: onRetrySummary),
                    )
                  else if (summary != null && summary.isScanned) ...[
                    _StatCards(summary: summary, width: constraints.maxWidth),
                    const SizedBox(height: Spacing.l),
                    _Pair(
                      wide: wide,
                      left: LargestArchivesCard(archives: summary.largestArchives),
                      right: JavaVersionChart(classesByMajor: summary.classesByMajor),
                    ),
                    const SizedBox(height: Spacing.l),
                    _Pair(
                      wide: wide,
                      left: LatestFindingsCard(findings: summary.latestFindings),
                      right: _InputsCard(inputs: workspace.inputs),
                    ),
                  ] else ...[
                    if (summary != null && !job.isActive) ...[
                      const _NotScannedCard(),
                      const SizedBox(height: Spacing.l),
                    ],
                    _InputsCard(inputs: workspace.inputs),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

final class _Header extends StatelessWidget {
  final WorkspaceEntity workspace;
  final ScanSummaryEntity? summary;
  final ScanJobState job;
  final VoidCallback onAddFiles;
  final VoidCallback onAddFolder;
  final VoidCallback onScan;

  const _Header({
    required this.workspace,
    required this.summary,
    required this.job,
    required this.onAddFiles,
    required this.onAddFolder,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final lastScanAt = summary?.lastScanAt;
    final subtitle = lastScanAt != null
        ? l10n.overviewLastScan(workspace.inputs.length, Formatters.dateTime(lastScanAt, locale))
        : l10n.workspaceSummary(workspace.inputs.length, Formatters.dateTime(workspace.createdAt, locale));
    final hasInputs = workspace.inputs.isNotEmpty;
    final scanButton = FilledButton.icon(
      key: const Key('scan.start'),
      onPressed: hasInputs && !job.isActive ? onScan : null,
      icon: const Icon(Icons.manage_search, size: 18),
      label: Text(lastScanAt == null ? l10n.scanStart : l10n.scanRescan),
    );

    return Row(
      children: [
        Text(l10n.dashboardTabOverview, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(width: Spacing.m),
        Expanded(
          child: Text(subtitle, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
        ),
        const SizedBox(width: Spacing.s),
        MenuAnchor(
          menuChildren: [
            MenuItemButton(
              leadingIcon: const Icon(Icons.insert_drive_file_outlined, size: 18),
              onPressed: onAddFiles,
              child: Text(l10n.workspaceAddFiles),
            ),
            MenuItemButton(
              leadingIcon: const Icon(Icons.folder_outlined, size: 18),
              onPressed: onAddFolder,
              child: Text(l10n.workspaceAddFolder),
            ),
          ],
          builder: (context, controller, child) => OutlinedButton.icon(
            key: const Key('workspace.addInputs'),
            // Inputs are fixed while a scan runs.
            onPressed: job.isActive ? null : () => controller.isOpen ? controller.close() : controller.open(),
            icon: const Icon(Icons.add, size: 18),
            label: Text(l10n.workspaceAddInputs),
          ),
        ),
        const SizedBox(width: Spacing.s),
        if (hasInputs) scanButton else Tooltip(message: l10n.scanNoInputs, child: scanButton),
      ],
    );
  }
}

final class _StatCards extends StatelessWidget {
  final ScanSummaryEntity summary;
  final double width;

  const _StatCards({required this.summary, required this.width});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final status = Theme.of(context).extension<StatusTheme>()!;
    String n(int value) => Formatters.count(value, locale);

    final cards = [
      StatCard(
        key: const Key('overview.stat.archives'),
        label: l10n.overviewStatArchives,
        value: n(summary.archiveCount),
        subtitle: l10n.overviewStatArchivesUnique(n(summary.uniqueArchiveCount)),
      ),
      StatCard(
        key: const Key('overview.stat.classes'),
        label: l10n.overviewStatClasses,
        value: n(summary.classCount),
        subtitle: l10n.overviewStatClassesVersions(summary.classesByMajor.length),
      ),
      StatCard(
        key: const Key('overview.stat.nesting'),
        label: l10n.overviewStatNesting,
        value: n(summary.maxNesting),
        subtitle: l10n.overviewStatNestingLimit(ScanLimits.maxNestingDepth),
      ),
      StatCard(
        key: const Key('overview.stat.findings'),
        label: l10n.overviewStatFindings,
        value: n(summary.findingCount),
        subtitle: l10n.overviewStatFindingsSplit(n(summary.errorCount), n(summary.warningCount)),
        icon: summary.errorCount > 0
            ? Icons.error_outline
            : summary.warningCount > 0
            ? Icons.warning_amber_outlined
            : null,
        color: summary.errorCount > 0
            ? status.danger
            : summary.warningCount > 0
            ? status.warning
            : null,
      ),
    ];

    final columns = width >= WorkspaceOverview._wideLayout
        ? 4
        : width >= WorkspaceOverview._mediumLayout
        ? 2
        : 1;
    final cardWidth = (width - Spacing.m * (columns - 1)) / columns;
    return Wrap(
      spacing: Spacing.m,
      runSpacing: Spacing.m,
      children: [for (final card in cards) SizedBox(width: cardWidth, child: card)],
    );
  }
}

/// Two cards side by side on wide windows, stacked otherwise.
final class _Pair extends StatelessWidget {
  final bool wide;
  final Widget left;
  final Widget right;

  const _Pair({required this.wide, required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          left,
          const SizedBox(height: Spacing.l),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 7, child: left),
        const SizedBox(width: Spacing.l),
        Expanded(flex: 5, child: right),
      ],
    );
  }
}

final class _NotScannedCard extends StatelessWidget {
  const _NotScannedCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      key: const Key('overview.notScanned'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Spacing.l),
        child: Row(
          children: [
            Icon(Icons.manage_search, size: 32, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: Spacing.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.scanNotScannedTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: Spacing.xs),
                  Text(l10n.scanNotScannedMessage, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _InputsCard extends StatelessWidget {
  final List<WorkspaceInputEntity> inputs;

  const _InputsCard({required this.inputs});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return OverviewCard(
      title: l10n.workspaceInputsTitle,
      flush: true,
      child: inputs.isEmpty
          ? OverviewEmptyText(l10n.workspaceInputsEmpty)
          : Column(children: [for (final input in inputs) _InputTile(input: input)]),
    );
  }
}

final class _InputTile extends StatelessWidget {
  final WorkspaceInputEntity input;

  const _InputTile({required this.input});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDirectory = input.kind == InputKind.directory;

    return ListTile(
      dense: true,
      leading: Icon(isDirectory ? Icons.folder_outlined : Icons.insert_drive_file_outlined, size: 18),
      title: SelectableText(input.path, style: theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12)),
      trailing: Text(
        isDirectory ? l10n.workspaceInputKindDirectory : l10n.workspaceInputKindFile,
        style: theme.textTheme.bodySmall,
      ),
    );
  }
}
