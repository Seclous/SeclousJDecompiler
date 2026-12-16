import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_query.dart';
import 'package:seclous_jdecompiler/core/findings/state/findings_provider.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_exception_message.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/copy_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/empty_state_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/middle_ellipsis_text.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/resizable_pane.dart';
import 'package:seclous_jdecompiler/presentation/findings/finding_labels.dart';

/// Opens the archive [sha256] (display path [path]) in the Archives tab.
typedef OpenFindingArchive = void Function(String sha256, String path);

/// Opens the class [entryName] of the archive [sha256] in the Archives tab's class view.
typedef OpenFindingClass = void Function(String sha256, String path, String entryName);

/// State of the Findings tab the navigation history restores (back / forward): filters and the selected finding.
final class FindingsLocation {
  final FindingQuery query;
  final int? selectedId;

  const FindingsLocation({this.query = const FindingQuery(), this.selectedId});
}

/// Findings tab (`mockups/d6-findings.html`, UI guidelines §9): all findings of every job, filtered by severity,
/// type and text, with a detail panel for the selected one.
final class FindingsPage extends ConsumerStatefulWidget {
  final OpenFindingArchive onOpenArchive;
  final OpenFindingClass onOpenClass;

  /// State to show (navigation history); `null` = no filter, nothing selected. Applied unless it is the one the page
  /// last reported through [onLocationChanged].
  final FindingsLocation? location;

  /// Reports a new state: a navigation when `navigation` is set (severity / type, selection, the first change of the
  /// text filter), otherwise an update of the current entry (further typing).
  final void Function(FindingsLocation location, {required bool navigation})? onLocationChanged;

  const FindingsPage({
    required this.onOpenArchive,
    required this.onOpenClass,
    this.location,
    this.onLocationChanged,
    super.key,
  });

  /// Below this width the detail panel goes below the table instead of beside it.
  static const sidePanelMinWidth = 760.0;

  /// Below this table width the *Job* and *Time* columns are hidden.
  static const allColumnsMinWidth = 640.0;

  @override
  ConsumerState<FindingsPage> createState() => _FindingsPageState();
}

final class _FindingsPageState extends ConsumerState<FindingsPage> {
  final _filter = TextEditingController();
  var _query = const FindingQuery();
  int? _selectedId;

  /// Last location reported to or applied from the parent.
  FindingsLocation? _reported;

  /// The last change was typing in the filter: further typing updates that history entry instead of adding one.
  var _typing = false;

  @override
  void initState() {
    super.initState();
    _apply(widget.location);
  }

  @override
  void didUpdateWidget(FindingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final location = widget.location;
    if (identical(location, oldWidget.location) || (location != null && identical(location, _reported))) return;
    // Back / forward within the tab.
    _apply(location);
  }

  /// Shows [location] (no setState: called from initState / didUpdateWidget).
  void _apply(FindingsLocation? location) {
    _query = location?.query ?? const FindingQuery();
    _selectedId = location?.selectedId;
    if (_filter.text != _query.text) _filter.text = _query.text;
    _reported = location;
    _typing = false;
  }

