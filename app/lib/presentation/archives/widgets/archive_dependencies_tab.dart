import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/layout/domain/dependency_view_mode.dart';
import 'package:seclous_jdecompiler/core/layout/state/dependency_view_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/archive_kind_badge.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/build_index_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/star_graph_view.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// *Dependencies* sub-tab of the archive detail (F6.3, F6.4, `mockups/d2`): the archives this one depends on
/// and the ones using it (with reference and class counts; a row opens that archive), plus the classes it
/// references that no scanned archive defines.
final class ArchiveDependenciesTab extends ConsumerWidget {
  final String sha256;
  final void Function(String sha256, String path) onOpenArchive;

  const ArchiveDependenciesTab({required this.sha256, required this.onOpenArchive, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(dependencyGraphProvider);
    final graph = state.value;
    if (graph == null) {
      return state.hasError
          ? AppErrorView(error: state.error!, onRetry: () => ref.invalidate(dependencyGraphProvider))
          : const Center(child: CircularProgressIndicator());
    }
    final around = graph.neighbourhood(sha256);
    if (around == null) {
      return Center(
        key: const Key('archive.dependencies.notIndexed'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.archiveDependenciesNotIndexed, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: Spacing.m),
            const BuildIndexButton(),
          ],
        ),
      );
    }

    final graphMode = ref.watch(dependencyViewModeProvider) == DependencyViewMode.graph;
    void showList() => ref.read(dependencyViewModeProvider.notifier).select(DependencyViewMode.list);
    return Column(
      key: const Key('archive.dependencies'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(alignment: AlignmentDirectional.centerEnd, child: DependencyViewSwitch()),
        const SizedBox(height: Spacing.s),
        Expanded(
          child: graphMode
              ? Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: _ArchiveGraph(around: around, onOpenArchive: onOpenArchive, onShowList: showList),
                )
              : _lists(context, around),
        ),
      ],
    );
  }

  Widget _lists(BuildContext context, FocusNeighbourhood around) {
    final l10n = context.l10n;
    final dependsOn = _LinksCard(
      id: 'archive.dependencies.dependsOn',
      title: l10n.dependenciesDependsOn(around.dependsOn.length),
      empty: l10n.dependenciesNoneDependsOn,
      links: around.dependsOn,
      onOpen: onOpenArchive,
    );
    final usedBy = _LinksCard(
      id: 'archive.dependencies.usedBy',
      title: l10n.dependenciesUsedBy(around.usedBy.length),
      empty: l10n.dependenciesNoneUsedBy,
      links: around.usedBy,
      onOpen: onOpenArchive,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return ListView(
          key: const Key('archive.dependencies.list'),
          children: [
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Same sides as the graph: users left, used archives right.
                  Expanded(child: usedBy),
                  const SizedBox(width: Spacing.l),
                  Expanded(child: dependsOn),
                ],
              )
            else ...[
              usedBy,
              const SizedBox(height: Spacing.l),
              dependsOn,
            ],
            const SizedBox(height: Spacing.l),
            UnresolvedCard(sha256: sha256),
          ],
        );
      },
    );
  }
}

/// Graph of the archive: archives using it on the left, archives it uses (and its unresolved classes as one
/// node) on the right. Node keys `archive.dependencies.graph.usedBy.<sha256>` / `….dependsOn.<sha256>`,
/// `….focus`, `….unresolved`.
final class _ArchiveGraph extends StatelessWidget {
  final FocusNeighbourhood around;
  final void Function(String sha256, String path) onOpenArchive;
  final VoidCallback onShowList;

  const _ArchiveGraph({required this.around, required this.onOpenArchive, required this.onShowList});

