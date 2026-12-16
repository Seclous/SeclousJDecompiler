import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_query.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/layout/domain/archive_list_mode.dart';
import 'package:seclous_jdecompiler/core/layout/state/archive_list_mode_provider.dart';
import 'package:seclous_jdecompiler/core/scan/domain/java_version.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/archive_kind_badge.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/resizable_pane.dart';

/// Archives tab (`mockups/d1-archives.html`): every archive of the workspace, nested (tree of
/// locations) or flat (unique archives, sortable), with a text filter and facets. Clicking a row
/// opens the archive.
final class ArchiveListView extends ConsumerStatefulWidget {
  final ValueChanged<ArchiveListItemEntity> onOpen;

  /// State to show (navigation history); `null` = the default list. Applied unless it is the one the view last
  /// reported through [onLocationChanged].
  final ArchiveListLocation? location;

  /// Reports a new state: a navigation when `navigation` is set (facets, sort, the first change of the
  /// text filter), otherwise an update of the current entry (further typing, expanded rows).
  final void Function(ArchiveListLocation location, {required bool navigation})? onLocationChanged;

  const ArchiveListView({required this.onOpen, this.location, this.onLocationChanged, super.key});

  @override
  ConsumerState<ArchiveListView> createState() => _ArchiveListViewState();
}

final class _ArchiveListViewState extends ConsumerState<ArchiveListView> {
  static const _facetsWidth = 220.0;
  static const _wideLayout = 980.0;
  static const rowHeight = 34.0;

  final _filter = TextEditingController();
  var _query = const ArchiveListQuery();
  var _sort = ArchiveSortColumn.name;
  var _ascending = true;

  /// Expanded locations in the nested view; `null` until the first data arrives (roots start expanded).
  Set<int>? _expanded;

  /// Last location reported to or applied from the parent.
  ArchiveListLocation? _reported;

  /// The last change was typing in the filter: further typing updates that history entry instead of adding one.
  var _typing = false;

  @override
  void initState() {
    super.initState();
    _apply(widget.location);
  }

  @override
  void didUpdateWidget(ArchiveListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final location = widget.location;
    if (identical(location, oldWidget.location) || (location != null && identical(location, _reported))) return;
    // Back / forward within the list.
    _apply(location);
  }

  /// Shows [location] (no setState: called from initState / didUpdateWidget).
  void _apply(ArchiveListLocation? location) {
    final l = location ?? const ArchiveListLocation();
    _query = l.query;
    _sort = l.sort;
    _ascending = l.ascending;
    _expanded = l.expanded == null ? null : {...l.expanded!};
    if (_filter.text != l.query.text) _filter.text = l.query.text;
    _reported = location;
    _typing = false;
  }

  void _report({required bool navigation}) {
    final location = ArchiveListLocation(
      query: _query,
      sort: _sort,
      ascending: _ascending,
      expanded: _expanded == null ? null : Set.unmodifiable(_expanded!),
    );
    _reported = location;
    widget.onLocationChanged?.call(location, navigation: navigation);
  }

