import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_detail_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/archive_dependencies_tab.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/archive_nav.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/entry_tree_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/archive_kind_badge.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/copy_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/finding_row.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/middle_ellipsis_text.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/stat_card.dart';

/// Archive detail (`mockups/d2-archive-detail.html`, F3.1): header with GAV and tags, stat cards and
/// the sub-tabs Overview · Packages · Classes · Files · Nested archives · Dependencies (F6.3) · Findings.
/// A package (overview card or *Packages* tab) opens the *Classes* tab with that package expanded and
/// scrolled into view.
final class ArchiveDetailView extends ConsumerStatefulWidget {
  final ArchiveDetailRoute route;

  /// Opens the archives list (first breadcrumb segment).
  final VoidCallback onOpenRoot;
  final VoidCallback? Function(String prefix) onOpenPrefix;
  final void Function(String sha256, String path) onOpenArchive;
  final ValueChanged<ArchivesRoute> onOpen;

  /// Opens Find in Files scoped to this archive (F7.2); without it, the button is hidden.
  final VoidCallback? onFindInArchive;

  /// Sub-tab to show (navigation history); `null` = the overview. A new value is applied unless it is the
  /// one the view last reported through [onLocationChanged].
  final ArchiveDetailLocation? location;

  /// Reports another sub-tab or an opened package: a navigation (back / forward returns to it).
  final ValueChanged<ArchiveDetailLocation>? onLocationChanged;

  const ArchiveDetailView({
    required this.route,
    required this.onOpenRoot,
    required this.onOpenPrefix,
    required this.onOpenArchive,
    required this.onOpen,
    this.location,
    this.onFindInArchive,
    this.onLocationChanged,
    super.key,
  });

  @override
  ConsumerState<ArchiveDetailView> createState() => _ArchiveDetailViewState();
}

final class _ArchiveDetailViewState extends ConsumerState<ArchiveDetailView> with SingleTickerProviderStateMixin {
  static const _tabKeys = ['overview', 'packages', 'classes', 'files', 'nested', 'dependencies', 'findings'];

  late final _tabs = TabController(length: _tabKeys.length, vsync: this, initialIndex: widget.location?.tab ?? 0);

  /// Last location reported to or applied from the parent.
  late ArchiveDetailLocation? _reported = widget.location;

  /// Package last opened from the overview card or the *Packages* tab, revealed in the *Classes* tree.
  late EntryTreeReveal? _package = _revealOf(widget.location?.package);

