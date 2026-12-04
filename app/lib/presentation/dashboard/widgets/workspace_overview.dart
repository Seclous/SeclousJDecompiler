import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_summary_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/extraction/domain/extraction_summary_entity.dart';
import 'package:seclous_jdecompiler/core/extraction/state/extraction_provider.dart';
import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_usecases.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/decompilation_cards.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/extraction_cards.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/java_version_chart.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/largest_archives_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/latest_findings_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/scan_job_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/stat_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/xref_cards.dart';

/// Overview tab of an open workspace (UI guidelines §9, `mockups/3-dashboard.html`): header with
/// *Add inputs*, *Scan* and *Extract*, the running job, stat cards, the extraction state, classes by Java
/// version, largest archives, latest findings and the inputs. Scan and extraction never run at the same
/// time (the scan replaces the inventory the extraction reads).
final class WorkspaceOverview extends StatelessWidget {
  final WorkspaceEntity workspace;

  /// Stored scan results (`null` while loading or on error).
  final ScanSummaryEntity? summary;
  final Object? summaryError;
  final ScanJobState job;

  /// Stored extraction state (`null` while loading or on error).
  final ExtractionSummaryEntity? extraction;
  final ExtractionJobState extractionJob;

  /// Stored decompilation state (`null` while loading or on error).
  final DecompilationSummaryEntity? decompilation;
  final DecompileJobState decompileJob;

  /// Stored index state (`null` while loading or on error).
  final XrefSummaryEntity? xref;
  final XrefJobState xrefJob;
  final VoidCallback onAddFiles;
  final VoidCallback onAddFolder;
  final VoidCallback onScan;
  final VoidCallback onCancelScan;
  final VoidCallback onExtract;
  final VoidCallback onCancelExtract;
  final VoidCallback onDecompile;
  final VoidCallback onCancelDecompile;
  final VoidCallback onIndex;
  final VoidCallback onCancelIndex;
  final VoidCallback onRetrySummary;

  /// Opens an archive in the Archives tab / shows the tab (`null` hides the links).
  final ValueChanged<ArchiveSummaryEntity>? onOpenArchive;
  final VoidCallback? onShowAllArchives;
  final VoidCallback? onShowAllFindings;

  const WorkspaceOverview({
    required this.workspace,
    required this.summary,
    required this.job,
    required this.extraction,
    required this.extractionJob,
    required this.decompilation,
    required this.decompileJob,
    required this.onAddFiles,
    required this.onAddFolder,
    required this.onScan,
    required this.onCancelScan,
    required this.onExtract,
    required this.onCancelExtract,
    required this.onDecompile,
    required this.onCancelDecompile,
    required this.onRetrySummary,
    this.xref,
    this.xrefJob = const XrefJobState(),
    this.onIndex = _noop,
    this.onCancelIndex = _noop,
    this.summaryError,
    this.onOpenArchive,
    this.onShowAllArchives,
    this.onShowAllFindings,
    super.key,
  });