  /// A change of what the list shows: a navigation.
  void _change(VoidCallback change) {
    setState(change);
    _typing = false;
    _report(navigation: true);
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _setQuery(ArchiveListQuery query) => _change(() => _query = query);

  /// Typing in the filter: one history entry per run of typing.
  void _setText(String text) {
    setState(() => _query = _query.copyWith(text: text));
    _report(navigation: !_typing);
    _typing = true;
  }

  /// Expanding / collapsing rows: remembered in the current history entry, not a navigation of its own.
  void _setExpanded(Set<int> expanded) {
    setState(() => _expanded = expanded);
    _report(navigation: false);
  }

  void _toggle<T>(Set<T> values, T value, ArchiveListQuery Function(Set<T>) update) {
    final next = {...values};
    if (!next.remove(value)) next.add(value);
    _setQuery(update(next));
  }

  void _sortBy(ArchiveSortColumn column) => _change(() {
    _ascending = _sort == column ? !_ascending : column == ArchiveSortColumn.name || column == ArchiveSortColumn.gav;
    _sort = column;
  });

  void _clearFilters() {
    _filter.clear();
    _setQuery(const ArchiveListQuery());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nested = ref.watch(archiveListModeProvider) == ArchiveListMode.nested;
    final state = ref.watch(archiveListProvider);
    final items = state.value;

    if (state.hasError && items == null) {
      return AppErrorView(error: state.error!, onRetry: () => ref.invalidate(archiveListProvider));
    }
    // `null` without an open, scanned workspace: the dashboard shows its own empty state then.
    if (items == null) return state.isLoading ? const Center(child: CircularProgressIndicator()) : const SizedBox();

    _expanded ??= {
      for (final item in items)
        if (item.depth == 0) item.locationId,
    };
    final facets = ArchiveListing.facets(items);
    final uniqueCount = ArchiveListing.unique(items).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _wideLayout;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Toolbar(
              filter: _filter,
              total: uniqueCount,
              nested: nested,
              onFilterChanged: _setText,
              onNestedChanged: (nested) => ref
                  .read(archiveListModeProvider.notifier)
                  .select(nested ? ArchiveListMode.nested : ArchiveListMode.flat),
              onExpandAll: () => _setExpanded(ArchiveListing.parents(items)),
              onCollapseAll: () => _setExpanded({}),
            ),
            const SizedBox(height: Spacing.m),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wide)
                    ResizablePane(
                      id: 'archives.facets',
                      side: PaneSide.left,
                      defaultWidth: _facetsWidth,
                      minWidth: 160,
                      maxWidth: constraints.maxWidth * 0.4,
                      child: _Facets(
                        facets: facets,
                        query: _query,
                        onToggleKind: (kind) => _toggle(_query.kinds, kind, (s) => _query.copyWith(kinds: s)),
                        onToggleJava: (major) =>
                            _toggle(_query.javaMajors, major, (s) => _query.copyWith(javaMajors: s)),
                        onToggleStatus: (status) => _toggle(_query.status, status, (s) => _query.copyWith(status: s)),
                        onClear: _query.isEmpty ? null : _clearFilters,
                      ),
                    ),
                  Expanded(child: _table(context, l10n, items)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _table(BuildContext context, AppLocalizations l10n, List<ArchiveListItemEntity> items) {
    final nested = ref.watch(archiveListModeProvider) == ArchiveListMode.nested;
    final List<_Row> rows;
    if (nested) {
      rows = [
        for (final r in ArchiveListing.nested(items, _query, expanded: _expanded!))
          _Row(item: r.item, depth: r.depth, hasChildren: r.hasChildren, expanded: r.expanded),
      ];
    } else {
      rows = [
        for (final item in ArchiveListing.flat(items, _query, sort: _sort, ascending: _ascending)) _Row(item: item),
      ];
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = _Column.visible(constraints.maxWidth);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeaderRow(
                columns: columns,
                sort: nested ? null : _sort,
                ascending: _ascending,
                onSort: nested ? null : _sortBy,
              ),
              const Divider(height: 1),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l10n.archivesNoMatch, style: Theme.of(context).textTheme.bodySmall),
                            TextButton(onPressed: _clearFilters, child: Text(l10n.archivesClearFilters)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        key: const Key('archives.list'),
                        itemCount: rows.length,
                        itemExtent: rowHeight,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          return _ArchiveRow(
                            row: row,
                            columns: columns,
                            onOpen: () => widget.onOpen(row.item),
                            onToggle: row.hasChildren
                                ? () {
                                    final id = row.item.locationId;
                                    final next = {..._expanded!};
                                    if (!next.remove(id)) next.add(id);
                                    _setExpanded(next);
                                  }
                                : null,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

final class _Row {
  final ArchiveListItemEntity item;
  final int depth;
  final bool hasChildren;
  final bool expanded;

  const _Row({required this.item, this.depth = 0, this.hasChildren = false, this.expanded = false});
}

/// Table columns; the less important ones are dropped on narrow windows.
enum _Column {
  name(ArchiveSortColumn.name, 0, flex: 4),
  gav(ArchiveSortColumn.gav, 860, flex: 3),
  classes(ArchiveSortColumn.classes, 0, width: 72),
  java(ArchiveSortColumn.java, 0, width: 64),
  size(ArchiveSortColumn.size, 560, width: 80),
  sha256(ArchiveSortColumn.sha256, 1080, width: 104),
  locations(ArchiveSortColumn.locations, 960, width: 76),
  findings(ArchiveSortColumn.findings, 660, width: 72);

  final ArchiveSortColumn sort;

  /// Minimum table width at which the column is shown.
  final double minTableWidth;
  final int flex;
  final double? width;

  const _Column(this.sort, this.minTableWidth, {this.flex = 0, this.width});

  static List<_Column> visible(double tableWidth) => [
    for (final c in values)
      if (tableWidth >= c.minTableWidth) c,
  ];

  bool get numeric => this != name && this != gav && this != sha256;

  String label(AppLocalizations l10n) => switch (this) {
    name => l10n.archivesColumnArchive,
    gav => l10n.archivesColumnGav,
    classes => l10n.overviewColumnClasses,
    java => l10n.overviewColumnJava,
    size => l10n.overviewColumnSize,
    sha256 => l10n.archivesColumnSha256,
    locations => l10n.overviewColumnLocations,
    findings => l10n.archivesColumnFindings,
  };

  Widget cell(Widget child) {
    final aligned = numeric ? Align(alignment: Alignment.centerRight, child: child) : child;
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
      child: aligned,
    );
    return width != null ? SizedBox(width: width, child: padded) : Expanded(flex: flex, child: padded);
  }
}

final class _HeaderRow extends StatelessWidget {
  final List<_Column> columns;
  final ArchiveSortColumn? sort;
  final bool ascending;
  final ValueChanged<ArchiveSortColumn>? onSort;

  const _HeaderRow({required this.columns, required this.sort, required this.ascending, required this.onSort});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600);
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          for (final c in columns)
            c.cell(
              InkWell(
                key: Key('archives.sort.${c.name}'),
                onTap: onSort == null ? null : () => onSort!(c.sort),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(c.label(l10n), style: style, overflow: TextOverflow.ellipsis),
                    ),
                    if (sort == c.sort)
                      Icon(ascending ? Icons.arrow_upward : Icons.arrow_downward, size: 12, semanticLabel: ''),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

final class _ArchiveRow extends StatelessWidget {
  final _Row row;
  final List<_Column> columns;
  final VoidCallback onOpen;
  final VoidCallback? onToggle;

  const _ArchiveRow({required this.row, required this.columns, required this.onOpen, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final muted = mono.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final item = row.item;

    Widget text(String value, {TextStyle? style}) =>
        Text(value, style: style ?? mono, maxLines: 1, overflow: TextOverflow.ellipsis);

    Widget content(_Column c) => switch (c) {
      _Column.name => Row(
        children: [
          SizedBox(width: row.depth * 16.0),
          SizedBox(
            width: 24,
            child: onToggle == null
                ? null
                : PopupOwner(
                    child: IconButton(
                      key: Key('archives.expand.${item.locationId}'),
                      padding: EdgeInsets.zero,
                      iconSize: 16,
                      tooltip: row.expanded ? l10n.commonCollapse : l10n.commonExpand,
                      icon: Icon(row.expanded ? Icons.expand_more : Icons.chevron_right),
                      onPressed: onToggle,
                    ),
                  ),
          ),
          ArchiveKindBadge(kind: item.kind, size: 16),
          const SizedBox(width: Spacing.s),
          Expanded(
            child: AppTooltip(
              message: '${item.path}\nSHA-256 ${item.sha256}',
              waitDuration: const Duration(milliseconds: 600),
              child: text(item.name, style: mono.copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      _Column.gav => text(item.coordinates?.toString() ?? '–', style: item.coordinates == null ? muted : mono),
      _Column.classes => text(Formatters.count(item.classCount, locale)),
      _Column.java => text(item.javaRange ?? '–'),
      _Column.size => text(Formatters.bytes(item.size, locale)),
      _Column.sha256 => text(
        '${item.sha256.substring(0, 4)}…${item.sha256.substring(item.sha256.length - 4)}',
        style: muted,
      ),
      _Column.locations => text(Formatters.count(item.locationCount, locale)),
      _Column.findings =>
        item.findingCount == 0
            ? const SizedBox.shrink()
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 14, color: status.danger),
                  const SizedBox(width: 2),
                  text(Formatters.count(item.findingCount, locale)),
                ],
              ),
    };

    return InkWell(
      key: Key('archives.row.${item.locationId}'),
      onTap: onOpen,
      mouseCursor: SystemMouseCursors.click,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: Row(children: [for (final c in columns) c.cell(content(c))]),
      ),
    );
  }
}

final class _Toolbar extends StatelessWidget {
  final TextEditingController filter;
  final int total;
  final bool nested;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<bool> onNestedChanged;
  final VoidCallback onExpandAll;
  final VoidCallback onCollapseAll;

  const _Toolbar({
    required this.filter,
    required this.total,
    required this.nested,
    required this.onFilterChanged,
    required this.onNestedChanged,
    required this.onExpandAll,
    required this.onCollapseAll,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Wrap(
      spacing: Spacing.m,
      runSpacing: Spacing.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          l10n.archivesTitleCount(Formatters.count(total, locale)),
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        SizedBox(
          width: 320,
          child: TextField(
            key: const Key('archives.filter'),
            controller: filter,
            onChanged: onFilterChanged,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.filter_list, size: 18),
              hintText: l10n.archivesFilterHint,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: [
            ButtonSegment(
              value: true,
              label: Text(l10n.archivesNested, key: const Key('archives.mode.nested')),
              icon: const Icon(Icons.account_tree_outlined, size: 16),
            ),
            ButtonSegment(
              value: false,
              label: Text(l10n.archivesFlat, key: const Key('archives.mode.flat')),
              icon: const Icon(Icons.view_list_outlined, size: 16),
            ),
          ],
          selected: {nested},
          onSelectionChanged: (s) => onNestedChanged(s.single),
        ),
        if (nested) ...[
          PopupOwner(
            child: IconButton(
              key: const Key('archives.expandAll'),
              tooltip: l10n.commonExpandAll,
              icon: const Icon(Icons.unfold_more, size: 20),
              onPressed: onExpandAll,
            ),
          ),
          PopupOwner(
            child: IconButton(
              key: const Key('archives.collapseAll'),
              tooltip: l10n.commonCollapseAll,
              icon: const Icon(Icons.unfold_less, size: 20),
              onPressed: onCollapseAll,
            ),
          ),
        ],
      ],
    );
  }
}

final class _Facets extends StatelessWidget {
  final ArchiveFacets facets;
  final ArchiveListQuery query;
  final ValueChanged<String> onToggleKind;
  final ValueChanged<int?> onToggleJava;
  final ValueChanged<ArchiveStatusFilter> onToggleStatus;
  final VoidCallback? onClear;

  const _Facets({
    required this.facets,
    required this.query,
    required this.onToggleKind,
    required this.onToggleJava,
    required this.onToggleStatus,
    required this.onClear,
  });

  static String statusLabel(ArchiveStatusFilter s, AppLocalizations l10n) => switch (s) {
    ArchiveStatusFilter.findings => l10n.archivesStatusFindings,
    ArchiveStatusFilter.duplicates => l10n.archivesStatusDuplicates,
    ArchiveStatusFilter.extracted => l10n.archivesStatusExtracted,
    ArchiveStatusFilter.signed => l10n.archivesStatusSigned,
    ArchiveStatusFilter.multiRelease => l10n.archivesStatusMultiRelease,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final kinds = facets.kinds.keys.toList()..sort();
    final majors = facets.javaMajors.keys.toList()..sort((a, b) => (a ?? -1).compareTo(b ?? -1));

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: Spacing.m, bottom: Spacing.xs),
      child: Text(title.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 0.6)),
    );

    Widget facet(Key key, String label, int count, bool selected, VoidCallback onTap) => InkWell(
      key: key,
      onTap: onTap,
      child: Row(
        children: [
          Checkbox(value: selected, onChanged: (_) => onTap(), visualDensity: VisualDensity.compact),
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          Text(Formatters.count(count, locale), style: theme.textTheme.bodySmall),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Spacing.m, 0, Spacing.m, Spacing.m),
        children: [
          section(l10n.archivesFacetType),
          for (final kind in kinds)
            facet(
              Key('archives.facet.kind.$kind'),
              kind.toUpperCase(),
              facets.kinds[kind]!,
              query.kinds.contains(kind),
              () => onToggleKind(kind),
            ),
          section(l10n.archivesFacetJava),
          for (final major in majors)
            facet(
              Key('archives.facet.java.$major'),
              major == null ? l10n.archivesNoClasses : l10n.archivesJavaVersion(JavaVersion.fromMajor(major)),
              facets.javaMajors[major]!,
              query.javaMajors.contains(major),
              () => onToggleJava(major),
            ),
          section(l10n.archivesFacetStatus),
          for (final s in ArchiveStatusFilter.values)
            facet(
              Key('archives.facet.status.${s.name}'),
              statusLabel(s, l10n),
              facets.status[s]!,
              query.status.contains(s),
              () => onToggleStatus(s),
            ),
          const SizedBox(height: Spacing.s),
          TextButton(
            key: const Key('archives.clearFilters'),
            onPressed: onClear,
            child: Text(l10n.archivesClearFilters),
          ),
        ],
      ),
    );
  }
}