  static EntryTreeReveal? _revealOf(String? package) =>
      package == null ? null : EntryTreeReveal(EntryTree.packageKey(package));

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_reportTab);
  }

  @override
  void didUpdateWidget(ArchiveDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final location = widget.location;
    if (identical(location, oldWidget.location) || (location != null && identical(location, _reported))) return;
    // Back / forward within this view: the sub-tab, and the package revealed again.
    _reported = location;
    _package = _revealOf(location?.package);
    _tabs.index = location?.tab ?? 0;
  }

  /// Another sub-tab (tab bar, swipe, links between the tabs) is a navigation; the package stays only on *Classes*.
  void _reportTab() {
    if (_tabs.indexIsChanging || _tabs.index == (_reported?.tab ?? 0)) return;
    _report(ArchiveDetailLocation(_tabs.index, package: _tabs.index == _classesTab ? _reported?.package : null));
  }

  void _report(ArchiveDetailLocation location) {
    _reported = location;
    widget.onLocationChanged?.call(location);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  static final _classesTab = _tabKeys.indexOf('classes');

  void _showTab(String key) => _tabs.animateTo(_tabKeys.indexOf(key));

  /// The *Classes* tab with [name] revealed: one navigation (reported before the tab switch, which then is no
  /// change of its own).
  void _openPackage(String name) {
    setState(() => _package = _revealOf(name));
    _report(ArchiveDetailLocation(_classesTab, package: name));
    _showTab('classes');
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final onOpen = widget.onOpen;
    final onOpenArchive = widget.onOpenArchive;
    final l10n = context.l10n;
    final detailState = ref.watch(archiveDetailProvider(route.sha256));
    final contentState = ref.watch(archiveContentProvider(route.sha256));
    final detail = detailState.value;

    final header = <Widget>[
      ArchivePathBreadcrumb(onOpenRoot: widget.onOpenRoot, path: route.path, onOpenPrefix: widget.onOpenPrefix),
    ];

    if (detail == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...header,
          Expanded(
            child: detailState.hasError
                ? AppErrorView(
                    error: detailState.error!,
                    onRetry: () => ref.invalidate(archiveDetailProvider(route.sha256)),
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    final content = contentState.value;
    Widget withContent(Widget Function(ArchiveContentEntity content) builder) {
      if (content != null) return builder(content);
      if (contentState.hasError) {
        return AppErrorView(
          error: contentState.error!,
          onRetry: () => ref.invalidate(archiveContentProvider(route.sha256)),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    void openEntry(ArchiveEntryEntity entry) {
      if (entry.isClass) {
        onOpen(ClassViewRoute(sha256: route.sha256, path: route.path, entry: entry));
        return;
      }
      final nested = detail.nested.where((n) => n.entryName == entry.name).firstOrNull;
      if (nested != null) {
        onOpenArchive(nested.sha256, nested.path);
      } else {
        onOpen(EntryRoute(sha256: route.sha256, path: route.path, entry: entry));
      }
    }

    final labels = {
      'overview': l10n.archiveTabOverview,
      'packages': content == null ? l10n.archivePackagesTitle : l10n.archiveTabPackages(content.packages.length),
      'classes': l10n.archiveTabClasses(detail.classCount),
      'files': l10n.archiveTabFiles(detail.entryCount),
      'nested': l10n.archiveTabNested(detail.nested.length),
      'dependencies': l10n.archiveTabDependencies,
      'findings': l10n.archiveTabFindings(detail.findings.length),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...header,
        const SizedBox(height: Spacing.s),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Header(route: route, detail: detail, content: content),
            ),
            if (widget.onFindInArchive case final find?) ...[
              const SizedBox(width: Spacing.s),
              PopupOwner(
                child: AppTooltip(
                  message: context.l10n.archiveFindInArchiveTooltip,
                  child: OutlinedButton.icon(
                    key: const Key('archive.find'),
                    onPressed: find,
                    icon: const Icon(Icons.manage_search, size: 18),
                    label: Text(context.l10n.archiveFindInArchive),
                  ),
                ),
              ),
            ],
            if (detail.classCount > 0) ...[
              const SizedBox(width: Spacing.s),
              _DecompileArchiveAction(sha256: route.sha256),
            ],
          ],
        ),
        const SizedBox(height: Spacing.m),
        _Stats(detail: detail, content: content),
        const SizedBox(height: Spacing.m),
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [for (final key in _tabKeys) Tab(key: Key('archive.tab.$key'), text: labels[key], height: 36)],
        ),
        const Divider(height: 1),
        const SizedBox(height: Spacing.m),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              withContent(
                (c) => _OverviewTab(
                  detail: detail,
                  content: c,
                  onOpenPackage: _openPackage,
                  onShowAllPackages: () => _showTab('packages'),
                ),
              ),
              withContent((c) => _PackagesTab(content: c, onOpen: _openPackage)),
              withContent(
                (c) => Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: EntryTreeView(
                    keyPrefix: 'archive.classes',
                    tree: EntryTree.classes(c.entries),
                    onOpen: openEntry,
                    reveal: _package,
                  ),
                ),
              ),
              withContent((c) => _FilesTab(content: c, onOpen: openEntry)),
              _NestedTab(nested: detail.nested, onOpen: (n) => onOpenArchive(n.sha256, n.path)),
              ArchiveDependenciesTab(sha256: route.sha256, onOpenArchive: onOpenArchive),
              _FindingsTab(detail: detail),
            ],
          ),
        ),
      ],
    );
  }
}

final class _Header extends StatelessWidget {
  final ArchiveDetailRoute route;
  final ArchiveDetailEntity detail;
  final ArchiveContentEntity? content;

  const _Header({required this.route, required this.detail, required this.content});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = route.archiveName;
    final module = content?.manifestAttribute('Automatic-Module-Name');
    final coordinates = detail.coordinates ?? content?.pomProperties.singleOrNull?.coordinates;

