import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/source_links.dart';
import 'package:seclous_jdecompiler/core/code_view/state/usage_sites_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/connections/connection_graph_view.dart';
import 'package:seclous_jdecompiler/presentation/connections/connection_type_label.dart';

/// Opens [user] on its *Source* tab at a use ([at]) of [used].
typedef OpenConnectionUse = void Function(ConnectionClassEntity user, ConnectionClassEntity used, {CodeRange? at});

/// Opens a configuration file at the line that makes a hop (F12.6).
typedef OpenConfigLinkSite = void Function(ConfigLinkSiteEntity site);

/// The chains of a connection search as a list (F12), shortest first. A chain expands (= is selected) into its
/// hops, each with its connection types; a hop expands into where the link comes from: the uses of the next class in
/// the decompiled source of the class using it, the subtype's declaration (dispatch) and configuration-file lines.
/// Right-clicking a class red-flags it ([onFlag], F12.8).
final class ConnectionListView extends StatefulWidget {
  final ConnectionResultEntity result;
  final int? selectedPath;
  final ValueChanged<int?> onSelectPath;
  final OpenConnectionClass onOpenClass;
  final OpenConnectionUse onOpenUse;
  final OpenConfigLinkSite onOpenConfigSite;

  /// Prefix of the widget keys (`<keyPrefix>.list`, `.path.<i>…`).
  final String keyPrefix;

  /// Red-flags a class (right-click on it); `null` = no flagging.
  final OpenConnectionClass? onFlag;

  const ConnectionListView({
    this.keyPrefix = 'connections',
    required this.result,
    required this.onSelectPath,
    required this.onOpenClass,
    required this.onOpenUse,
    required this.onOpenConfigSite,
    this.selectedPath,
    this.onFlag,
    super.key,
  });

  @override
  State<ConnectionListView> createState() => _ConnectionListViewState();
}

final class _ConnectionListViewState extends State<ConnectionListView> {
  final _scroll = ScrollController();

  /// Expanded hops: (path, hop).
  final _hops = <(int, int)>{};

  @override
  void didUpdateWidget(ConnectionListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.result, widget.result)) _hops.clear();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    return Scrollbar(
      controller: _scroll,
      child: ListView.builder(
        key: Key('${widget.keyPrefix}.list'),
        controller: _scroll,
        itemCount: result.paths.length,
        itemBuilder: (context, i) => _ChainsCard(
          keyPrefix: '${widget.keyPrefix}.path.$i',
          label: context.l10n.connectionsHops(result.paths[i].length - 1),
          chains: [_chainOf(result.classes, result.paths[i], result.typesOf)],
          onFlag: widget.onFlag,
          expanded: widget.selectedPath == i,
          onToggle: () => widget.onSelectPath(widget.selectedPath == i ? null : i),
          isHopExpanded: (_, hop) => _hops.contains((i, hop)),
          onToggleHop: (_, hop) =>
              setState(() => _hops.contains((i, hop)) ? _hops.remove((i, hop)) : _hops.add((i, hop))),
          onOpenClass: widget.onOpenClass,
          onOpenUse: widget.onOpenUse,
          onOpenConfigSite: widget.onOpenConfigSite,
        ),
      ),
    );
  }
}

/// A chain's classes and the connection types of each of its hops.
typedef _Chain = ({List<ConnectionClassEntity> classes, List<Set<ConnectionType>> hops});

_Chain _chainOf(
  List<ConnectionClassEntity> classes,
  List<int> path,
  Set<ConnectionType> Function(int from, int to) typesOf,
) => (
  classes: [for (final c in path) classes[c]],
  hops: [for (var j = 0; j + 1 < path.length; j++) typesOf(path[j], path[j + 1])],
);

/// The meeting points of two classes as a list (F12.9): *Common users*, then *Common dependencies*, each fewest hops
/// first. A meeting point shows its two chains in the direction of their links; it expands (= is selected) into the
/// hops of both, which expand into their uses like a chain's.
final class ConnectionMeetingListView extends StatefulWidget {
  final ConnectionMeetingsEntity meetings;

  /// Index into [ConnectionMeetingsEntity.all].
  final int? selected;
  final ValueChanged<int?> onSelect;
  final OpenConnectionClass onOpenClass;
  final OpenConnectionUse onOpenUse;
  final OpenConfigLinkSite onOpenConfigSite;
  final OpenConnectionClass? onFlag;

  const ConnectionMeetingListView({
    required this.meetings,
    required this.onSelect,
    required this.onOpenClass,
    required this.onOpenUse,
    required this.onOpenConfigSite,
    this.selected,
    this.onFlag,
    super.key,
  });

  @override
  State<ConnectionMeetingListView> createState() => _ConnectionMeetingListViewState();
}