  static void _noop() {}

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
          extraction: extraction,
          extractionJob: extractionJob,
          decompilation: decompilation,
          decompileJob: decompileJob,
          xref: xref,
          xrefJob: xrefJob,
          onAddFiles: onAddFiles,
          onAddFolder: onAddFolder,
          onScan: onScan,
          onExtract: onExtract,
          onDecompile: onDecompile,
          onIndex: onIndex,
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
                  if (extractionJob.isActive) ...[
                    ExtractionJobCard(
                      progress: extractionJob.progress,
                      startedAt: extractionJob.startedAt ?? DateTime.now(),
                      cancelling: extractionJob.status == ExtractionJobStatus.cancelling,
                      onCancel: onCancelExtract,
                    ),
                    const SizedBox(height: Spacing.l),
                  ],
                  if (decompileJob.isActive) ...[
                    DecompileJobCard(
                      progress: decompileJob.progress,
                      startedAt: decompileJob.startedAt ?? DateTime.now(),
                      cancelling: decompileJob.status == DecompileJobStatus.cancelling,
                      onCancel: onCancelDecompile,
                    ),
                    const SizedBox(height: Spacing.l),
                  ],
                  if (xrefJob.isActive) ...[
                    XrefJobCard(
                      progress: xrefJob.progress,
                      startedAt: xrefJob.startedAt ?? DateTime.now(),
                      cancelling: xrefJob.status == XrefJobStatus.cancelling,
                      onCancel: onCancelIndex,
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
                    if (extraction case final extraction? when !extractionJob.isActive) ...[
                      ExtractionStatusCard(summary: extraction),
                      const SizedBox(height: Spacing.l),
                    ],
                    if (decompilation case final decompilation? when !decompileJob.isActive) ...[
                      DecompilationStatusCard(summary: decompilation),
                      const SizedBox(height: Spacing.l),
                    ],
                    if (xref case final xref? when !xrefJob.isActive) ...[
                      XrefStatusCard(summary: xref),
                      const SizedBox(height: Spacing.l),
                    ],
                    _Pair(
                      wide: wide,
                      left: LargestArchivesCard(
                        archives: summary.largestArchives,
                        onOpen: onOpenArchive,
                        onShowAll: onShowAllArchives,
                      ),
                      right: JavaVersionChart(classesByMajor: summary.classesByMajor),
                    ),
                    const SizedBox(height: Spacing.l),
                    _Pair(
                      wide: wide,
                      left: LatestFindingsCard(findings: summary.latestFindings, onShowAll: onShowAllFindings),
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
  final ExtractionSummaryEntity? extraction;
  final ExtractionJobState extractionJob;
  final DecompilationSummaryEntity? decompilation;
  final DecompileJobState decompileJob;
  final XrefSummaryEntity? xref;
  final XrefJobState xrefJob;
  final VoidCallback onAddFiles;
  final VoidCallback onAddFolder;
  final VoidCallback onScan;
  final VoidCallback onExtract;
  final VoidCallback onDecompile;
  final VoidCallback onIndex;

  const _Header({
    required this.workspace,
    required this.summary,
    required this.job,
    required this.extraction,
    required this.extractionJob,
    required this.decompilation,
    required this.decompileJob,
    required this.xref,
    required this.xrefJob,
    required this.onAddFiles,
    required this.onAddFolder,
    required this.onScan,
    required this.onExtract,
    required this.onDecompile,
    required this.onIndex,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final lastScanAt = summary?.lastScanAt;
    final subtitle = lastScanAt != null
        ? l10n.overviewLastScan(workspace.inputs.length, Formatters.dateTime(lastScanAt, locale))
        : l10n.workspaceSummary(workspace.inputs.length, Formatters.dateTime(workspace.createdAt, locale));
    final hasInputs = workspace.inputs.isNotEmpty;
    // The scan replaces the inventory that extraction and decompilation read.
    final busy = job.isActive || extractionJob.isActive || decompileJob.isActive || xrefJob.isActive;
    final canIndex = lastScanAt != null && (xref?.hasPending ?? false);
    final indexUnavailable = job.isActive || xrefJob.isActive
        ? l10n.xrefBusy
        : canIndex
        ? null
        : lastScanAt == null
        ? l10n.xrefNotScanned
        : xref == null
        ? null
        : l10n.xrefAllDone;
    final scanButton = FilledButton.icon(
      key: const Key('scan.start'),
      onPressed: hasInputs && !busy ? onScan : null,
      icon: const Icon(Icons.manage_search, size: 18),
      label: Text(lastScanAt == null ? l10n.scanStart : l10n.scanRescan),
    );
    final canExtract = lastScanAt != null && (extraction?.hasPending ?? false);
    final extractUnavailable = busy || canExtract
        ? null
        : lastScanAt == null
        ? l10n.extractNotScanned
        : extraction == null
        ? null
        : l10n.extractAllDone;
    final canDecompile = lastScanAt != null && (decompilation?.hasPending ?? false);
    final decompileUnavailable = job.isActive || decompileJob.isActive
        ? l10n.decompileBusy
        : canDecompile
        ? null
        : lastScanAt == null
        ? l10n.decompileNotScanned
        : decompilation == null
        ? null
        : l10n.decompileAllDone;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Narrow windows / long labels: the secondary actions shrink to icons (label in the tooltip).
        final compact =
            constraints.maxWidth <
            _labeledWidth(context, [
              l10n.dashboardTabOverview,
              l10n.workspaceAddInputs,
              l10n.extractStart,
              l10n.decompileStart,
              l10n.xrefStart,
              lastScanAt == null ? l10n.scanStart : l10n.scanRescan,
            ]);

        Widget secondary({
          required Key key,
          required IconData icon,
          required String label,
          required VoidCallback? onPressed,
          String? unavailable,
        }) {
          final button = compact
              ? OutlinedButton(
                  key: key,
                  onPressed: onPressed,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
                    minimumSize: const Size(40, 40),
                  ),
                  child: Icon(icon, size: 18, semanticLabel: label),
                )
              : OutlinedButton.icon(key: key, onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));
          final tooltip = unavailable ?? (compact ? label : null);
          return tooltip == null ? button : AppTooltip(message: tooltip, child: button);
        }

        return _row(
          context,
          subtitle: subtitle,
          addInputs: (controller) => secondary(
            key: const Key('workspace.addInputs'),
            icon: Icons.add,
            label: l10n.workspaceAddInputs,
            // Inputs are fixed while a job runs.
            onPressed: busy ? null : () => controller.isOpen ? controller.close() : controller.open(),
          ),
          extractButton: secondary(
            key: const Key('extract.start'),
            icon: Icons.unarchive_outlined,
            label: l10n.extractStart,
            onPressed: canExtract && !busy ? onExtract : null,
            unavailable: extractUnavailable,
          ),
          decompileButton: secondary(
            key: const Key('decompile.start'),
            icon: Icons.code,
            label: l10n.decompileStart,
            onPressed: canDecompile && !job.isActive && !decompileJob.isActive ? onDecompile : null,
            unavailable: decompileUnavailable,
          ),
          indexButton: secondary(
            key: const Key('xref.start'),
            icon: Icons.hub_outlined,
            label: l10n.xrefStart,
            onPressed: canIndex && !job.isActive && !xrefJob.isActive ? onIndex : null,
            unavailable: indexUnavailable,
          ),
          scanButton: hasInputs ? scanButton : AppTooltip(message: l10n.scanNoInputs, child: scanButton),
        );
      },
    );
  }