    return Wrap(
      spacing: Spacing.s,
      runSpacing: Spacing.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ArchiveKindBadge(kind: detail.kind, size: 22),
        Text(name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        if (coordinates != null) InfoTag(coordinates.toString(), mono: true, key: const Key('archive.gav')),
        if (module != null) InfoTag(l10n.archiveAutomaticModule(module)),
        if (detail.multiRelease) InfoTag(l10n.archiveMultiRelease, icon: Icons.layers_outlined),
        if (detail.signed) InfoTag(l10n.archiveSigned, icon: Icons.verified_outlined),
        if (detail.locations.length > 1)
          InfoTag(l10n.archiveDuplicateCount(detail.locations.length), icon: Icons.copy_all_outlined),
      ],
    );
  }
}

final class _Stats extends StatelessWidget {
  final ArchiveDetailEntity detail;
  final ArchiveContentEntity? content;

  const _Stats({required this.detail, required this.content});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = Theme.of(context).extension<StatusTheme>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(int value) => Formatters.count(value, locale);
    final content = this.content;

    final mismatches = content?.unverifiedCount ?? 0;
    final verification = detail.extraction == null
        ? l10n.archiveNotExtracted
        : mismatches > 0
        ? l10n.archiveChecksumMismatches(mismatches)
        : l10n.archiveVerified;

    final cards = [
      StatCard(
        key: const Key('archive.stat.classes'),
        label: l10n.overviewStatClasses,
        value: n(detail.classCount),
        subtitle: content == null ? '…' : l10n.archivePackages(content.packages.length),
      ),
      StatCard(
        key: const Key('archive.stat.entries'),
        label: l10n.archiveStatEntries,
        value: n(detail.entryCount),
        subtitle: verification,
        icon: mismatches > 0 ? Icons.warning_amber_outlined : null,
        color: mismatches > 0 ? status.warning : null,
      ),
      StatCard(
        key: const Key('archive.stat.size'),
        label: l10n.overviewColumnSize,
        value: Formatters.bytes(detail.size, locale),
        subtitle: content == null ? '…' : l10n.archiveUncompressed(Formatters.bytes(content.uncompressedSize, locale)),
      ),
      StatCard(
        key: const Key('archive.stat.java'),
        label: l10n.overviewColumnJava,
        value: detail.javaRange ?? '–',
        subtitle: detail.minClassMajor == null
            ? l10n.archivesNoClasses
            : detail.minClassMajor == detail.maxClassMajor
            ? l10n.archiveMajor('${detail.minClassMajor}')
            : l10n.archiveMajor('${detail.minClassMajor}–${detail.maxClassMajor}'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 480
            ? 2
            : 1;
        final width = (constraints.maxWidth - Spacing.m * (columns - 1)) / columns;
        return Wrap(
          spacing: Spacing.m,
          runSpacing: Spacing.m,
          children: [for (final card in cards) SizedBox(width: width, child: card)],
        );
      },
    );
  }
}

final class _OverviewTab extends StatelessWidget {
  final ArchiveDetailEntity detail;
  final ArchiveContentEntity content;
  final ValueChanged<String> onOpenPackage;
  final VoidCallback onShowAllPackages;

  const _OverviewTab({
    required this.detail,
    required this.content,
    required this.onOpenPackage,
    required this.onShowAllPackages,
  });

  @override
  Widget build(BuildContext context) {
    final left = [
      _PackagesCard(content: content, onOpen: onOpenPackage, onShowAll: onShowAllPackages),
      _ManifestCard(content: content),
    ];
    final right = [
      _IdentityCard(detail: detail, content: content),
      _LocationsCard(detail: detail),
      if (detail.extraction != null) _ExtractionCard(extraction: detail.extraction!),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        Widget stack(List<Widget> cards) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, card) in cards.indexed) ...[if (i > 0) const SizedBox(height: Spacing.l), card],
          ],
        );
        if (constraints.maxWidth < 900) {
          return ListView(
            children: [
              stack([...left, ...right]),
            ],
          );
        }
        return SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 13, child: stack(left)),
              const SizedBox(width: Spacing.l),
              Expanded(flex: 10, child: stack(right)),
            ],
          ),
        );
      },
    );
  }
}

