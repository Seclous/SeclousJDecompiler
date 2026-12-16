import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/bytecode/state/bytecode_provider.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_outline.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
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
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/resizable_pane.dart';

/// Class view inside the Archives tab (`mockups/d3-class-view.html`, F3.2): the archive's classes as
/// a package tree, opened classes as tabs (outline · source (F4/F5) · bytecode (F5.2, only with a JDK) · usages (F6)
/// · hex), and a side panel with class info and members (a member opens its declaration in the source).
final class ClassView extends ConsumerStatefulWidget {
  final ClassViewRoute route;

  /// Opens the archives list (first breadcrumb segment).
  final VoidCallback onOpenRoot;
  final VoidCallback? Function(String prefix) onOpenPrefix;

  /// Opens a class of another archive (usages); classes of this archive open as tabs here.
  final OpenClassCallback? onOpenClass;

  /// Opens a class of another archive with the usages of [MemberKey] (member links in the source).
  final void Function(String sha256, String path, String entryName, MemberKey member)? onOpenMemberUsages;

  /// Opens a class of another archive on its *Source* tab at its first use of a target (*Usages* rows).
  final OpenUsageCallback? onOpenUsage;

  /// Location to show (navigation history); `null` = what [route] says. A new value is applied to the
  /// view, unless it is the one the view last reported through [onLocationChanged].
  final ClassViewLocation? location;

  /// Reports a new location: a navigation of its own (another class or sub-tab, a member's usages, closed tabs) when
  /// `navigation` is set, otherwise an update of the current one (where the source was when a link is followed).
  final void Function(ClassViewLocation location, {required bool navigation})? onLocationChanged;

  const ClassView({
    required this.route,
    required this.onOpenRoot,
    required this.onOpenPrefix,
    this.onOpenClass,
    this.onOpenMemberUsages,
    this.onOpenUsage,
    this.location,
    this.onLocationChanged,
    super.key,
  });

  @override
  ConsumerState<ClassView> createState() => _ClassViewState();
}

final class _ClassViewState extends ConsumerState<ClassView> {
  static const _treeWidth = 260.0;
  static const _infoWidth = 300.0;

  final List<ArchiveEntryEntity> _open = [];
  ArchiveEntryEntity? _active;
  var _tab = ClassViewTab.outline;

  /// Member whose usages the *Usages* tab shows (`null` = the class); reset when another class is shown.
  UsageMember? _usageMember;

  /// Last location reported to or applied from the parent; only changes against it are reported.
  ClassViewLocation? _reported;

  /// Entry name to open once the archive's entries are known ([ClassViewRoute.entryName]).
  String? _pendingEntryName;

  /// Use the *Source* tab of [entry] reveals (a *Usages* row was opened); dropped by any other change, so going
  /// back to the class later doesn't jump again.
  ({ArchiveEntryEntity entry, SourceReveal reveal})? _reveal;

  /// Where the user is in the active class's source or bytecode ([ClassViewLocation.sourceAt]): set when a link is
  /// followed, a declaration or a line (`Ctrl+G`) jumped to; dropped by any other change.
  CodeRange? _sourceAt;

  /// The target whose uses the *Source* tab steps through ([ClassViewLocation.usageTarget]); set by opening a use.
  XrefTarget? _usageTarget;

  /// Finding the declaration an info-panel member asked for is a history step of its own (see
  /// [_navigateToDeclaration]).
  var _pushOnDeclaration = false;

  /// A member by key; the *Usages* tab matches it by name and descriptor.
  static UsageMember? _usageMemberOf(MemberKey? key) => key == null
      ? null
      : (member: MemberEntity(accessFlags: 0, name: key.name, descriptor: key.descriptor), isMethod: key.isMethod);

  ClassViewLocation get _location => ClassViewLocation(
    open: List.unmodifiable(_open),
    active: _active,
    tab: _tab,
    usagesOf: switch (_usageMember) {
      final m? => (name: m.member.name, descriptor: m.member.descriptor, isMethod: m.isMethod),
      null => null,
    },
    sourceAt: _sourceAt,
    usageTarget: _usageTarget,
  );