  /// Minimum width of the subtitle before the actions collapse to icons.
  static const _subtitleMinWidth = 160.0;

  /// Upper bound of the width the header needs with labeled buttons: the title (first label), the minimum
  /// subtitle and one button per remaining label (M3 icon button: 16 + 18 icon + 8 gap + label + 24).
  static double _labeledWidth(BuildContext context, List<String> labels) {
    final theme = Theme.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    double measure(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    var width =
        measure(labels.first, theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)) +
        Spacing.m +
        _subtitleMinWidth;
    for (final label in labels.skip(1)) {
      width += Spacing.s + 16 + 18 + 8 + 24 + measure(label, theme.textTheme.labelLarge);
    }
    return width;
  }

  Widget _row(
    BuildContext context, {
    required String subtitle,
    required Widget Function(MenuController controller) addInputs,
    required Widget extractButton,
    required Widget decompileButton,
    required Widget indexButton,
    required Widget scanButton,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(l10n.dashboardTabOverview, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(width: Spacing.m),
        Expanded(
          child: Text(subtitle, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
        ),
        const SizedBox(width: Spacing.s),
        PopupOwner(
          child: MenuAnchor(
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
            builder: (context, controller, child) => addInputs(controller),
          ),
        ),
        const SizedBox(width: Spacing.s),
        extractButton,
        const SizedBox(width: Spacing.s),
        decompileButton,
        const SizedBox(width: Spacing.s),
        indexButton,
        const SizedBox(width: Spacing.s),
        scanButton,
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