/// Top packages by class count; a row opens the package in the *Classes* tab, *Show all* the
/// *Packages* tab.
final class _PackagesCard extends StatelessWidget {
  final ArchiveContentEntity content;
  final ValueChanged<String> onOpen;
  final VoidCallback onShowAll;

  const _PackagesCard({required this.content, required this.onOpen, required this.onShowAll});

  static const _shown = 12;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final packages = content.packages;
    final max = packages.isEmpty ? 1 : packages.first.$2;

    return OverviewCard(
      title: l10n.archivePackagesTitle,
      trailing: packages.length > _shown
          ? TextButton(
              key: const Key('archive.packages.showAll'),
              onPressed: onShowAll,
              child: Text(l10n.archiveShowAllPackages(packages.length)),
            )
          : null,
      child: packages.isEmpty
          ? OverviewEmptyText(l10n.archiveNoPackages)
          : Column(
              children: [
                for (final (name, count) in packages.take(_shown))
                  _PackageRow(
                    key: Key('archive.packages.card.$name'),
                    name: name,
                    count: count,
                    max: max,
                    onTap: () => onOpen(name),
                  ),
                if (packages.length > _shown)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.archiveMorePackages(packages.length - _shown),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
    );
  }
}

/// One package: name, a bar relative to [max] and the class count; tap opens it.
final class _PackageRow extends StatelessWidget {
  final String name;
  final int count;
  final int max;
  final VoidCallback onTap;

  const _PackageRow({required this.name, required this.count, required this.max, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: Spacing.xs),
        child: Row(
          children: [
            Icon(Icons.inventory_outlined, size: 14, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: Spacing.xs),
            Expanded(
              child: Text(
                name.isEmpty ? l10n.classViewDefaultPackage : name,
                style: mono,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(
              width: 80,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: max == 0 ? 0 : count / max,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(color: status.chartBar, borderRadius: BorderRadius.circular(3)),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 90,
              child: Text(l10n.archiveClassCount(count), style: theme.textTheme.bodySmall, textAlign: TextAlign.right),
            ),
          ],
        ),
      ),
    );
  }
}

enum _PackageSort { name, classes }

/// All packages of the archive (multi-release copies excluded, like the overview card): filterable,
/// sortable by name or class count, virtualized. A row opens the package in the *Classes* tab.
final class _PackagesTab extends StatefulWidget {
  final ArchiveContentEntity content;
  final ValueChanged<String> onOpen;

  const _PackagesTab({required this.content, required this.onOpen});

  @override
  State<_PackagesTab> createState() => _PackagesTabState();
}

final class _PackagesTabState extends State<_PackagesTab> {
  final _filter = TextEditingController();
  late final _packages = widget.content.packages;
  var _sort = _PackageSort.classes;

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall;
    if (_packages.isEmpty) return Center(child: Text(l10n.archiveNoPackages, style: muted));

    final max = _packages.first.$2; // sorted by class count
    final needle = _filter.text.trim().toLowerCase();
    final rows = [
      for (final p in _packages)
        if (needle.isEmpty || p.$1.toLowerCase().contains(needle)) p,
    ];
    if (_sort == _PackageSort.name) rows.sort((a, b) => a.$1.compareTo(b.$1));

