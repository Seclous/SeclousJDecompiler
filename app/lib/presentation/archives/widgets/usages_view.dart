import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/source_links.dart';
import 'package:seclous_jdecompiler/core/code_view/state/usage_sites_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_outline.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/layout/domain/dependency_view_mode.dart';
import 'package:seclous_jdecompiler/core/layout/state/dependency_view_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_exception_message.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/build_index_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/star_graph_view.dart';

/// Opens class [entryName] of archive [sha256] (whose display path is [path]).
typedef OpenClassCallback = void Function(String sha256, String path, String entryName);

/// Opens class [entryName] of archive [sha256] at its use of [target] at [at], or its first one (*Source* tab, line
/// revealed, a bar steps through all its uses).
typedef OpenUsageCallback = void Function(
  String sha256,
  String path,
  String entryName,
  XrefTarget target, {
  CodeRange? at,
});

/// A member of the class whose usages are shown (`null` = the class itself).
typedef UsageMember = ({MemberEntity member, bool isMethod});

/// *Usages* sub-tab of the class view (F6.2, `mockups/d3`): which classes use the class (or the selected
/// field / method), and which classes it uses with where they come from (archive, JDK, unresolved).
/// Rows open the class; a user opens on its *Source* tab at the first use ([onOpenUsage]). Without an index it
/// offers to build one.
final class UsagesView extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;
  final UsageMember? member;
  final ValueChanged<UsageMember?> onSelectMember;
  final OpenClassCallback onOpenClass;

  /// Opens a user of the target where it uses it.
  final OpenUsageCallback onOpenUsage;

  const UsagesView({
    required this.sha256,
    required this.entry,
    required this.member,
    required this.onSelectMember,
    required this.onOpenClass,
    required this.onOpenUsage,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final indexed = ref.watch(archiveIndexedProvider(sha256));
    final infoState = ref.watch(classInfoProvider((sha256: sha256, entry: entry)));
    final info = infoState.value;

    if (indexed.hasError) return AppErrorView(error: indexed.error!);
    if (infoState.hasError) return AppErrorView(error: infoState.error!);
    if (indexed.value == null || info == null) return const Center(child: CircularProgressIndicator());
    if (indexed.value == false) {
      return Center(
        key: const Key('usages.notIndexed'),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hub_outlined, size: 32, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: Spacing.m),
              Text(l10n.usagesNotIndexed, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: Spacing.m),
              const BuildIndexButton(),
            ],
          ),
        ),
      );
    }

    final member = this.member;
    final target = member == null
        ? XrefTarget.ofClass(info.internalName)
        : XrefTarget.ofMember(
            info.internalName,
            kind: member.isMethod ? XrefMemberKind.method : XrefMemberKind.field,
            name: member.member.name,
            descriptor: member.member.descriptor,
          );

    final graphMode = ref.watch(dependencyViewModeProvider) == DependencyViewMode.graph;
    final usedBy = _UsedByList(target: target, selfSha256: sha256, onOpenUsage: onOpenUsage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, Spacing.s),
          child: Row(
            children: [
              Text(l10n.usagesOf, style: theme.textTheme.bodySmall),
              const SizedBox(width: Spacing.s),
              Expanded(
                child: _TargetPicker(info: info, member: member, onSelect: onSelectMember),
              ),
              const SizedBox(width: Spacing.s),
              const DependencyViewSwitch(),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: graphMode
              ? _UsagesGraph(
                  sha256: sha256,
                  entryName: entry.name,
                  info: info,
                  member: member,
                  target: target,
                  onOpenClass: onOpenClass,
                  onOpenUsage: onOpenUsage,
                )
              : member != null
              ? usedBy
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final uses = _UsesList(sha256: sha256, entryName: entry.name, onOpenClass: onOpenClass);
                    if (constraints.maxWidth < 640) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: usedBy),
                          const Divider(height: 1),
                          Expanded(child: uses),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: usedBy),
                        const VerticalDivider(width: 1),
                        Expanded(child: uses),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Class itself or one of its (non-synthetic) fields and methods.
final class _TargetPicker extends StatelessWidget {
  final ClassInfoEntity info;
  final UsageMember? member;
  final ValueChanged<UsageMember?> onSelect;