  static const _id = 'archive.dependencies.graph';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final focus = around.focus;
    GraphNode node(DependencyLinkEntity link, String side) => GraphNode(
      key: Key('$_id.$side.${link.node.sha256}'),
      label: link.node.name,
      detail: l10n.dependenciesRefs(Formatters.count(link.refCount, locale), Formatters.count(link.classCount, locale)),
      tooltip: link.node.path,
      weight: link.refCount,
      onTap: () => onOpenArchive(link.node.sha256, link.node.path),
    );
    return StarGraphView(
      id: _id,
      focus: GraphNode(
        key: const Key('$_id.focus'),
        label: focus.name,
        detail: l10n.dependencyGraphClasses(Formatters.count(focus.classCount, locale)),
        tooltip: focus.path,
      ),
      incomingTitle: l10n.dependenciesUsedBy(around.usedBy.length),
      incoming: [for (final link in around.usedBy) node(link, 'usedBy')],
      outgoingTitle: l10n.dependenciesDependsOn(around.dependsOn.length),
      outgoing: [
        for (final link in around.dependsOn) node(link, 'dependsOn'),
        if (focus.unresolvedCount > 0)
          GraphNode(
            key: const Key('$_id.unresolved'),
            label: l10n.dependencyGraphUnresolved(focus.unresolvedCount),
            tooltip: l10n.unresolvedHint,
            tone: GraphNodeTone.warning,
            onTap: onShowList,
          ),
      ],
      moreLabel: l10n.dependencyGraphMore,
      onMore: onShowList,
    );
  }
}

final class _LinksCard extends StatelessWidget {
  /// Key of the card; rows are keyed `<id>.<sha256>`.
  final String id;
  final String title;
  final String empty;
  final List<DependencyLinkEntity> links;
  final void Function(String sha256, String path) onOpen;

  const _LinksCard({
    required this.id,
    required this.title,
    required this.empty,
    required this.links,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return OverviewCard(
      key: Key(id),
      title: title,
      flush: true,
      child: links.isEmpty
          ? OverviewEmptyText(empty)
          : Column(
              children: [
                for (final link in links)
                  AppTooltip(
                    message: link.node.path,
                    child: ListTile(
                      key: Key('$id.${link.node.sha256}'),
                      dense: true,
                      leading: ArchiveKindBadge(kind: link.node.kind),
                      title: Text(link.node.name, style: mono, overflow: TextOverflow.ellipsis),
                      trailing: Text(
                        l10n.dependenciesRefs(
                          Formatters.count(link.refCount, locale),
                          Formatters.count(link.classCount, locale),
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                      onTap: () => onOpen(link.node.sha256, link.node.path),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Classes referenced by archive [sha256] (or the whole workspace) that no scanned archive defines and
/// that are not part of the JDK (F6.4); the first [visible], then "+ N more" to expand.
final class UnresolvedCard extends ConsumerStatefulWidget {
  final String? sha256;
  final int visible;

  const UnresolvedCard({required this.sha256, this.visible = 12, super.key});

  @override
  ConsumerState<UnresolvedCard> createState() => _UnresolvedCardState();
}

final class _UnresolvedCardState extends ConsumerState<UnresolvedCard> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final state = ref.watch(unresolvedClassesProvider(widget.sha256));
    final classes = state.value;

    Widget body;
    if (classes == null) {
      body = state.hasError
          ? AppErrorView(error: state.error!)
          : const Padding(
              padding: EdgeInsets.all(Spacing.l),
              child: Center(child: CircularProgressIndicator()),
            );
    } else if (classes.isEmpty) {
      body = OverviewEmptyText(l10n.unresolvedNone);
    } else {
      final shown = _expanded ? classes : classes.take(widget.visible).toList();
      body = Padding(
        padding: const EdgeInsets.all(Spacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.unresolvedHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: Spacing.s),
            for (final c in shown)
              Padding(
                key: Key('unresolved.${c.className}'),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(child: SelectableText(c.name, style: mono)),
                    Text(
                      widget.sha256 == null
                          ? l10n.unresolvedRefsInArchives(Formatters.count(c.refCount, locale), c.archiveCount)
                          : l10n.unresolvedRefs(Formatters.count(c.refCount, locale)),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            if (shown.length < classes.length)
              TextButton(
                key: const Key('unresolved.more'),
                onPressed: () => setState(() => _expanded = true),
                child: Text(l10n.unresolvedMore(classes.length - shown.length)),
              ),
          ],
        ),
      );
    }

    return OverviewCard(
      key: const Key('unresolved'),
      title: classes == null ? l10n.unresolvedTitlePlain : l10n.unresolvedTitle(classes.length),
      trailing: classes != null && classes.isNotEmpty
          ? Icon(Icons.help_outline, size: 18, color: status.warning)
          : null,
      flush: true,
      child: body,
    );
  }
}