    Widget header(_PackageSort sort, String label, {TextAlign align = TextAlign.left}) {
      final active = _sort == sort;
      return InkWell(
        key: Key('archive.packages.sort.${sort.name}'),
        onTap: active ? null : () => setState(() => _sort = sort),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: muted?.copyWith(fontWeight: FontWeight.w600),
                textAlign: align,
              ),
              if (active)
                Icon(
                  sort == _PackageSort.name ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 12,
                  color: muted?.color,
                ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(Spacing.s),
            child: TextField(
              key: const Key('archive.packages.filter'),
              controller: _filter,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.filter_list, size: 18),
                hintText: l10n.commonFilterHint,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.s + Spacing.xs),
            child: Row(
              children: [
                header(_PackageSort.name, l10n.archiveColumnPackage),
                const Spacer(),
                header(_PackageSort.classes, l10n.overviewStatClasses, align: TextAlign.right),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: rows.isEmpty
                ? Center(child: Text(l10n.commonNothingFound, style: muted))
                : ListView.builder(
                    key: const Key('archive.packages.list'),
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
                    itemCount: rows.length,
                    itemExtent: 28,
                    itemBuilder: (context, index) {
                      final (name, count) = rows[index];
                      return _PackageRow(
                        key: Key('archive.packages.row.$name'),
                        name: name,
                        count: count,
                        max: max,
                        onTap: () => widget.onOpen(name),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

final class _ManifestCard extends StatelessWidget {
  final ArchiveContentEntity content;

  const _ManifestCard({required this.content});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final manifest = content.manifest;
    return OverviewCard(
      title: 'META-INF/MANIFEST.MF',
      trailing: manifest == null ? null : CopyButton(value: manifest, tooltip: l10n.archiveCopyManifest),
      child: manifest == null
          ? OverviewEmptyText(l10n.archiveNoManifest)
          : SelectableText(
              manifest.trimRight(),
              key: const Key('archive.manifest'),
              style: Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12),
            ),
    );
  }
}

final class _IdentityCard extends StatelessWidget {
  final ArchiveDetailEntity detail;
  final ArchiveContentEntity content;

  const _IdentityCard({required this.detail, required this.content});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final releases = content.releases;
    final signatures = content.signatureFiles;

    return OverviewCard(
      title: l10n.archiveIdentity,
      child: KeyValueList(
        rows: [
          (
            l10n.archivesColumnSha256,
            Row(
              children: [
                Expanded(
                  child: SelectableText(detail.sha256, style: mono, key: const Key('archive.sha256')),
                ),
                CopyButton(value: detail.sha256, tooltip: l10n.archiveCopySha256),
              ],
            ),
          ),
          (
            'pom.properties',
            content.pomProperties.isEmpty
                ? Text(l10n.archiveNone, style: theme.textTheme.bodySmall)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final pom in content.pomProperties)
                        AppTooltip(
                          message: pom.entryName,
                          child: Text(
                            pom.coordinates?.toString() ?? pom.entryName,
                            style: mono,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
          ),
          (
            l10n.archiveMultiRelease,
            Text(
              releases.isEmpty ? l10n.commonNo : l10n.archiveReleases(releases.join(', ')),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          (
            l10n.archiveSigned,
            Text(
              signatures.isEmpty ? l10n.commonNo : signatures.join(', '),
              style: signatures.isEmpty ? theme.textTheme.bodyMedium : mono,
            ),
          ),
        ],
      ),
    );
  }
}

final class _LocationsCard extends StatelessWidget {
  final ArchiveDetailEntity detail;

  const _LocationsCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final mono = Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    return OverviewCard(
      title: context.l10n.archiveLocations(detail.locations.length),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final location in detail.locations)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: MiddleEllipsisText(location.path, style: mono),
            ),
        ],
      ),
    );
  }
}

final class _ExtractionCard extends StatelessWidget {
  final ArchiveExtractionEntity extraction;

  const _ExtractionCard({required this.extraction});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    return OverviewCard(
      title: l10n.archiveExtraction,
      child: KeyValueList(
        rows: [
          (
            l10n.archiveExtractedTo,
            Row(
              children: [
                Expanded(child: MiddleEllipsisText(extraction.directory, style: mono)),
                CopyButton(value: extraction.directory, tooltip: l10n.archiveCopyPath),
              ],
            ),
          ),
          (l10n.archiveExtractedAt, Text(Formatters.dateTime(extraction.extractedAt, locale))),
          (
            l10n.archiveStatEntries,
            Text(
              l10n.archiveExtractedFiles(
                Formatters.count(extraction.fileCount, locale),
                Formatters.bytes(extraction.byteCount, locale),
              ),
            ),
          ),
          if (extraction.problemCount > 0)
            (l10n.archiveProblems, Text(Formatters.count(extraction.problemCount, locale))),
        ],
      ),
    );
  }
}

final class _FilesTab extends StatelessWidget {
  final ArchiveContentEntity content;
  final ValueChanged<ArchiveEntryEntity> onOpen;