  @override
  void initState() {
    super.initState();
    if (widget.location case final location?) {
      _apply(location, keepOpen: false);
      return;
    }
    _apply(_routeLocation(), keepOpen: false);
    if (_active case final active?) {
      _applySearchReveal(active);
      _reported = _location;
      return;
    }
    if (widget.route.entryName == null) return;
    _pendingEntryName = widget.route.entryName;
    ref.listenManual(archiveContentProvider(widget.route.sha256), (_, next) {
      final content = next.value;
      final name = _pendingEntryName;
      if (content == null || name == null) return;
      _pendingEntryName = null;
      final entry = content.entries.where((e) => e.name == name).firstOrNull;
      if (entry == null) return;
      _openClass(entry);
      if (widget.route.usagesOf case final member?) _showUsages(_usageMemberOf(member)!);
      if (widget.route.revealUsageOf case final target?) _showUse(entry, target, at: widget.route.revealAt);
      setState(() => _applySearchReveal(entry));
      // Resolving the route's class is part of opening it, not a navigation.
      _reported = _location;
    }, fireImmediately: true);
  }

  @override
  void didUpdateWidget(ClassView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final location = widget.location;
    if (identical(location, oldWidget.location) || (location != null && identical(location, _reported))) return;
    // Back / forward within this view: the classes open now stay open, the restored one is shown.
    _apply(location ?? _routeLocation(), keepOpen: true);
  }

  /// A search hit ([ClassViewRoute.find], [ClassViewRoute.declarationOf]): the *Source* tab of [entry] with the find
  /// bar open / at a line, or at the member's declaration (no setState).
  void _applySearchReveal(ArchiveEntryEntity entry) {
    final route = widget.route;
    final reveal = switch ((route.declarationOf, route.find)) {
      (final member?, _) => SourceReveal.declaration((name: member.name, descriptor: member.descriptor)),
      (null, final find?) => SourceReveal.find(find),
      _ => null,
    };
    if (reveal == null) return;
    _tab = ClassViewTab.source;
    _reveal = (entry: entry, reveal: reveal);
  }

  /// What [ClassView.route] opens; the class named by [ClassViewRoute.entryName] once the entries are read.
  ClassViewLocation _routeLocation() {
    final route = widget.route;
    final entry =
        route.entry ??
        ref
            .read(archiveContentProvider(route.sha256))
            .value
            ?.entries
            .where((e) => e.name == route.entryName)
            .firstOrNull;
    return ClassViewLocation(
      open: [?entry],
      active: entry,
      tab: entry == null
          ? ClassViewTab.outline
          : route.revealUsageOf != null
          ? ClassViewTab.source
          : route.usagesOf != null
          ? ClassViewTab.usages
          : ClassViewTab.outline,
      usagesOf: entry == null ? null : route.usagesOf,
      usageTarget: entry == null ? null : route.revealUsageOf,
      sourceAt: entry == null || route.revealUsageOf == null ? null : route.revealAt,
    );
  }

  /// Shows [location] (no setState: called from initState / didUpdateWidget).
  void _apply(ClassViewLocation location, {required bool keepOpen}) {
    if (!keepOpen) _open.clear();
    for (final entry in location.open) {
      if (!_open.contains(entry)) _open.add(entry);
    }
    final active = location.active;
    if (active != null && !_open.contains(active)) _open.add(active);
    _active = active;
    _tab = location.tab;
    _usageMember = _usageMemberOf(location.usagesOf);
    _sourceAt = location.sourceAt;
    _usageTarget = location.usageTarget;
    _reveal = switch ((active, location.sourceAt, location.usageTarget)) {
      (final entry?, final at?, final target) when location.tab == ClassViewTab.source => (
        entry: entry,
        reveal: SourceReveal.at(at, target: target),
      ),
      (final entry?, null, final target?) when location.tab == ClassViewTab.source => (
        entry: entry,
        reveal: SourceReveal(target),
      ),
      (final entry?, final at?, _) when location.tab == ClassViewTab.bytecode => (
        entry: entry,
        reveal: SourceReveal.at(at),
      ),
      _ => null,
    };
    _reported = location;
  }

  /// Tells the parent about a changed location (see [ClassView.onLocationChanged]).
  void _report({required bool navigation}) {
    final location = _location;
    if (location == _reported) return;
    _reported = location;
    widget.onLocationChanged?.call(location, navigation: navigation);
  }

  void _openClass(ArchiveEntryEntity entry) => setState(() {
    if (!_open.contains(entry)) _open.add(entry);
    if (_active != entry) _usageMember = null;
    _active = entry;
    _reveal = null;
    _sourceAt = null;
    _usageTarget = null;
  });