  const _TargetPicker({required this.info, required this.member, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final mono = Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final options = <UsageMember?>[
      null,
      for (final f in info.fields)
        if (!f.isSynthetic) (member: f, isMethod: false),
      for (final m in info.methods)
        if (!m.isSynthetic) (member: m, isMethod: true),
    ];
    String label(UsageMember? option) => option == null
        ? '${context.l10n.usagesWholeClass} ${info.simpleName}'
        : ClassOutline.memberLabel(option.member, isMethod: option.isMethod, simpleClassName: info.simpleName);
    final selected = options.indexWhere(
      (o) => o?.member.name == member?.member.name && o?.member.descriptor == member?.member.descriptor,
    );

    return DropdownButton<int>(
      key: const Key('usages.target'),
      isExpanded: true,
      isDense: true,
      underline: const SizedBox.shrink(),
      value: selected < 0 ? 0 : selected,
      items: [
        for (final (index, option) in options.indexed)
          DropdownMenuItem(
            key: Key('usages.target.$index'),
            value: index,
            child: Row(
              children: [
                Icon(
                  option == null
                      ? Icons.data_object
                      : option.isMethod
                      ? Icons.functions
                      : Icons.label_outline,
                  size: 14,
                ),
                const SizedBox(width: Spacing.xs),
                Flexible(
                  child: Text(label(option), style: mono, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
      ],
      onChanged: (index) => onSelect(options[index ?? 0]),
    );
  }
}

final class _ListHeader extends StatelessWidget {
  final String text;

  const _ListHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, Spacing.xs),
      child: Text(text, style: style),
    );
  }
}

/// One class row: simple name, package (muted) and an optional trailing label.
final class _ClassRow extends StatelessWidget {
  final String className;
  final Widget? leading;
  final Widget? trailing;
  final String? tooltip;
  final VoidCallback? onTap;

  const _ClassRow({required this.className, super.key, this.leading, this.trailing, this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final dot = className.lastIndexOf('.');
    final simple = className.substring(dot + 1);
    final package = dot < 0 ? '' : className.substring(0, dot);
    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: 6),
        child: Row(
          children: [
            leading ?? Icon(Icons.data_object, size: 14, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: Spacing.s),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: simple,
                      style: mono.copyWith(color: onTap == null ? null : theme.colorScheme.primary),
                    ),
                    if (package.isNotEmpty)
                      TextSpan(
                        text: '  $package',
                        style: mono.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: Spacing.s), trailing!],
          ],
        ),
      ),
    );
    return tooltip == null ? row : AppTooltip(message: tooltip!, child: row);
  }
}

/// Classes using the target. Each row opens the class at its first use; its chevron expands it into the
/// individual uses (lines of the class's decompiled source), each opening the class at that use.
final class _UsedByList extends ConsumerStatefulWidget {
  final XrefTarget target;
  final String selfSha256;
  final OpenUsageCallback onOpenUsage;

  const _UsedByList({required this.target, required this.selfSha256, required this.onOpenUsage});

  @override
  ConsumerState<_UsedByList> createState() => _UsedByListState();
}

final class _UsedByListState extends ConsumerState<_UsedByList> {
  /// Expanded rows, by archive and entry (survives a reload of the list).
  final _expanded = <(String, String)>{};