  const _FilesTab({required this.content, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final muted = mono.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final hasVerification = content.hasVerification;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 720;
          return EntryTreeView(
            keyPrefix: 'archive.files',
            tree: EntryTree.files(content.entries),
            onOpen: onOpen,
            trailingHeaders: [
              l10n.overviewColumnSize,
              if (wide) l10n.archiveColumnCompressed,
              if (wide) 'CRC32',
              if (hasVerification) l10n.archiveColumnVerified,
            ],
            trailing: (e) => [
              Text(Formatters.bytes(e.size, locale), style: mono),
              if (wide) Text(Formatters.bytes(e.compressedSize, locale), style: muted),
              if (wide) Text(e.crc32.toRadixString(16).padLeft(8, '0'), style: muted),
              if (hasVerification)
                switch (e.verified) {
                  true => Icon(Icons.check, size: 14, color: status.success, semanticLabel: l10n.archiveVerified),
                  false => AppTooltip(
                    message: l10n.archiveChecksumMismatches(1),
                    child: Icon(Icons.warning_amber_outlined, size: 14, color: status.warning),
                  ),
                  null => Text('–', style: muted),
                },
            ],
          );
        },
      ),
    );
  }
}

final class _NestedTab extends StatelessWidget {
  final List<NestedArchiveEntity> nested;
  final ValueChanged<NestedArchiveEntity> onOpen;

  const _NestedTab({required this.nested, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    if (nested.isEmpty) return Center(child: Text(l10n.archiveNoNested, style: theme.textTheme.bodySmall));
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        itemCount: nested.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final n = nested[index];
          return ListTile(
            key: Key('archive.nested.${n.sha256}.$index'),
            dense: true,
            leading: ArchiveKindBadge(kind: n.kind),
            title: Text(n.entryName, style: mono),
            trailing: Text(l10n.archiveClassCount(n.classCount), style: theme.textTheme.bodySmall),
            onTap: () => onOpen(n),
          );
        },
      ),
    );
  }
}

final class _FindingsTab extends StatelessWidget {
  final ArchiveDetailEntity detail;

  const _FindingsTab({required this.detail});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (detail.findings.isEmpty) {
      return Center(child: Text(l10n.overviewNoFindings, style: Theme.of(context).textTheme.bodySmall));
    }
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        itemCount: detail.findings.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) => FindingRow(finding: detail.findings[index], showPath: true),
      ),
    );
  }
}

/// *Decompile archive* (F4.3): a batch run limited to this archive; while it runs, its progress and a
/// cancel button. Disabled while a scan or another decompilation runs.
final class _DecompileArchiveAction extends ConsumerWidget {
  final String sha256;

  const _DecompileArchiveAction({required this.sha256});

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    await ref.read(decompileJobProvider.notifier).start(sha256: sha256);
    if (!context.mounted) return;
    final job = ref.read(decompileJobProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (job.error != null) {
      showAppError(messenger, context, job.error!);
    } else if (job.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.decompileCancelled)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final job = ref.watch(decompileJobProvider);
    final scanning = ref.watch(scanJobProvider.select((s) => s.isActive));

    if (job.isActive && job.sha256 == sha256) {
      final progress = job.progress;
      return Row(
        key: const Key('archive.decompile.running'),
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: job.status == DecompileJobStatus.cancelling ? null : progress?.fraction,
            ),
          ),
          const SizedBox(width: Spacing.s),
          if (progress != null)
            Text('${progress.classesDone} / ${progress.classesTotal}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: Spacing.s),
          OutlinedButton(
            key: const Key('archive.decompile.cancel'),
            onPressed: job.status == DecompileJobStatus.cancelling
                ? null
                : () => ref.read(decompileJobProvider.notifier).cancel(),
            child: Text(l10n.commonCancel),
          ),
        ],
      );
    }

    final busy = job.isActive || scanning;
    final button = OutlinedButton.icon(
      key: const Key('archive.decompile'),
      onPressed: busy ? null : () => _start(context, ref),
      icon: const Icon(Icons.code, size: 18),
      label: Text(l10n.decompileArchive),
    );
    return busy ? AppTooltip(message: l10n.decompileBusy, child: button) : button;
  }
}