  /// Shows [entry] as the user's choice (tree, tab strip, link): a navigation.
  void _navigateToClass(ArchiveEntryEntity entry) {
    _openClass(entry);
    _report(navigation: true);
  }

  /// The *Source* tab of the open [entry], revealing its use of [target] at [at], or its first one; the source can
  /// then step through all its uses.
  void _showUse(ArchiveEntryEntity entry, XrefTarget target, {CodeRange? at}) => setState(() {
    _tab = ClassViewTab.source;
    _reveal = (entry: entry, reveal: SourceReveal(target, range: at));
    _sourceAt = at;
    _usageTarget = target;
  });

  /// A *Usages* row or one of its uses: the user class at that use of [target] ([at]; else its first one), a tab
  /// here or another archive's class view.
  void _openUsage(String sha256, String path, String entryName, XrefTarget target, {CodeRange? at}) {
    if (sha256 != widget.route.sha256) {
      widget.onOpenUsage?.call(sha256, path, entryName, target, at: at);
      return;
    }
    final content = ref.read(archiveContentProvider(sha256)).value;
    final entry = content?.entries.where((e) => e.name == entryName).firstOrNull;
    if (entry == null) return;
    _openClass(entry);
    _showUse(entry, target, at: at);
    _report(navigation: true);
  }

  /// The step bar of the *Source* tab: another use of [target] in the shown source, as a navigation.
  void _stepUse(XrefTarget target, CodeRange at) {
    final active = _active;
    if (active == null) return;
    setState(() {
      _sourceAt = at;
      _usageTarget = target;
      _reveal = (entry: active, reveal: SourceReveal(target, range: at));
    });
    _report(navigation: true);
  }

  /// A link in the source is about to be followed: the current history entry remembers it, so going back returns
  /// to it.
  void _followLink(CodeRange at) {
    _sourceAt = at;
    _report(navigation: false);
  }

  /// A use of a member declared in the shown source: its declaration, as a navigation (back returns to the use).
  void _goToDeclaration(CodeRange declaration) {
    final active = _active;
    if (active == null) return;
    setState(() {
      _sourceAt = declaration;
      _usageTarget = null;
      _reveal = (entry: active, reveal: SourceReveal.at(declaration));
    });
    _report(navigation: true);
  }

  /// `Ctrl+G` in the *Source* / *Bytecode* tab: line [to], as a navigation. The current history entry first remembers
  /// the line the view was at ([from]), so back returns there.
  void _goToLine(CodeRange? from, CodeRange to) {
    final active = _active;
    if (active == null) return;
    if (from != null) {
      _sourceAt = from;
      _report(navigation: false);
    }
    setState(() {
      _sourceAt = to;
      _usageTarget = null;
      _reveal = (entry: active, reveal: SourceReveal.at(to));
    });
    _report(navigation: true);
  }

  /// Opens [entryName] of archive [sha256]: as a tab when it is in this archive, otherwise via the parent.
  void _openOtherClass(String sha256, String path, String entryName) {
    if (sha256 == widget.route.sha256) {
      final content = ref.read(archiveContentProvider(sha256)).value;
      final entry = content?.entries.where((e) => e.name == entryName).firstOrNull;
      if (entry != null) _navigateToClass(entry);
      return;
    }
    widget.onOpenClass?.call(sha256, path, entryName);
  }

  void _showUsages(UsageMember member) => setState(() {
    _usageMember = member;
    _tab = ClassViewTab.usages;
    _reveal = null;
    _sourceAt = null;
    _usageTarget = null;
  });

  /// A member of the info panel: its declaration in the *Source* tab, scrolled into view and flashed, as a
  /// navigation. Its range is only known once the source is loaded ([_declarationRevealed]): when switching to
  /// the tab was no history step of its own (already there), finding it is.
  void _navigateToDeclaration(UsageMember member) {
    final active = _active;
    if (active == null) return;
    setState(() {
      _tab = ClassViewTab.source;
      _reveal = (
        entry: active,
        reveal: SourceReveal.declaration((name: member.member.name, descriptor: member.member.descriptor)),
      );
      _sourceAt = null;
      _usageTarget = null;
    });
    final before = _reported;
    _report(navigation: true);
    _pushOnDeclaration = identical(_reported, before);
  }

  /// The revealed declaration was found at [at]: the history entry remembers it (back / forward flash it again).
  void _declarationRevealed(SourceReveal reveal, CodeRange at) {
    if (!mounted || !identical(_reveal?.reveal, reveal)) return;
    final push = _pushOnDeclaration;
    _pushOnDeclaration = false;
    _sourceAt = at;
    _report(navigation: push);
  }