  void _report({required bool navigation}) {
    final location = FindingsLocation(query: _query, selectedId: _selectedId);
    _reported = location;
    widget.onLocationChanged?.call(location, navigation: navigation);
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  /// Another filter: a navigation; typing in the text filter is one per run of typing.
  void _setQuery(FindingQuery query) {
    final typing = query.text != _query.text && query.severity == _query.severity && query.type == _query.type;
    setState(() => _query = query);
    _report(navigation: !(typing && _typing));
    _typing = typing;
  }

  void _select(int id) {
    if (id == _selectedId) return;
    setState(() => _selectedId = id);
    _typing = false;
    _report(navigation: true);
  }

  void _clearFilter() {
    _filter.clear();
    setState(() => _query = const FindingQuery());
    _typing = false;
    _report(navigation: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(findingsProvider);
    final items = state.value;

    if (state.hasError && items == null) {
      return AppErrorView(error: state.error!, onRetry: () => ref.invalidate(findingsProvider));
    }
    if (!state.hasValue) return const Center(child: CircularProgressIndicator());
    // No workspace open (the dashboard doesn't show the page then).
    if (items == null) return const SizedBox.shrink();
    if (items.isEmpty) {
      return EmptyStateView(
        key: const Key('findings.empty'),
        icon: Icons.check_circle_outline,
        title: l10n.findingsEmptyTitle,
        message: l10n.findingsEmptyMessage,
      );
    }

    String messageOf(FindingItemEntity item) => appExceptionMessage(item.finding.problem, l10n);
    final counts = FindingCounts.of(items, severity: _query.severity);
    final shown = _query.apply(items, messageOf);
    final selected = shown.where((i) => i.id == _selectedId).firstOrNull;

    final table = _FindingsTable(
      items: shown,
      total: items.length,
      selectedId: selected?.id,
      onSelect: (item) => _select(item.id),
      onClearFilter: _clearFilter,
    );
    final detail = _FindingDetail(item: selected, onOpenArchive: widget.onOpenArchive, onOpenClass: widget.onOpenClass);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Spacing.m),
        _Filters(controller: _filter, query: _query, counts: counts, onChanged: _setQuery),
        const SizedBox(height: Spacing.m),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < FindingsPage.sidePanelMinWidth) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: table),
                    const SizedBox(height: Spacing.m),
                    Expanded(flex: 2, child: detail),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: table),
                  ResizablePane(
                    id: 'findings.detail',
                    side: PaneSide.right,
                    defaultWidth: 380,
                    minWidth: 260,
                    maxWidth: constraints.maxWidth * 0.4,
                    child: detail,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Text filter, severity chips and type chips.
final class _Filters extends StatelessWidget {
  final TextEditingController controller;
  final FindingQuery query;
  final FindingCounts counts;
  final ValueChanged<FindingQuery> onChanged;

  const _Filters({required this.controller, required this.query, required this.counts, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(int value) => Formatters.count(value, locale);

    Widget chip(Key key, String label, bool selected, VoidCallback onTap) => ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onTap(),
    );

    final severity = query.severity;
    final type = query.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Spacing.s,
          runSpacing: Spacing.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: TextField(
                key: const Key('findings.filter'),
                controller: controller,
                decoration: InputDecoration(
                  hintText: l10n.findingsFilterHint,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  isDense: true,
                ),
                onChanged: (text) => onChanged(query.copyWith(text: text)),
              ),
            ),
            chip(
              const Key('findings.severity.all'),
              l10n.findingsSeverityAll(n(counts.total)),
              severity == null,
              () => onChanged(query.copyWith(severity: () => null)),
            ),
            chip(
              const Key('findings.severity.error'),
              l10n.findingsSeverityErrors(n(counts.errors)),
              severity == FindingSeverity.error,
              () => onChanged(query.copyWith(severity: () => FindingSeverity.error)),
            ),
            chip(
              const Key('findings.severity.warning'),
              l10n.findingsSeverityWarnings(n(counts.warnings)),
              severity == FindingSeverity.warning,
              () => onChanged(query.copyWith(severity: () => FindingSeverity.warning)),
            ),
          ],
        ),
        const SizedBox(height: Spacing.s),
        Wrap(
          spacing: Spacing.s,
          runSpacing: Spacing.s,
          children: [
            chip(
              const Key('findings.type.all'),
              l10n.findingsTypeAll,
              type == null,
              () => onChanged(query.copyWith(type: () => null)),
            ),
            for (final MapEntry(key: t, value: count) in counts.byType.entries)
              chip(
                Key('findings.type.${t.name}'),
                l10n.findingsTypeChip(t.label(l10n), n(count)),
                type == t,
                () => onChanged(query.copyWith(type: () => type == t ? null : t)),
              ),
            // A selected type no other finding of the severity has: keep it visible so it can be cleared.
            if (type != null && !counts.byType.containsKey(type))
              chip(
                Key('findings.type.${type.name}'),
                l10n.findingsTypeChip(type.label(l10n), n(0)),
                true,
                () => onChanged(query.copyWith(type: () => null)),
              ),
          ],
        ),
      ],
    );
  }
}