final class _ConnectionMeetingListViewState extends State<ConnectionMeetingListView> {
  final _scroll = ScrollController();

  /// Expanded hops: (meeting point, chain, hop).
  final _hops = <(int, int, int)>{};

  @override
  void didUpdateWidget(ConnectionMeetingListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.meetings, widget.meetings)) _hops.clear();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final meetings = widget.meetings;
    final all = meetings.all;
    Widget header(String key, String text) => Padding(
      key: Key(key),
      padding: const EdgeInsets.only(top: Spacing.s, bottom: Spacing.xs),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    Widget card(int i) {
      final m = all[i];
      return _ChainsCard(
        keyPrefix: 'connections.meeting.$i',
        label: l10n.connectionsMeetingHops(m.firstHops, m.secondHops),
        chains: [
          for (final chain in [m.first, m.second]) _chainOf(meetings.classes, chain, meetings.typesOf),
        ],
        onFlag: widget.onFlag,
        expanded: widget.selected == i,
        onToggle: () => widget.onSelect(widget.selected == i ? null : i),
        isHopExpanded: (chain, hop) => _hops.contains((i, chain, hop)),
        onToggleHop: (chain, hop) => setState(
          () => _hops.contains((i, chain, hop)) ? _hops.remove((i, chain, hop)) : _hops.add((i, chain, hop)),
        ),
        onOpenClass: widget.onOpenClass,
        onOpenUse: widget.onOpenUse,
        onOpenConfigSite: widget.onOpenConfigSite,
      );
    }

    final users = meetings.users.length;
    final items = [
      if (users > 0) () => header('connections.meetings.users', l10n.connectionsCommonUsers(users)),
      for (var i = 0; i < users; i++) () => card(i),
      if (meetings.dependencies.isNotEmpty)
        () => header(
          'connections.meetings.dependencies',
          l10n.connectionsCommonDependencies(meetings.dependencies.length),
        ),
      for (var i = users; i < all.length; i++) () => card(i),
    ];
    return Scrollbar(
      controller: _scroll,
      child: ListView.builder(
        key: const Key('connections.meetings.list'),
        controller: _scroll,
        itemCount: items.length,
        itemBuilder: (context, i) => items[i](),
      ),
    );
  }
}

/// One chain (or a meeting point's two chains) as a card: the classes with arrows in the direction of the links;
/// expanded, every hop with its types, each expanding into its uses. Keys: `<keyPrefix>` with `.expand`, and per
/// chain (`<keyPrefix>` for one chain, `<keyPrefix>.chain.<c>` for several) `.class.<j>` and `.hop.<j>[.site…]`.
final class _ChainsCard extends StatelessWidget {
  final String keyPrefix;

  /// Hop count shown at the start.
  final String label;
  final List<_Chain> chains;
  final OpenConnectionClass? onFlag;
  final bool expanded;
  final VoidCallback onToggle;
  final bool Function(int chain, int hop) isHopExpanded;
  final void Function(int chain, int hop) onToggleHop;
  final OpenConnectionClass onOpenClass;
  final OpenConnectionUse onOpenUse;
  final OpenConfigLinkSite onOpenConfigSite;

  const _ChainsCard({
    required this.keyPrefix,
    required this.label,
    required this.chains,
    required this.onFlag,
    required this.onOpenConfigSite,
    required this.expanded,
    required this.onToggle,
    required this.isHopExpanded,
    required this.onToggleHop,
    required this.onOpenClass,
    required this.onOpenUse,
  });

  String _chainKey(int c) => chains.length == 1 ? keyPrefix : '$keyPrefix.chain.$c';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget classLink(ConnectionClassEntity c, String key) =>
        _ClassLink(keyName: key, cls: c, onOpen: onOpenClass, onFlag: onFlag);

