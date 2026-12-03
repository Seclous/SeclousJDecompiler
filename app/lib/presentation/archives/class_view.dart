import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/bytecode/state/bytecode_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_outline.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/archive_nav.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/bytecode_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/entry_tree_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/source_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/usages_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/code_scroll_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/hex_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/resizable_pane.dart';

enum _ClassTab { outline, source, bytecode, usages, hex }

/// Class view inside the Archives tab (`mockups/d3-class-view.html`, F3.2): the archive's classes as
/// a package tree, opened classes as tabs (outline · source (F4/F5) · bytecode (F5.2, only with a JDK) · usages (F6)
/// · hex), and a side panel with class info and members (a member opens its usages).
final class ClassView extends ConsumerStatefulWidget {
  final ClassViewRoute route;
  final String backLabel;
  final VoidCallback onBack;
  final VoidCallback? Function(String prefix) onOpenPrefix;

  /// Opens a class of another archive (usages); classes of this archive open as tabs here.
  final OpenClassCallback? onOpenClass;

  /// Opens a class of another archive with the usages of [MemberKey] (member links in the source).
  final void Function(String sha256, String path, String entryName, MemberKey member)? onOpenMemberUsages;

  const ClassView({
    required this.route,
    required this.backLabel,
    required this.onBack,
    required this.onOpenPrefix,
    this.onOpenClass,
    this.onOpenMemberUsages,
    super.key,
  });

  @override
  ConsumerState<ClassView> createState() => _ClassViewState();
}

final class _ClassViewState extends ConsumerState<ClassView> {
  static const _treeWidth = 260.0;
  static const _infoWidth = 300.0;

  late final List<ArchiveEntryEntity> _open = [?widget.route.entry];
  late ArchiveEntryEntity? _active = widget.route.entry;
  late var _tab = widget.route.usagesOf == null ? _ClassTab.outline : _ClassTab.usages;

  /// Member whose usages the *Usages* tab shows (`null` = the class); reset when another class is shown.
  late UsageMember? _usageMember = _usageMemberOf(widget.route.usagesOf);

  /// A member by key; the *Usages* tab matches it by name and descriptor.
  static UsageMember? _usageMemberOf(MemberKey? key) => key == null
      ? null
      : (member: MemberEntity(accessFlags: 0, name: key.name, descriptor: key.descriptor), isMethod: key.isMethod);

  /// Entry name to open once the archive's entries are known ([ClassViewRoute.entryName]).
  late String? _pendingEntryName = widget.route.entry == null ? widget.route.entryName : null;

  @override
  void initState() {
    super.initState();
    if (_pendingEntryName != null) {
      ref.listenManual(archiveContentProvider(widget.route.sha256), (_, next) {
        final content = next.value;
        final name = _pendingEntryName;
        if (content == null || name == null) return;
        _pendingEntryName = null;
        final entry = content.entries.where((e) => e.name == name).firstOrNull;
        if (entry == null) return;
        _openClass(entry);
        if (widget.route.usagesOf case final member?) _showUsages(_usageMemberOf(member)!);
      }, fireImmediately: true);
    }
  }

  void _openClass(ArchiveEntryEntity entry) => setState(() {
    if (!_open.contains(entry)) _open.add(entry);
    if (_active != entry) _usageMember = null;
    _active = entry;
  });

  /// Opens [entryName] of archive [sha256]: as a tab when it is in this archive, otherwise via the parent.
  void _openOtherClass(String sha256, String path, String entryName) {
    if (sha256 == widget.route.sha256) {
      final content = ref.read(archiveContentProvider(sha256)).value;
      final entry = content?.entries.where((e) => e.name == entryName).firstOrNull;
      if (entry != null) _openClass(entry);
      return;
    }
    widget.onOpenClass?.call(sha256, path, entryName);
  }

  void _showUsages(UsageMember member) => setState(() {
    _usageMember = member;
    _tab = _ClassTab.usages;
  });

  /// A member link in the source: its usages, in the owner's class view (a tab here, or another archive's).
  void _showMemberUsages(MemberReferenceEntity m) {
    final key = (name: m.name, descriptor: m.descriptor, isMethod: m.isMethod);
    if (m.archiveSha256 != widget.route.sha256) {
      widget.onOpenMemberUsages?.call(m.archiveSha256, m.archivePath, m.entryName, key);
      return;
    }
    final content = ref.read(archiveContentProvider(m.archiveSha256)).value;
    final entry = content?.entries.where((e) => e.name == m.entryName).firstOrNull;
    if (entry == null) return;
    _openClass(entry);
    _showUsages(_usageMemberOf(key)!);
  }