  @override
  void didUpdateWidget(_UsedByList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _expanded.clear();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    final selfSha256 = widget.selfSha256;
    final onOpenUsage = widget.onOpenUsage;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(classUsagesProvider(target));
    final usages = state.value;
    if (usages == null) {
      return state.hasError
          ? AppErrorView(error: state.error!, onRetry: () => ref.invalidate(classUsagesProvider(target)))
          : const Center(child: CircularProgressIndicator());
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      key: const Key('usages.usedBy'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ListHeader(l10n.usagesUsedBy(Formatters.count(usages.length, locale))),
        Expanded(
          child: usages.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Spacing.m),
                  child: Text(l10n.usagesNoneUsedBy, style: theme.textTheme.bodySmall),
                )
              : ListView.builder(
                  key: const PageStorageKey<String>('usages.usedBy.list'),
                  itemCount: usages.length,
                  itemBuilder: (context, index) {
                    final u = usages[index];
                    final id = (u.archiveSha256, u.entryName);
                    final expanded = _expanded.contains(id);
                    final row = _ClassRow(
                      key: Key('usages.usedBy.$index'),
                      className: u.name,
                      tooltip: '${u.archivePath}!/${u.entryName}',
                      leading: PopupOwner(
                        child: IconButton(
                          key: Key('usages.usedBy.$index.expand'),
                          tooltip: expanded ? l10n.usagesHideUses : l10n.usagesShowUses,
                          iconSize: 16,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(width: 24, height: 24),
                          icon: Icon(expanded ? Icons.expand_more : Icons.chevron_right),
                          onPressed: () => setState(() => expanded ? _expanded.remove(id) : _expanded.add(id)),
                        ),
                      ),
                      trailing: u.archiveSha256 == selfSha256 && u.useCount < 2
                          ? null
                          : Text(
                              [
                                if (u.useCount > 1) l10n.usagesUseCount(u.useCount),
                                if (u.archiveSha256 != selfSha256) ArchivesRoute.nameOf(u.archivePath),
                              ].join(' · '),
                              key: Key('usages.usedBy.$index.detail'),
                              style: theme.textTheme.bodySmall,
                            ),
                      onTap: () => onOpenUsage(u.archiveSha256, u.archivePath, u.entryName, target),
                    );
                    if (!expanded) return row;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        row,
                        _UseSites(
                          key: Key('usages.usedBy.$index.sites'),
                          usage: u,
                          target: target,
                          keyPrefix: 'usages.usedBy.$index.site',
                          onOpenUsage: onOpenUsage,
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

/// The individual uses of [target] in the class of [usage], found in its decompiled source (decompiled on
/// demand): line number and line text, each opening the class at that use.
final class _UseSites extends ConsumerWidget {
  final ClassUsageEntity usage;
  final XrefTarget target;
  final String keyPrefix;
  final OpenUsageCallback onOpenUsage;

  const _UseSites({
    required this.usage,
    required this.target,
    required this.keyPrefix,
    required this.onOpenUsage,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final provider = usageSitesProvider((sha256: usage.archiveSha256, entryName: usage.entryName, target: target));
    const indent = EdgeInsets.only(left: Spacing.m + 24 + Spacing.s, right: Spacing.m);
    return switch (ref.watch(provider)) {
      AsyncData(value: final List<UsageSite> sites) when sites.isEmpty => Padding(
        padding: indent.copyWith(top: Spacing.xs, bottom: Spacing.s),
        child: Text(l10n.usagesSitesNone, style: theme.textTheme.bodySmall),
      ),
      AsyncData(value: final List<UsageSite> sites) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (j, site) in sites.indexed)
            InkWell(
              key: Key('$keyPrefix.$j'),
              onTap: () => onOpenUsage(usage.archiveSha256, usage.archivePath, usage.entryName, target, at: site.range),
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
                      child: Text(site.lineText, style: mono, maxLines: 1, overflow: TextOverflow.ellipsis),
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

final class _UsesList extends ConsumerWidget {
  final String sha256;
  final String entryName;
  final OpenClassCallback onOpenClass;

  const _UsesList({required this.sha256, required this.entryName, required this.onOpenClass});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final key = (sha256: sha256, entryName: entryName);
    final state = ref.watch(classDependenciesProvider(key));
    final uses = state.value;
    if (uses == null) {
      return state.hasError
          ? AppErrorView(error: state.error!, onRetry: () => ref.invalidate(classDependenciesProvider(key)))
          : const Center(child: CircularProgressIndicator());
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      key: const Key('usages.uses'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ListHeader(l10n.usagesUses(Formatters.count(uses.length, locale))),
        Expanded(
          child: uses.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Spacing.m),
                  child: Text(l10n.usagesNoneUses, style: theme.textTheme.bodySmall),
                )
              : ListView.builder(
                  key: const PageStorageKey<String>('usages.uses.list'),
                  itemCount: uses.length,
                  itemBuilder: (context, index) {
                    final u = uses[index];
                    final small = theme.textTheme.bodySmall;
                    final (Widget? trailing, String? tooltip) = switch (u.resolution) {
                      ClassResolution.archive => (
                        u.archiveSha256 == sha256 ? null : Text(ArchivesRoute.nameOf(u.archivePath!), style: small),
                        '${u.archivePath}!/${u.entryName}',
                      ),
                      ClassResolution.platform => (Text(l10n.usagesPlatform, style: small), null),
                      ClassResolution.unresolved => (
                        Text(l10n.usagesUnresolved, style: small?.copyWith(color: status.warning)),
                        l10n.usagesUnresolvedHint,
                      ),
                    };
                    final archiveSha = u.archiveSha256;
                    return _ClassRow(
                      key: Key('usages.uses.$index'),
                      className: JavaDescriptors.className(u.className),
                      trailing: trailing,
                      tooltip: tooltip,
                      onTap: archiveSha == null ? null : () => onOpenClass(archiveSha, u.archivePath!, u.entryName!),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Graph of the *Usages* tab: classes using the class (or member) on the left, the classes it uses on the
/// right (class targets only), JDK classes as one node. Node keys `usages.graph.usedBy.<i>`,
/// `usages.graph.uses.<i>`, `usages.graph.platform`, `usages.graph.focus`. A user node expands like its list row
/// (`usages.graph.usedBy.<i>.expand`) into its individual uses below it (`usages.graph.usedBy.<i>.site.<j>`).
final class _UsagesGraph extends ConsumerStatefulWidget {
  final String sha256;
  final String entryName;
  final ClassInfoEntity info;
  final UsageMember? member;
  final XrefTarget target;
  final OpenClassCallback onOpenClass;
  final OpenUsageCallback onOpenUsage;

  const _UsagesGraph({
    required this.sha256,
    required this.entryName,
    required this.info,
    required this.member,
    required this.target,
    required this.onOpenClass,
    required this.onOpenUsage,
  });

  static const _id = 'usages.graph';

  @override
  ConsumerState<_UsagesGraph> createState() => _UsagesGraphState();
}

final class _UsagesGraphState extends ConsumerState<_UsagesGraph> {
  static const _id = _UsagesGraph._id;

  /// Expanded user nodes, by archive and entry (survives a reload of the graph).
  final _expanded = <(String, String)>{};

  @override
  void didUpdateWidget(_UsagesGraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _expanded.clear();
  }

  @override
  Widget build(BuildContext context) {
    final sha256 = widget.sha256;
    final entryName = widget.entryName;
    final info = widget.info;
    final target = widget.target;
    final onOpenClass = widget.onOpenClass;
    final onOpenUsage = widget.onOpenUsage;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final member = widget.member;
    final usedByState = ref.watch(classUsagesProvider(target));
    final key = (sha256: sha256, entryName: entryName);
    final usesState = member == null ? ref.watch(classDependenciesProvider(key)) : null;
    if (usedByState.hasError) {
      return AppErrorView(error: usedByState.error!, onRetry: () => ref.invalidate(classUsagesProvider(target)));
    }
    if (usesState != null && usesState.hasError) {
      return AppErrorView(error: usesState.error!, onRetry: () => ref.invalidate(classDependenciesProvider(key)));
    }
    final usedBy = usedByState.value;
    final uses = usesState?.value;
    if (usedBy == null || (member == null && uses == null)) return const Center(child: CircularProgressIndicator());

    void showList() => ref.read(dependencyViewModeProvider.notifier).select(DependencyViewMode.list);
    String packageOf(String name) => name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : '';
    String simpleOf(String name) => name.substring(name.lastIndexOf('.') + 1);

    GraphNode userNode(int i, ClassUsageEntity u) {
      final id = (u.archiveSha256, u.entryName);
      final expanded = _expanded.contains(id);
      final sites = usageSitesProvider((sha256: u.archiveSha256, entryName: u.entryName, target: target));
      return GraphNode(
        key: Key('$_id.usedBy.$i'),
        label: simpleOf(u.name),
        detail: [
          if (u.useCount > 1) l10n.usagesUseCount(u.useCount),
          u.archiveSha256 == sha256 ? packageOf(u.name) : ArchivesRoute.nameOf(u.archivePath),
        ].where((s) => s.isNotEmpty).join(' · '),
        tooltip: '${u.archivePath}!/${u.entryName}',
        weight: u.useCount,
        onTap: () => onOpenUsage(u.archiveSha256, u.archivePath, u.entryName, target),
        expanded: expanded,
        toggleTooltip: expanded ? l10n.usagesHideUses : l10n.usagesShowUses,
        onToggle: () => setState(() => expanded ? _expanded.remove(id) : _expanded.add(id)),
        expansion: expanded
            ? _GraphUseSites(usage: u, target: target, keyPrefix: '$_id.usedBy.$i.site', onOpenUsage: onOpenUsage)
            : null,
        expansionHeight: expanded ? _GraphUseSites.heightOf(ref.watch(sites)) : 0,
      );
    }

    final incoming = [for (final (i, u) in usedBy.indexed) userNode(i, u)];

    final outgoing = <GraphNode>[];
    if (uses != null) {
      final inArchives = uses.where((u) => u.resolution == ClassResolution.archive).toList()
        ..sort((a, b) => b.refCount.compareTo(a.refCount));
      final unresolved = uses.where((u) => u.resolution == ClassResolution.unresolved).toList()
        ..sort((a, b) => b.refCount.compareTo(a.refCount));
      final platform = uses.where((u) => u.resolution == ClassResolution.platform).toList()
        ..sort((a, b) => b.refCount.compareTo(a.refCount));
      for (final (i, u) in [...inArchives, ...unresolved].indexed) {
        final archiveSha = u.archiveSha256;
        final unresolvedClass = u.resolution == ClassResolution.unresolved;
        outgoing.add(
          GraphNode(
            key: Key('$_id.uses.$i'),
            label: simpleOf(u.name),
            detail: unresolvedClass
                ? l10n.usagesUnresolved
                : archiveSha == sha256
                ? packageOf(u.name)
                : ArchivesRoute.nameOf(u.archivePath!),
            tooltip: unresolvedClass ? '${u.name}\n${l10n.usagesUnresolvedHint}' : '${u.archivePath}!/${u.entryName}',
            tone: unresolvedClass ? GraphNodeTone.warning : GraphNodeTone.normal,
            weight: u.refCount,
            onTap: archiveSha == null ? null : () => onOpenClass(archiveSha, u.archivePath!, u.entryName!),
          ),
        );
      }
      if (platform.isNotEmpty) {
        const shown = 20;
        outgoing.add(
          GraphNode(
            key: const Key('$_id.platform'),
            label: l10n.dependencyGraphPlatform(platform.length),
            tooltip: [for (final u in platform.take(shown)) u.name, if (platform.length > shown) '…'].join('\n'),
            tone: GraphNodeTone.muted,
            weight: platform.fold(0, (sum, u) => sum + u.refCount),
            onTap: showList,
          ),
        );
      }
    }

    return StarGraphView(
      id: _id,
      focus: GraphNode(
        key: const Key('$_id.focus'),
        label: member == null
            ? info.simpleName
            : ClassOutline.memberLabel(member.member, isMethod: member.isMethod, simpleClassName: info.simpleName),
        detail: member == null ? packageOf(info.name) : info.simpleName,
        tooltip: info.name,
      ),
      incomingTitle: l10n.usagesUsedBy(Formatters.count(usedBy.length, locale)),
      incoming: incoming,
      outgoingTitle: uses == null ? null : l10n.usagesUses(Formatters.count(uses.length, locale)),
      outgoing: outgoing,
      moreLabel: l10n.dependencyGraphMore,
      onMore: showList,
    );
  }
}

/// The individual uses of [target] in the class of [usage] below its graph node: fixed-height rows (the graph
/// lays its nodes out by [heightOf]) of line number and line text, each opening the class at that use.
final class _GraphUseSites extends ConsumerWidget {
  static const rowHeight = 24.0;

  final ClassUsageEntity usage;
  final XrefTarget target;
  final String keyPrefix;
  final OpenUsageCallback onOpenUsage;

  const _GraphUseSites({required this.usage, required this.target, required this.keyPrefix, required this.onOpenUsage});

  /// Height for [sites]: one row per use; one row while loading, on an error or without a use.
  static double heightOf(AsyncValue<List<UsageSite>> sites) => switch (sites) {
    AsyncData(:final value) when value.isNotEmpty => value.length * rowHeight,
    _ => rowHeight,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(fontSize: 11, color: theme.colorScheme.onSurfaceVariant);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 11);
    final provider = usageSitesProvider((sha256: usage.archiveSha256, entryName: usage.entryName, target: target));
    Widget row({required Widget child, Key? key, VoidCallback? onTap}) => SizedBox(
      height: rowHeight,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ),
    );
    final rows = switch (ref.watch(provider)) {
      AsyncData(value: final List<UsageSite> sites) when sites.isEmpty => [
        row(
          child: Text(l10n.usagesSitesNone, style: muted, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
      AsyncData(value: final List<UsageSite> sites) => [
        for (final (j, site) in sites.indexed)
          row(
            key: Key('$keyPrefix.$j'),
            onTap: () => onOpenUsage(usage.archiveSha256, usage.archivePath, usage.entryName, target, at: site.range),
            child: Row(
              children: [
                SizedBox(width: 56, child: Text(l10n.usagesSiteLine(site.line), style: muted, maxLines: 1)),
                Expanded(
                  child: Text(site.lineText, style: mono, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
      ],
      AsyncError(:final error) => [
        row(
          key: Key('$keyPrefix.error'),
          onTap: () => ref.invalidate(provider),
          child: Row(
            children: [
              Icon(Icons.error_outline, size: 14, color: theme.colorScheme.error),
              const SizedBox(width: Spacing.xs),
              Expanded(
                child: Text(
                  '${appExceptionMessage(error, l10n)} · ${l10n.commonRetry}',
                  style: muted?.copyWith(color: theme.colorScheme.error),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
      _ => [row(child: const LinearProgressIndicator())],
    };
    return Material(
      key: Key(keyPrefix),
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
  }
}