    Widget line(int c) => Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 2,
      children: [
        for (final (j, cls) in chains[c].classes.indexed) ...[
          if (j > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(Icons.arrow_forward, size: 14, color: scheme.onSurfaceVariant),
            ),
          classLink(cls, '${_chainKey(c)}.class.$j'),
        ],
      ],
    );

    return Card(
      key: Key(keyPrefix),
      margin: const EdgeInsets.only(bottom: Spacing.s),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: expanded ? scheme.primary : scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PopupOwner(
                  child: IconButton(
                    key: Key('$keyPrefix.expand'),
                    tooltip: expanded ? l10n.connectionsHideChain : l10n.connectionsShowChain,
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(expanded ? Icons.expand_more : Icons.chevron_right),
                    onPressed: onToggle,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 10, right: Spacing.s),
                  child: SizedBox(
                    width: 72,
                    child: Text(label, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [for (var c = 0; c < chains.length; c++) line(c)],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(left: 48, right: Spacing.m, bottom: Spacing.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (c, chain) in chains.indexed) ...[
                    if (c > 0) const Divider(height: Spacing.m),
                    for (var j = 0; j + 1 < chain.classes.length; j++) ...[
                      _HopRow(
                        keyPrefix: '${_chainKey(c)}.hop.$j',
                        user: chain.classes[j],
                        used: chain.classes[j + 1],
                        types: chain.hops[j],
                        expanded: isHopExpanded(c, j),
                        onToggle: () => onToggleHop(c, j),
                        onOpenClass: onOpenClass,
                      ),
                      if (isHopExpanded(c, j))
                        _HopSites(
                          keyPrefix: '${_chainKey(c)}.hop.$j.site',
                          user: chain.classes[j],
                          used: chain.classes[j + 1],
                          types: chain.hops[j],
                          onOpenUse: onOpenUse,
                          onOpenConfigSite: onOpenConfigSite,
                        ),
                    ],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A class of a chain: opens it on a click; red-flags it (F12.8) with the flag button that appears while the pointer
/// is over it (key `<keyName>.flag`) or with a right-click.
final class _ClassLink extends StatefulWidget {
  final String keyName;
  final ConnectionClassEntity cls;
  final OpenConnectionClass onOpen;
  final OpenConnectionClass? onFlag;

  const _ClassLink({required this.keyName, required this.cls, required this.onOpen, required this.onFlag});

  @override
  State<_ClassLink> createState() => _ClassLinkState();
}

final class _ClassLinkState extends State<_ClassLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final c = widget.cls;
    final flag = widget.onFlag;
    final link = PopupOwner(
      child: AppTooltip(
        message: ['${c.archivePath}!/${c.entryName}', if (flag != null) l10n.connectionsFlagHint].join('\n'),
        child: InkWell(
          key: Key(widget.keyName),
          onTap: () => widget.onOpen(c),
          onSecondaryTap: flag == null ? null : () => flag(c),
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: 2),
            child: Text(c.simpleName, style: mono.copyWith(color: scheme.primary)),
          ),
        ),
      ),
    );
    if (flag == null) return link;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          link,
          // The space stays reserved, so the chain doesn't move while the pointer passes over it.
          Visibility.maintain(
            visible: _hovered,
            child: PopupOwner(
              child: IconButton(
                key: Key('${widget.keyName}.flag'),
                tooltip: l10n.connectionsFlag,
                iconSize: 14,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 20, height: 20),
                color: scheme.onSurfaceVariant,
                icon: const Icon(Icons.outlined_flag),
                onPressed: () => flag(c),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _HopRow extends StatelessWidget {
  final String keyPrefix;
  final ConnectionClassEntity user;
  final ConnectionClassEntity used;
  final Set<ConnectionType> types;
  final bool expanded;
  final VoidCallback onToggle;
  final OpenConnectionClass onOpenClass;

  const _HopRow({
    required this.keyPrefix,
    required this.user,
    required this.used,
    required this.types,
    required this.expanded,
    required this.onToggle,
    required this.onOpenClass,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    String where(ConnectionClassEntity c) => '${c.packageName} · ${ArchivesRoute.nameOf(c.archivePath)}';

    return Row(
      children: [
        PopupOwner(
          child: IconButton(
            key: Key(keyPrefix),
            tooltip: expanded ? l10n.usagesHideUses : l10n.usagesShowUses,
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            icon: Icon(expanded ? Icons.expand_more : Icons.chevron_right),
            onPressed: onToggle,
          ),
        ),
        Flexible(
          child: PopupOwner(
            child: AppTooltip(
              message: where(user),
              child: InkWell(
                onTap: () => onOpenClass(user),
                child: Text(user.simpleName, style: mono, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
          child: Icon(Icons.arrow_forward, size: 14, color: scheme.onSurfaceVariant),
        ),
        Flexible(
          child: PopupOwner(
            child: AppTooltip(
              message: where(used),
              child: InkWell(
                onTap: () => onOpenClass(used),
                child: Text(used.simpleName, style: mono, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        ),
        const SizedBox(width: Spacing.s),
        ConnectionTypeLabels(types: types, keyPrefix: '$keyPrefix.type'),
      ],
    );
  }
}

/// Where a hop comes from: the uses of [used] in the source of [user] (explicit, generic, reflection types), the uses
/// of [user] in the source of [used] (dispatch: its `extends` / `implements`), and configuration-file lines. Each
/// part gets a heading when there is more than one.
final class _HopSites extends StatelessWidget {
  final String keyPrefix;
  final ConnectionClassEntity user;
  final ConnectionClassEntity used;
  final Set<ConnectionType> types;
  final OpenConnectionUse onOpenUse;
  final OpenConfigLinkSite onOpenConfigSite;

  const _HopSites({
    required this.keyPrefix,
    required this.user,
    required this.used,
    required this.types,
    required this.onOpenUse,
    required this.onOpenConfigSite,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final inSource = types.any((t) => t != ConnectionType.dispatch && t != ConnectionType.configuration);
    final parts = [
      if (inSource)
        (
          l10n.connectionsHopSourceOf(user.simpleName),
          _SourceSites(keyPrefix: keyPrefix, user: user, used: used, onOpenUse: onOpenUse),
        ),
      if (types.contains(ConnectionType.dispatch))
        (
          l10n.connectionsHopSourceOf(used.simpleName),
          _SourceSites(keyPrefix: '$keyPrefix.dispatch', user: used, used: user, onOpenUse: onOpenUse),
        ),
      if (types.contains(ConnectionType.configuration))
        (
          l10n.connectionsHopConfigFiles,
          _ConfigSites(keyPrefix: '$keyPrefix.config', user: user, used: used, onOpen: onOpenConfigSite),
        ),
    ];
    if (parts.length == 1) return parts.single.$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, part) in parts) ...[
          Padding(
            padding: const EdgeInsets.only(left: 40, top: Spacing.xs),
            child: Text(title, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          part,
        ],
      ],
    );
  }
}

/// Configuration-file lines that link [user] to [used] (F12.6).
final class _ConfigSites extends ConsumerWidget {
  final String keyPrefix;
  final ConnectionClassEntity user;
  final ConnectionClassEntity used;
  final OpenConfigLinkSite onOpen;

  const _ConfigSites({required this.keyPrefix, required this.user, required this.used, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final provider = configLinkSitesProvider((from: user, to: used));
    const indent = EdgeInsets.only(left: 40, right: Spacing.s);
    return switch (ref.watch(provider)) {
      AsyncData(value: final List<ConfigLinkSiteEntity> sites) when sites.isEmpty => Padding(
        padding: indent.copyWith(top: Spacing.xs, bottom: Spacing.s),
        child: Text(l10n.usagesSitesNone, key: Key('$keyPrefix.none'), style: theme.textTheme.bodySmall),
      ),
      AsyncData(value: final List<ConfigLinkSiteEntity> sites) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (k, site) in sites.indexed)
            PopupOwner(
              child: AppTooltip(
                message: '${site.archivePath}!/${site.entryName}',
                child: InkWell(
                  key: Key('$keyPrefix.$k'),
                  onTap: () => onOpen(site),
                  child: Padding(
                    padding: indent.copyWith(top: 3, bottom: 3),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 72,
                          child: Text(
                            l10n.connectionsConfigLine(site.line),
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                        Expanded(
                          child: Text(site.entryName, style: mono, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      AsyncError(:final error) => Padding(
        padding: indent.copyWith(bottom: Spacing.s),
        child: AppErrorView(error: error, onRetry: () => ref.invalidate(provider)),
      ),
      _ => const Padding(
        padding: EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
        child: LinearProgressIndicator(),
      ),
    };
  }
}

/// The uses of [used] in the decompiled source of [user] (decompiled on demand).
final class _SourceSites extends ConsumerWidget {
  final String keyPrefix;
  final ConnectionClassEntity user;
  final ConnectionClassEntity used;
  final OpenConnectionUse onOpenUse;

  const _SourceSites({required this.keyPrefix, required this.user, required this.used, required this.onOpenUse});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final provider = usageSitesProvider((
      sha256: user.sha256,
      entryName: user.entryName,
      target: XrefTarget.ofClass(used.className),
    ));
    const indent = EdgeInsets.only(left: 40, right: Spacing.s);
    return switch (ref.watch(provider)) {
      AsyncData(value: final List<UsageSite> sites) when sites.isEmpty => Padding(
        padding: indent.copyWith(top: Spacing.xs, bottom: Spacing.s),
        child: Text(l10n.usagesSitesNone, key: Key('$keyPrefix.none'), style: theme.textTheme.bodySmall),
      ),
      AsyncData(value: final List<UsageSite> sites) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (k, site) in sites.indexed)
            InkWell(
              key: Key('$keyPrefix.$k'),
              onTap: () => onOpenUse(user, used, at: site.range),
              child: Padding(
                padding: indent.copyWith(top: 3, bottom: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: Text(
                        l10n.usagesSiteLine(site.line),
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    Expanded(
                      child: Text(site.lineText.trim(), style: mono, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      AsyncError(:final error) => Padding(
        padding: indent.copyWith(bottom: Spacing.s),
        child: AppErrorView(error: error, onRetry: () => ref.invalidate(provider)),
      ),
      _ => const Padding(
        padding: EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
        child: LinearProgressIndicator(),
      ),
    };
  }
}