  void _close(ArchiveEntryEntity entry) => setState(() {
    final index = _open.indexOf(entry);
    _open.removeAt(index);
    if (_active == entry) _active = _open.isEmpty ? null : _open[index.clamp(0, _open.length - 1)];
  });

  /// Closes [entries]; if the active class is among them, [focus] becomes active (when still open).
  void _closeMany(Iterable<ArchiveEntryEntity> entries, ArchiveEntryEntity? focus) => setState(() {
    final closing = entries.toSet();
    _open.removeWhere(closing.contains);
    if (closing.contains(_active)) _active = _open.contains(focus) ? focus : null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sha256 = widget.route.sha256;
    final bytecode = ref.watch(bytecodeAvailableProvider);
    // The bytecode tab disappears when the Java setting no longer points to a JDK.
    final tab = _tab == _ClassTab.bytecode && !bytecode ? _ClassTab.outline : _tab;
    final contentState = ref.watch(archiveContentProvider(sha256));
    final active = _active;
    final path = active == null ? widget.route.path : '${widget.route.path}!/${active.name}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BackLink(label: widget.backLabel, onPressed: widget.onBack),
        const SizedBox(height: Spacing.xs),
        ArchivePathBreadcrumb(path: path, onOpenPrefix: widget.onOpenPrefix),
        const SizedBox(height: Spacing.s),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showTree = constraints.maxWidth >= 760;
              final showInfo = constraints.maxWidth >= 1100;
              final content = contentState.value;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showTree)
                    ResizablePane(
                      id: 'classView.tree',
                      side: PaneSide.left,
                      defaultWidth: _treeWidth,
                      minWidth: 160,
                      maxWidth: constraints.maxWidth * 0.4,
                      child: _Panel(
                        title: widget.route.archiveName,
                        child: content != null
                            ? EntryTreeView(
                                keyPrefix: 'classView.tree',
                                tree: EntryTree.classes(content.entries),
                                onOpen: _openClass,
                                selected: active,
                                expandAll: content.classEntries.length <= 200,
                              )
                            : contentState.hasError
                            ? AppErrorView(error: contentState.error!)
                            : const Center(child: CircularProgressIndicator()),
                      ),
                    ),
                  Expanded(
                    child: _Panel(
                      child: active == null
                          ? Center(child: Text(l10n.classViewPick, style: Theme.of(context).textTheme.bodySmall))
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _OpenTabs(
                                  open: _open,
                                  active: active,
                                  onSelect: _openClass,
                                  onClose: _close,
                                  onCloseMany: _closeMany,
                                ),
                                _SubTabs(
                                  tab: tab,
                                  showBytecode: bytecode,
                                  onSelect: (tab) => setState(() => _tab = tab),
                                ),
                                const Divider(height: 1),
                                Expanded(
                                  child: _ClassBody(
                                    key: ValueKey((active, tab)),
                                    sha256: sha256,
                                    entry: active,
                                    tab: tab,
                                    usageMember: _usageMember,
                                    onSelectUsageMember: (member) => setState(() => _usageMember = member),
                                    onOpenClass: _openOtherClass,
                                    onOpenMemberUsages: _showMemberUsages,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  if (showInfo && active != null)
                    ResizablePane(
                      id: 'classView.info',
                      side: PaneSide.right,
                      defaultWidth: _infoWidth,
                      minWidth: 200,
                      maxWidth: constraints.maxWidth * 0.4,
                      child: _Panel(
                        title: l10n.classViewInfo,
                        child: _ClassInfoPanel(sha256: sha256, entry: active, onShowUsages: _showUsages),
                      ),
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

final class _Panel extends StatelessWidget {
  final String? title;
  final Widget child;

  const _Panel({required this.child, this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, Spacing.s),
              child: Text(title!, style: theme.textTheme.titleSmall, overflow: TextOverflow.ellipsis),
            ),
            const Divider(height: 1),
          ],
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Strip of the opened classes. Tabs that don't fit collapse into a trailing three-dots menu listing every
/// open class; the active tab always stays visible. Right-clicking a tab offers close / others / left / right / all.
final class _OpenTabs extends StatelessWidget {
  static const _height = 36.0;
  static const _closeSize = 28.0;
  static const _menuButtonWidth = 40.0;

  final List<ArchiveEntryEntity> open;
  final ArchiveEntryEntity active;
  final ValueChanged<ArchiveEntryEntity> onSelect;
  final ValueChanged<ArchiveEntryEntity> onClose;

  /// Closes the given tabs; the second argument becomes active if the active tab is among them.
  final void Function(Iterable<ArchiveEntryEntity> entries, ArchiveEntryEntity? focus) onCloseMany;

  const _OpenTabs({
    required this.open,
    required this.active,
    required this.onSelect,
    required this.onClose,
    required this.onCloseMany,
  });

  /// Bulk-close actions relative to [entry] (keys `classView.<action>.<entryIndex>` under [keyPrefix]).
  List<Widget> _closeActions(BuildContext context, ArchiveEntryEntity entry, String keyPrefix) {
    final l10n = context.l10n;
    final index = open.indexOf(entry);
    final others = [
      for (final e in open)
        if (e != entry) e,
    ];
    MenuItemButton item(String action, String label, Iterable<ArchiveEntryEntity> entries, ArchiveEntryEntity? focus) =>
        MenuItemButton(
          key: Key('$keyPrefix.$action.${entry.index}'),
          onPressed: entries.isEmpty ? null : () => onCloseMany(entries, focus),
          child: Text(label),
        );
    return [
      item('closeOthers', l10n.classViewCloseOthers, others, entry),
      item('closeLeft', l10n.classViewCloseLeft, open.sublist(0, index), entry),
      item('closeRight', l10n.classViewCloseRight, open.sublist(index + 1), entry),
      item('closeAll', l10n.classViewCloseAll, open, null),
    ];
  }

  /// Upper bound of a tab's width (label measured in the bolder, active weight).
  static double _tabWidth(BuildContext context, ArchiveEntryEntity entry) {
    final style = (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(fontWeight: FontWeight.w600);
    final painter = TextPainter(
      text: TextSpan(text: entry.simpleClassName, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = Spacing.m + painter.width + Spacing.xs + _closeSize + Spacing.xs;
    painter.dispose();
    return width.ceilToDouble();
  }

  /// The open tabs (in order) that fit into [maxWidth] next to the menu button; `null` when all of them fit.
  List<ArchiveEntryEntity>? _visible(BuildContext context, double maxWidth) {
    final widths = [for (final entry in open) _tabWidth(context, entry)];
    if (widths.fold(0.0, (a, b) => a + b) <= maxWidth) return null;

    final available = maxWidth - _menuButtonWidth;
    final activeWidth = widths[open.indexOf(active)];
    final visible = <ArchiveEntryEntity>[];
    var used = 0.0;
    for (var i = 0; i < open.length; i++) {
      final entry = open[i];
      // Keep room for the active tab until it has been placed.
      final reserve = visible.contains(active) || entry == active ? 0.0 : activeWidth;
      if (used + widths[i] + reserve > available) break;
      visible.add(entry);
      used += widths[i];
    }
    if (!visible.contains(active)) visible.add(active);
    return visible;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final visible = _visible(context, constraints.maxWidth);
          return Row(
            children: [
              Flexible(
                child: ClipRect(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (final entry in visible ?? open) _tab(context, entry)],
                  ),
                ),
              ),
              if (visible != null)
                PopupOwner(
                  child: MenuAnchor(
                    menuChildren: [
                      for (final entry in open)
                        // Tooltip around the item: inside it, the item would merge the popup owner away (TD-1).
                        AppTooltip(
                          message: entry.name,
                          child: MenuItemButton(
                            key: Key('classView.tabMenu.${entry.index}'),
                            trailingIcon: entry == active ? const Icon(Icons.check, size: 18) : null,
                            onPressed: () => onSelect(entry),
                            child: Text(entry.simpleClassName),
                          ),
                        ),
                      const Divider(height: 1),
                      ..._closeActions(context, active, 'classView.tabMenu'),
                    ],
                    builder: (context, controller, child) => PopupOwner(
                      child: IconButton(
                        key: const Key('classView.tabsMenu'),
                        tooltip: l10n.classViewTabsMenuTooltip(open.length),
                        iconSize: 20,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.more_horiz),
                        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _tab(BuildContext context, ArchiveEntryEntity entry) => _ContextMenu(
    key: ValueKey(entry),
    menuChildren: [
      MenuItemButton(
        key: Key('classView.tabContext.close.${entry.index}'),
        onPressed: () => onClose(entry),
        child: Text(context.l10n.classViewCloseTab),
      ),
      ..._closeActions(context, entry, 'classView.tabContext'),
    ],
    child: _tabBody(context, entry),
  );

  Widget _tabBody(BuildContext context, ArchiveEntryEntity entry) {
    final theme = Theme.of(context);
    final selected = entry == active;
    return Semantics(
      selected: selected,
      child: InkWell(
        key: Key('classView.tab.${entry.index}'),
        onTap: () => onSelect(entry),
        child: Container(
          padding: const EdgeInsets.only(left: Spacing.m, right: Spacing.xs),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: selected ? theme.colorScheme.primary : Colors.transparent, width: 2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                entry.simpleClassName,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.normal),
              ),
              const SizedBox(width: Spacing.xs),
              PopupOwner(
                child: IconButton(
                  key: Key('classView.close.${entry.index}'),
                  tooltip: context.l10n.classViewCloseTab,
                  iconSize: 14,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: _closeSize, height: _closeSize),
                  icon: const Icon(Icons.close),
                  onPressed: () => onClose(entry),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens [menuChildren] at the pointer on a right click (secondary tap) on [child].
final class _ContextMenu extends StatefulWidget {
  final List<Widget> menuChildren;
  final Widget child;

  const _ContextMenu({required this.menuChildren, required this.child, super.key});

  @override
  State<_ContextMenu> createState() => _ContextMenuState();
}

final class _ContextMenuState extends State<_ContextMenu> {
  final _controller = MenuController();

  @override
  Widget build(BuildContext context) => PopupOwner(
    child: MenuAnchor(
      controller: _controller,
      menuChildren: widget.menuChildren,
      child: GestureDetector(
        onSecondaryTapDown: (details) => _controller.open(position: details.localPosition),
        child: widget.child,
      ),
    ),
  );
}

final class _SubTabs extends StatelessWidget {
  final _ClassTab tab;

  /// The configured Java has `javap` (F5.2); otherwise the bytecode tab is hidden.
  final bool showBytecode;
  final ValueChanged<_ClassTab> onSelect;

  const _SubTabs({required this.tab, required this.showBytecode, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget chip(String label, _ClassTab value) => ChoiceChip(
      key: Key('classView.sub.${value.name}'),
      label: Text(label),
      selected: value == tab,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onSelect(value),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.s),
      child: Wrap(
        spacing: Spacing.s,
        children: [
          chip(l10n.classViewOutline, _ClassTab.outline),
          chip(l10n.classViewSource, _ClassTab.source),
          if (showBytecode) chip(l10n.classViewBytecode, _ClassTab.bytecode),
          chip(l10n.classViewUsages, _ClassTab.usages),
          chip(l10n.classViewHex, _ClassTab.hex),
        ],
      ),
    );
  }
}

final class _ClassBody extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;
  final _ClassTab tab;
  final UsageMember? usageMember;
  final ValueChanged<UsageMember?> onSelectUsageMember;
  final OpenClassCallback onOpenClass;
  final ValueChanged<MemberReferenceEntity> onOpenMemberUsages;

  const _ClassBody({
    required this.sha256,
    required this.entry,
    required this.tab,
    required this.usageMember,
    required this.onSelectUsageMember,
    required this.onOpenClass,
    required this.onOpenMemberUsages,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (sha256: sha256, entry: entry);
    switch (tab) {
      case _ClassTab.source:
        return SourceView(
          sha256: sha256,
          entry: entry,
          onOpenClass: onOpenClass,
          onOpenMemberUsages: onOpenMemberUsages,
        );
      case _ClassTab.bytecode:
        return BytecodeView(sha256: sha256, entry: entry);
      case _ClassTab.usages:
        return UsagesView(
          sha256: sha256,
          entry: entry,
          member: usageMember,
          onSelectMember: onSelectUsageMember,
          onOpenClass: onOpenClass,
        );
      case _ClassTab.hex:
        final state = ref.watch(entryContentProvider(key));
        return state.when(
          data: (content) => HexView(bytes: content.bytes),
          error: (error, _) => AppErrorView(error: error, onRetry: () => ref.invalidate(entryContentProvider(key))),
          loading: () => const Center(child: CircularProgressIndicator()),
        );
      case _ClassTab.outline:
        final state = ref.watch(classInfoProvider(key));
        return state.when(
          data: (info) {
            final text = ClassOutline.render(info);
            final style = Theme.of(context).extension<CodeTheme>()!.textStyle;
            return CodeScrollView(
              horizontalKey: const Key('classView.outline.hscroll'),
              contentWidth: CodeScrollView.linesWidth(context, text.split('\n'), style) + 2 * Spacing.l,
              builder: (context, vertical) => SingleChildScrollView(
                controller: vertical,
                padding: const EdgeInsets.all(Spacing.l),
                child: SelectableText(text, key: const Key('classView.outline'), style: style),
              ),
            );
          },
          error: (error, _) => AppErrorView(error: error, onRetry: () => ref.invalidate(classInfoProvider(key))),
          loading: () => const Center(child: CircularProgressIndicator()),
        );
    }
  }
}

final class _ClassInfoPanel extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;
  final ValueChanged<UsageMember> onShowUsages;

  const _ClassInfoPanel({required this.sha256, required this.entry, required this.onShowUsages});

  static String kindLabel(ClassKind kind, AppLocalizations l10n) => switch (kind) {
    ClassKind.classType => l10n.classKindClass,
    ClassKind.interfaceType => l10n.classKindInterface,
    ClassKind.annotationType => l10n.classKindAnnotation,
    ClassKind.enumType => l10n.classKindEnum,
    ClassKind.recordType => l10n.classKindRecord,
    ClassKind.module => l10n.classKindModule,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final muted = theme.textTheme.bodySmall;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final state = ref.watch(classInfoProvider((sha256: sha256, entry: entry)));
    final info = state.value;
    if (info == null) {
      return state.hasError ? AppErrorView(error: state.error!) : const Center(child: CircularProgressIndicator());
    }

    String yesNo(bool value) => value ? l10n.commonYes : l10n.commonNo;
    Widget value(String text, {bool code = false}) =>
        SelectableText(text, style: code ? mono : theme.textTheme.bodyMedium);

    final methods = info.methods.where((m) => !m.isSynthetic).toList();
    final fields = info.fields.where((f) => !f.isSynthetic).toList();

    Widget member(MemberEntity m, {required bool isMethod}) => AppTooltip(
      message: isMethod ? ClassOutline.method(m, info.simpleName) : ClassOutline.field(m),
      child: InkWell(
        key: Key('classView.member.${m.name}${m.descriptor}'),
        onTap: () => onShowUsages((member: m, isMethod: isMethod)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              SizedBox(
                width: 14,
                child: Text(m.visibility, style: mono.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ),
              Icon(
                isMethod ? Icons.functions : Icons.label_outline,
                size: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: Spacing.xs),
              Expanded(
                child: Text(
                  ClassOutline.memberLabel(m, isMethod: isMethod, simpleClassName: info.simpleName),
                  style: m.isStatic ? mono.copyWith(fontStyle: FontStyle.italic) : mono,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return ListView(
      key: const Key('classView.info'),
      padding: const EdgeInsets.all(Spacing.m),
      children: [
        KeyValueList(
          labelWidth: 96,
          rows: [
            (l10n.classInfoName, value(info.name, code: true)),
            (l10n.classInfoKind, value(kindLabel(info.kind, l10n))),
            (l10n.classInfoVersion, value(l10n.classInfoVersionValue('${info.major}.${info.minor}', info.javaVersion))),
            (l10n.classInfoAccess, value(AccessFlags.classFlagNames(info.accessFlags).join(' '), code: true)),
            if (info.superClassName != null) (l10n.classInfoExtends, value(info.superClassName!, code: true)),
            if (info.interfaceNames.isNotEmpty)
              (l10n.classInfoImplements, value(info.interfaceNames.join('\n'), code: true)),
            if (info.sourceFile != null) (l10n.classInfoSourceFile, value(info.sourceFile!, code: true)),
            if (info.signature != null) (l10n.classInfoSignature, value(info.signature!, code: true)),
            (
              l10n.classInfoDebug,
              value(l10n.classInfoDebugValue(yesNo(info.hasLineNumbers), yesNo(info.hasLocalVariables))),
            ),
            if (info.isDeprecated) (l10n.classInfoDeprecated, value(l10n.commonYes)),
            (l10n.classInfoConstantPool, value(Formatters.count(info.constantPoolCount, locale))),
            (l10n.overviewColumnSize, value(Formatters.bytes(info.size, locale))),
          ],
        ),
        const SizedBox(height: Spacing.m),
        Text(l10n.classInfoFields(fields.length), style: muted?.copyWith(fontWeight: FontWeight.w600)),
        for (final f in fields) member(f, isMethod: false),
        const SizedBox(height: Spacing.m),
        Text(l10n.classInfoMethods(methods.length), style: muted?.copyWith(fontWeight: FontWeight.w600)),
        for (final m in methods) member(m, isMethod: true),
      ],
    );
  }
}