  /// When exactly one class uses [target], opens that class at its use (like its *Usages* row) instead of the list
  /// or graph and returns `true`. The index stores one row per using class, so this is "one user", whose first use
  /// is shown. `false` without an index, with no or several users, or when loading them fails (the *Usages* tab
  /// then shows why).
  Future<bool> _openSingleUse(XrefTarget target) async {
    final provider = classUsagesProvider(target);
    // Keep the auto-dispose provider alive (and its result cached for the Usages tab) while waiting.
    final subscription = ref.listenManual(provider, (_, _) {});
    try {
      final usages = await ref.read(provider.future);
      if (!mounted || usages.length != 1 || usages.single.useCount != 1) return false;
      final u = usages.single;
      _openUsage(u.archiveSha256, u.archivePath, u.entryName, target);
      return true;
    } on Object {
      return false;
    } finally {
      subscription.close();
    }
  }

  /// A member link in the source: its usages, in the owner's class view (a tab here, or another archive's), or its
  /// only user directly.
  Future<void> _showMemberUsages(MemberReferenceEntity m) async {
    final target = XrefTarget.ofMember(m.ownerClass, kind: m.kind, name: m.name, descriptor: m.descriptor);
    if (await _openSingleUse(target) || !mounted) return;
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
    _report(navigation: true);
  }

  void _selectTab(ClassViewTab tab) {
    setState(() {
      _tab = tab;
      _reveal = null;
      _sourceAt = null;
      _usageTarget = null;
    });
    _report(navigation: true);
  }

  void _selectUsageMember(UsageMember? member) {
    setState(() => _usageMember = member);
    _report(navigation: true);
  }

  void _close(ArchiveEntryEntity entry) {
    setState(() {
      final index = _open.indexOf(entry);
      _open.removeAt(index);
      if (_active == entry) {
        _active = _open.isEmpty ? null : _open[index.clamp(0, _open.length - 1)];
        _sourceAt = null;
        _usageTarget = null;
      }
    });
    _report(navigation: true);
  }