final class _FindingsTable extends StatelessWidget {
  final List<FindingItemEntity> items;
  final int total;
  final int? selectedId;
  final ValueChanged<FindingItemEntity> onSelect;
  final VoidCallback onClearFilter;

  const _FindingsTable({
    required this.items,
    required this.total,
    required this.selectedId,
    required this.onSelect,
    required this.onClearFilter,
  });

  static const rowHeight = 36.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final header = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Card(
      key: const Key('findings.table'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final allColumns = constraints.maxWidth >= FindingsPage.allColumnsMinWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RowLayout(
                allColumns: allColumns,
                severity: Text(l10n.findingsColumnSeverity, style: header),
                type: Text(l10n.findingsColumnType, style: header),
                item: Text(l10n.findingsColumnItem, style: header),
                job: Text(l10n.findingsColumnJob, style: header),
                time: Text(l10n.findingsColumnTime, style: header),
              ),
              const Divider(height: 1),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l10n.findingsNoMatch, key: const Key('findings.noMatch')),
                            const SizedBox(height: Spacing.s),
                            TextButton(
                              key: const Key('findings.clearFilter'),
                              onPressed: onClearFilter,
                              child: Text(l10n.findingsClearFilter),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        key: const Key('findings.list'),
                        itemExtent: rowHeight,
                        itemCount: items.length,
                        itemBuilder: (context, index) => _FindingTableRow(
                          item: items[index],
                          allColumns: allColumns,
                          selected: items[index].id == selectedId,
                          onTap: () => onSelect(items[index]),
                        ),
                      ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
                child: Text(
                  l10n.findingsShown(Formatters.count(items.length, locale), Formatters.count(total, locale)),
                  key: const Key('findings.shown'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Column widths of the findings table (header and rows).
final class _RowLayout extends StatelessWidget {
  final bool allColumns;
  final Widget severity;
  final Widget type;
  final Widget item;
  final Widget job;
  final Widget time;

  const _RowLayout({
    required this.allColumns,
    required this.severity,
    required this.type,
    required this.item,
    required this.job,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
      child: Row(
        children: [
          SizedBox(width: 96, child: severity),
          const SizedBox(width: Spacing.s),
          SizedBox(width: 180, child: type),
          const SizedBox(width: Spacing.s),
          Expanded(child: item),
          if (allColumns) ...[
            const SizedBox(width: Spacing.s),
            SizedBox(width: 110, child: job),
            const SizedBox(width: Spacing.s),
            SizedBox(width: 130, child: time),
          ],
        ],
      ),
    );
  }
}

final class _FindingTableRow extends StatelessWidget {
  final FindingItemEntity item;
  final bool allColumns;
  final bool selected;
  final VoidCallback onTap;

  const _FindingTableRow({required this.item, required this.allColumns, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final small = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface);
    final code = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);

    return Material(
      color: selected ? theme.colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha) : Colors.transparent,
      child: InkWell(
        key: Key('findings.row.${item.id}'),
        onTap: onTap,
        child: _RowLayout(
          allColumns: allColumns,
          severity: _SeverityLabel(severity: item.severity),
          type: Text(item.type.label(l10n), style: small, maxLines: 1, overflow: TextOverflow.ellipsis),
          item: MiddleEllipsisText(item.path, style: code),
          job: Text(item.job.label(l10n), style: small, maxLines: 1, overflow: TextOverflow.ellipsis),
          time: Text(
            Formatters.dateTime(item.finding.createdAt, locale),
            style: small,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

final class _SeverityLabel extends StatelessWidget {
  final FindingSeverity severity;

  const _SeverityLabel({required this.severity});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final isError = severity == FindingSeverity.error;
    return Row(
      children: [
        Icon(
          isError ? Icons.error_outline : Icons.warning_amber_outlined,
          size: 16,
          color: isError ? status.danger : status.warning,
        ),
        const SizedBox(width: Spacing.xs),
        Flexible(
          child: Text(
            isError ? l10n.findingSeverityError : l10n.findingSeverityWarning,
            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Detail panel of the selected finding: message, facts, technical details, actions.
final class _FindingDetail extends StatelessWidget {
  final FindingItemEntity? item;
  final OpenFindingArchive onOpenArchive;
  final OpenFindingClass onOpenClass;

  const _FindingDetail({required this.item, required this.onOpenArchive, required this.onOpenClass});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final item = this.item;

    return Card(
      key: const Key('findings.detail'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: item == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(Spacing.l),
                child: Text(
                  l10n.findingsSelectHint,
                  key: const Key('findings.detail.hint'),
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _DetailContent(
              // A new finding starts with the technical details collapsed.
              key: ValueKey(item.id),
              item: item,
              onOpenArchive: onOpenArchive,
              onOpenClass: onOpenClass,
            ),
    );
  }
}

final class _DetailContent extends StatelessWidget {
  final FindingItemEntity item;
  final OpenFindingArchive onOpenArchive;
  final OpenFindingClass onOpenClass;

  const _DetailContent({required this.item, required this.onOpenArchive, required this.onOpenClass, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final status = theme.extension<StatusTheme>()!;
    final code = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final isError = item.severity == FindingSeverity.error;
    final sha256 = item.archiveSha256;
    final archivePath = item.archivePath;
    final classEntry = item.classEntry;
    final detail = item.finding.detail;

    Widget field(String label, Widget value, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: Spacing.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          Expanded(child: value),
          ?trailing,
        ],
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Spacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.findingsDetailTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: Spacing.m),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.warning_amber_outlined,
                size: 20,
                color: isError ? status.danger : status.warning,
              ),
              const SizedBox(width: Spacing.s),
              Expanded(
                child: SelectableText(
                  appExceptionMessage(item.finding.problem, l10n),
                  key: const Key('findings.detail.message'),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.l),
          field(l10n.findingsDetailSeverity, _SeverityLabel(severity: item.severity)),
          field(l10n.findingsDetailType, Text(item.type.label(l10n), style: theme.textTheme.bodySmall)),
          field(
            l10n.findingsDetailPath,
            SelectableText(item.path, key: const Key('findings.detail.path'), style: code),
            trailing: CopyButton(value: item.path, tooltip: l10n.archiveCopyPath),
          ),
          if (archivePath != null && archivePath != item.path)
            field(l10n.findingsDetailArchive, SelectableText(archivePath, style: code)),
          if (sha256 != null)
            field(
              l10n.findingsDetailSha256,
              Text(
                '${sha256.substring(0, math.min(12, sha256.length))}…',
                key: const Key('findings.detail.sha256'),
                style: code,
              ),
              trailing: CopyButton(value: sha256, tooltip: l10n.archiveCopySha256),
            ),
          field(
            l10n.findingsDetailJob,
            Text(
              '${item.job.label(l10n)} · ${Formatters.dateTime(item.finding.createdAt, locale)}',
              style: theme.textTheme.bodySmall,
            ),
          ),
          if (detail != null && detail.isNotEmpty)
            Theme(
              // No divider lines above/below the expanded tile.
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: const Key('findings.detail.technical'),
                title: Text(l10n.findingsDetailTechnical, style: theme.textTheme.bodySmall),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: Spacing.s),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                dense: true,
                children: [SelectableText(detail, key: const Key('findings.detail.technicalText'), style: code)],
              ),
            ),
          const SizedBox(height: Spacing.m),
          if (sha256 != null && archivePath == null)
            Text(
              l10n.findingsArchiveGone,
              key: const Key('findings.detail.archiveGone'),
              style: theme.textTheme.bodySmall,
            )
          else if (sha256 != null && archivePath != null)
            Wrap(
              spacing: Spacing.s,
              runSpacing: Spacing.s,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('findings.openArchive'),
                  onPressed: () => onOpenArchive(sha256, archivePath),
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: Text(l10n.findingsOpenArchive),
                ),
                if (classEntry != null)
                  FilledButton.tonalIcon(
                    key: const Key('findings.openClass'),
                    onPressed: () => onOpenClass(sha256, archivePath, classEntry),
                    icon: const Icon(Icons.data_object, size: 18),
                    label: Text(l10n.findingsOpenClass),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