  /// Closes [entries]; if the active class is among them, [focus] becomes active (when still open).
  void _closeMany(Iterable<ArchiveEntryEntity> entries, ArchiveEntryEntity? focus) {
    setState(() {
      final closing = entries.toSet();
      _open.removeWhere(closing.contains);
      if (closing.contains(_active)) {
        _active = _open.contains(focus) ? focus : null;
        _sourceAt = null;
        _usageTarget = null;
      }
    });
    _report(navigation: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sha256 = widget.route.sha256;
    final bytecode = ref.watch(bytecodeAvailableProvider);
    // The bytecode tab disappears when the Java setting no longer points to a JDK.
    final tab = _tab == ClassViewTab.bytecode && !bytecode ? ClassViewTab.outline : _tab;
    final contentState = ref.watch(archiveContentProvider(sha256));
    final active = _active;
    final path = active == null ? widget.route.path : '${widget.route.path}!/${active.name}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchivePathBreadcrumb(onOpenRoot: widget.onOpenRoot, path: path, onOpenPrefix: widget.onOpenPrefix),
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
                                tree: EntryTree.classes(content.entries, nested: true),
                                onOpen: _navigateToClass,
                                selected: active,
                                expandAll: content.classEntries.length <= 200,
                                locateTooltip: l10n.classViewTreeLocate,
                                expandButtons: true,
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
                                  onSelect: _navigateToClass,
                                  onClose: _close,
                                  onCloseMany: _closeMany,
                                ),
                                _SubTabs(tab: tab, showBytecode: bytecode, onSelect: _selectTab),
                                const Divider(height: 1),
                                Expanded(
                                  child: _ClassBody(
                                    // PageStorageKey: code views below keep their scroll offsets per class and
                                    // sub-tab when the user switches away and back (see CodeScrollView).
                                    key: PageStorageKey((sha256, active, tab)),
                                    sha256: sha256,
                                    entry: active,
                                    tab: tab,
                                    usageMember: _usageMember,
                                    onSelectUsageMember: _selectUsageMember,
                                    onOpenClass: _openOtherClass,
                                    onOpenMemberUsages: _showMemberUsages,
                                    onOpenUsage: _openUsage,
                                    onFollowLink: _followLink,
                                    onGoToDeclaration: _goToDeclaration,
                                    onDeclarationRevealed: _declarationRevealed,
                                    onStepUse: _stepUse,
                                    onGoToLine: _goToLine,
                                    reveal: _reveal?.entry == active ? _reveal?.reveal : null,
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
                        child: _ClassInfoPanel(
                          sha256: sha256,
                          entry: active,
                          onShowDeclaration: _navigateToDeclaration,
                        ),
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
  final ClassViewTab tab;

  /// The configured Java has `javap` (F5.2); otherwise the bytecode tab is hidden.
  final bool showBytecode;
  final ValueChanged<ClassViewTab> onSelect;

  const _SubTabs({required this.tab, required this.showBytecode, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget chip(String label, ClassViewTab value, {String? tooltip}) {
      final chip = ChoiceChip(
        key: Key('classView.sub.${value.name}'),
        label: Text(label),
        selected: value == tab,
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
        onSelected: (_) => onSelect(value),
      );
      return tooltip == null
          ? chip
          : PopupOwner(
              child: AppTooltip(message: tooltip, child: chip),
            );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.s),
      child: Wrap(
        spacing: Spacing.s,
        children: [
          chip(l10n.classViewOutline, ClassViewTab.outline),
          chip(l10n.classViewSource, ClassViewTab.source, tooltip: l10n.classViewCodeShortcuts),
          if (showBytecode) chip(l10n.classViewBytecode, ClassViewTab.bytecode, tooltip: l10n.classViewCodeShortcuts),
          chip(l10n.classViewUsages, ClassViewTab.usages),
          chip(l10n.classViewHex, ClassViewTab.hex),
        ],
      ),
    );
  }
}

final class _ClassBody extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;
  final ClassViewTab tab;
  final UsageMember? usageMember;
  final ValueChanged<UsageMember?> onSelectUsageMember;
  final OpenClassCallback onOpenClass;
  final ValueChanged<MemberReferenceEntity> onOpenMemberUsages;
  final OpenUsageCallback onOpenUsage;
  final SourceReveal? reveal;
  final ValueChanged<CodeRange> onFollowLink;
  final ValueChanged<CodeRange> onGoToDeclaration;
  final DeclarationRevealedCallback onDeclarationRevealed;
  final StepUseCallback onStepUse;
  final GoToLineCallback onGoToLine;

  const _ClassBody({
    required this.sha256,
    required this.entry,
    required this.tab,
    required this.usageMember,
    required this.onSelectUsageMember,
    required this.onOpenClass,
    required this.onOpenMemberUsages,
    required this.onOpenUsage,
    required this.reveal,
    required this.onFollowLink,
    required this.onGoToDeclaration,
    required this.onDeclarationRevealed,
    required this.onStepUse,
    required this.onGoToLine,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (sha256: sha256, entry: entry);
    switch (tab) {
      case ClassViewTab.source:
        return SourceView(
          sha256: sha256,
          entry: entry,
          onOpenClass: onOpenClass,
          onOpenMemberUsages: onOpenMemberUsages,
          reveal: reveal,
          onFollowLink: onFollowLink,
          onGoToDeclaration: onGoToDeclaration,
          onDeclarationRevealed: onDeclarationRevealed,
          onStepUse: onStepUse,
          onGoToLine: onGoToLine,
        );
      case ClassViewTab.bytecode:
        return BytecodeView(sha256: sha256, entry: entry, reveal: reveal, onGoToLine: onGoToLine);
      case ClassViewTab.usages:
        return UsagesView(
          sha256: sha256,
          entry: entry,
          member: usageMember,
          onSelectMember: onSelectUsageMember,
          onOpenClass: onOpenClass,
          onOpenUsage: onOpenUsage,
        );
      case ClassViewTab.hex:
        final state = ref.watch(entryContentProvider(key));
        return state.when(
          data: (content) => HexView(bytes: content.bytes),
          error: (error, _) => AppErrorView(error: error, onRetry: () => ref.invalidate(entryContentProvider(key))),
          loading: () => const Center(child: CircularProgressIndicator()),
        );
      case ClassViewTab.outline:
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

  /// Shows where a member is declared in the source.
  final ValueChanged<UsageMember> onShowDeclaration;

  const _ClassInfoPanel({required this.sha256, required this.entry, required this.onShowDeclaration});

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
        onTap: () => onShowDeclaration((member: m, isMethod: isMethod)),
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
