import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/extraction/state/extraction_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/state/search_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_page.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/navigation/navigation_history.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/app_backdrop.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/empty_state_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/resizable_pane.dart';
import 'package:seclous_jdecompiler/presentation/connections/connections_page.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_tab.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/dashboard_status_bar.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/dashboard_top_bar.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/no_workspace_actions.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/workspace_overview.dart';
import 'package:seclous_jdecompiler/presentation/findings/findings_page.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';
import 'package:seclous_jdecompiler/presentation/search/search_results_panel.dart';
import 'package:seclous_jdecompiler/presentation/search/search_target.dart';
import 'package:seclous_jdecompiler/presentation/workspace/create_workspace_dialog.dart';

/// Main window frame (UI guidelines §9, `mockups/3-dashboard.html`): top bar with the workspace
/// switcher and the top-level tabs, the selected tab's page and the status bar.
///
/// Without a workspace every tab shows the "no workspace" empty state with *New* / *Open* actions.
/// With one, the overview shows the scan (job, results) and the inputs; once scanned, the Archives
/// tab shows the archives list and its drill-down (detail, class view, entry view). The other tabs are
/// placeholders.
final class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

final class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  static const _newShortcut = SingleActivator(LogicalKeyboardKey.keyN, control: true);
  static const _openShortcut = SingleActivator(LogicalKeyboardKey.keyO, control: true);

  static const _backShortcut = SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true);
  static const _forwardShortcut = SingleActivator(LogicalKeyboardKey.arrowRight, alt: true);

  /// Two Shift presses within this time open Search Everywhere (like JetBrains IDEs).
  static const _doubleShiftInterval = Duration(milliseconds: 400);

  final _searchFocusNode = FocusNode(debugLabel: 'dashboard.search');

  /// Back / forward history of every view change: the selected tab, the Archives tab's drill-down (stack + top view
  /// state) and the Findings tab's filters / selection; reset when the workspace or its
  /// inventory changes (the routes point at archives of the inventory).
  var _history = NavigationHistory<_Location>(const (
    tab: DashboardTab.overview,
    stack: [],
    view: null,
    findings: null,
    connections: null,
  ));

  DashboardTab get _selectedTab => _history.current.tab;

  List<ArchivesRoute> get _archivesStack => _history.current.stack;

  /// The current entry with the given parts changed.
  _Location _current({
    DashboardTab? tab,
    List<ArchivesRoute>? stack,
    ArchivesViewLocation? Function()? view,
    FindingsLocation? findings,
    ConnectionsLocation? connections,
  }) {
    final c = _history.current;
    return (
      tab: tab ?? c.tab,
      stack: stack ?? c.stack,
      view: view == null ? c.view : view(),
      findings: findings ?? c.findings,
      connections: connections ?? c.connections,
    );
  }

  /// Records a navigation to [tab] and/or [stack]. A new stack's top view starts as its route says, or — when it
  /// was shown before (breadcrumb) — as it was last left (sub-tab, open classes).
  void _navigate({DashboardTab? tab, List<ArchivesRoute>? stack}) {
    final current = _history.current;
    final top = stack?.lastOrNull;
    final next = _current(
      tab: tab,
      stack: stack,
      view: stack == null
          ? null
          : () => top == null
                ? null
                : [current, ..._history.past].where((l) => identical(l.stack.lastOrNull, top)).firstOrNull?.view,
    );
    if (next.tab == current.tab && identical(next.stack, current.stack)) return;
    setState(() => _history.push(next));
  }

  /// The Archives tab's top view reports its state: a navigation of its own, or an update of the current entry.
  void _onViewLocationChanged(ArchivesViewLocation view, {required bool navigation}) =>
      _record(_current(view: () => view), navigation: navigation);

  /// The Findings tab reports its state: a navigation of its own, or an update of the current entry.
  void _onFindingsLocationChanged(FindingsLocation findings, {required bool navigation}) =>
      _record(_current(findings: findings), navigation: navigation);

  void _record(_Location next, {required bool navigation}) =>
      setState(() => navigation ? _history.push(next) : _history.replace(next));

  void _back() {
    if (!_history.canGoBack) return;
    setState(_history.back);
  }

  void _forward() {
    if (!_history.canGoForward) return;
    setState(_history.forward);
  }

  /// Mouse buttons 4 / 5 (back / forward) anywhere in the window.
  void _onPointerDown(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.mouse) return;
    if (event.buttons & kBackMouseButton != 0) {
      _back();
    } else if (event.buttons & kForwardMouseButton != 0) {
      _forward();
    }
  }

  void _resetHistory() => setState(
    () => _history = NavigationHistory((
      tab: _selectedTab,
      stack: const [],
      view: null,
      findings: null,
      connections: null,
    )),
  );

  void _openArchive(ArchiveSummaryEntity archive) => _navigate(
    tab: DashboardTab.archives,
    stack: [ArchiveDetailRoute(sha256: archive.sha256, path: archive.path)],
  );

  void _showArchives() => _navigate(tab: DashboardTab.archives, stack: const []);

  void _showFindings() => _navigate(tab: DashboardTab.findings);

  /// Opens a finding's archive (or the class it is about) below the archive's detail, like a search hit.
  void _openFindingArchive(String sha256, String path) => _navigate(
    tab: DashboardTab.archives,
    stack: [ArchiveDetailRoute(sha256: sha256, path: path)],
  );

  void _openFindingClass(String sha256, String path, String entryName) => _navigate(
    tab: DashboardTab.archives,
    stack: [
      ArchiveDetailRoute(sha256: sha256, path: path),
      ClassViewRoute(sha256: sha256, path: path, entryName: entryName),
    ],
  );

  /// The Connections tab reports its state: a navigation of its own, or an update of the current entry.
  void _onConnectionsLocationChanged(ConnectionsLocation connections, {required bool navigation}) =>
      _record(_current(connections: connections), navigation: navigation);

  /// Opens a class of a chain (F12) below its archive's detail; with [revealUsageOf], on its *Source* tab at that use.
  void _openConnectionClass(ConnectionClassEntity cls, {XrefTarget? revealUsageOf, CodeRange? at}) => _navigate(
    tab: DashboardTab.archives,
    stack: [
      ArchiveDetailRoute(sha256: cls.sha256, path: cls.archivePath),
      ClassViewRoute(
        sha256: cls.sha256,
        path: cls.archivePath,
        entryName: cls.entryName,
        revealUsageOf: revealUsageOf,
        revealAt: at,
      ),
    ],
  );

  // ----- search (F7) -----

  /// A popup is open: shortcuts don't open another one.
  var _searchOpen = false;

  /// Searches whose results are pinned in the panel below the pages (one tab each, no duplicates) and the shown
  /// one; empty = no panel. Cleared on a workspace switch.
  var _pinnedSearches = const <NameSearchRequest>[];
  var _activePin = 0;

  /// Pins [request] as a new tab, or shows its tab when it is pinned already.
  void _pin(NameSearchRequest request) => setState(() {
    final existing = _pinnedSearches.indexOf(request);
    if (existing >= 0) {
      _activePin = existing;
    } else {
      _pinnedSearches = [..._pinnedSearches, request];
      _activePin = _pinnedSearches.length - 1;
    }
  });

  /// Closes the tab at [index]; the tab after it (else before it) is shown when it was the shown one.
  void _unpin(int index) => setState(() {
    _pinnedSearches = [..._pinnedSearches]..removeAt(index);
    if (index < _activePin || _activePin >= _pinnedSearches.length) _activePin = _activePin > 0 ? _activePin - 1 : 0;
  });

  /// When the last lone Shift was released (double Shift).
  DateTime? _lastShift;

  /// Another key was pressed since the last Shift went down.
  var _shiftDirty = false;

  bool get _searchAvailable =>
      ref.read(workspaceProvider).value != null && (ref.read(scanSummaryProvider).value?.isScanned ?? false);

  /// Ctrl+Shift+F (Search Everywhere, *All*) and Ctrl+Shift+N (*Files*) work wherever the focus is — also in a code
  /// view or a text field — so they're handled before the focus system; a double Shift opens Search Everywhere too.
  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent && mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      final keyboard = HardwareKeyboard.instance;
      final tab = switch (event.logicalKey) {
        _ when !keyboard.isControlPressed || !keyboard.isShiftPressed || keyboard.isAltPressed => null,
        LogicalKeyboardKey.keyF => NameSearchTab.all,
        LogicalKeyboardKey.keyN => NameSearchTab.files,
        _ => null,
      };
      if (tab != null) {
        _shiftDirty = true;
        _lastShift = null;
        unawaited(_openSearchEverywhere(tab));
        return true;
      }
    }
    final shift = event.logicalKey == LogicalKeyboardKey.shiftLeft || event.logicalKey == LogicalKeyboardKey.shiftRight;
    if (!shift) {
      if (event is KeyDownEvent) {
        _shiftDirty = true;
        _lastShift = null;
      }
      return false;
    }
    if (event is KeyDownEvent) {
      _shiftDirty = false;
    } else if (event is KeyUpEvent && !_shiftDirty) {
      final now = DateTime.now();
      final last = _lastShift;
      if (last != null && now.difference(last) <= _doubleShiftInterval) {
        _lastShift = null;
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) unawaited(_openSearchEverywhere());
      } else {
        _lastShift = now;
      }
    }
    return false;
  }

  /// Search Everywhere on [tab] (Go to File = *Files*), optionally limited to [archive], then opens the picked hit.
  Future<void> _openSearchEverywhere([NameSearchTab tab = NameSearchTab.all, ArchiveScope? archive]) async {
    if (_searchOpen || !_searchAvailable) return;
    _searchOpen = true;
    final target = await showSearchEverywhere(context, tab: tab, archive: archive, onPin: _pin);
    _searchOpen = false;
    if (target != null && mounted) await _openSearchTarget(target);
  }

  void _findInArchive(String sha256, String path) =>
      unawaited(_openSearchEverywhere(NameSearchTab.all, ArchiveScope(sha256: sha256, path: path)));

  /// Opens a search hit in the Archives tab, below its archive's detail (back returns there, and further back to
  /// where the search started).
  Future<void> _openSearchTarget(SearchTarget target) async {
    final detail = ArchiveDetailRoute(sha256: target.sha256, path: target.archivePath);
    switch (target) {
      case OpenArchiveTarget():
        _navigate(tab: DashboardTab.archives, stack: [detail]);
      case OpenFileTarget(isClass: true):
        _navigate(
          tab: DashboardTab.archives,
          stack: [
            detail,
            ClassViewRoute(
              sha256: target.sha256,
              path: target.archivePath,
              entryName: target.entryName,
              find: target.find,
              declarationOf: target.declaration,
            ),
          ],
        );
      case OpenFileTarget():
        final provider = archiveContentProvider(target.sha256);
        final subscription = ref.listenManual(provider, (_, _) {});
        try {
          final content = await ref.read(provider.future);
          if (!mounted) return;
          final entry = content.entries.where((e) => e.name == target.entryName && !e.isDirectory).firstOrNull;
          _navigate(
            tab: DashboardTab.archives,
            stack: [
              detail,
              if (entry != null)
                EntryRoute(sha256: target.sha256, path: target.archivePath, entry: entry, find: target.find),
            ],
          );
        } on Object catch (e) {
          if (mounted) showAppError(ScaffoldMessenger.of(context), context, e);
        } finally {
          subscription.close();
        }
    }
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _searchFocusNode.dispose();
    super.dispose();
  }

  WorkspaceNotifier get _workspace => ref.read(workspaceProvider.notifier);

  PathPicker get _picker => ref.read(pathPickerProvider);

  void _openSettings() => Navigator.of(context).pushNamed(Routes.settings);

  /// Runs a workspace action and shows its error, if any, as a SnackBar (the open workspace stays open).
  Future<void> _run(Future<void> Function() action) async {
    await action();
    if (!mounted) return;
    final result = ref.read(workspaceProvider);
    if (result.hasError) showAppError(ScaffoldMessenger.of(context), context, result.error!);
  }

  Future<void> _newWorkspace() => showCreateWorkspaceDialog(context);

  Future<void> _openWorkspace() async {
    final directory = await _picker.pickDirectory();
    if (directory != null) await _run(() => _workspace.open(directory));
  }

  Future<void> _openRecent(String path) => _run(() => _workspace.open(path));

  Future<void> _closeWorkspace() => _run(_workspace.close);

  Future<void> _addFiles() async {
    final files = await _picker.pickFiles();
    if (files.isNotEmpty) await _run(() => _workspace.addInputs(files));
  }

  Future<void> _addFolder() async {
    final directory = await _picker.pickDirectory();
    if (directory != null) await _run(() => _workspace.addInputs([directory]));
  }

  void _forgetRecent(String path) => ref.read(recentWorkspacesProvider.notifier).forget(path);

  /// Starts a scan and reports its error or cancellation as a SnackBar once it ends.
  Future<void> _scan() async {
    await ref.read(scanJobProvider.notifier).start();
    if (!mounted) return;
    final job = ref.read(scanJobProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (job.error != null) {
      showAppError(messenger, context, job.error!);
    } else if (job.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.scanCancelled)));
    }
  }

  void _cancelScan() => ref.read(scanJobProvider.notifier).cancel();

  /// Extracts the pending archives and reports an error or cancellation as a SnackBar once it ends.
  Future<void> _extract() async {
    await ref.read(extractionJobProvider.notifier).start();
    if (!mounted) return;
    final job = ref.read(extractionJobProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (job.error != null) {
      showAppError(messenger, context, job.error!);
    } else if (job.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.extractCancelled)));
    }
  }

  void _cancelExtract() => ref.read(extractionJobProvider.notifier).cancel();

  /// Decompiles every class not decompiled yet and reports an error or cancellation as a SnackBar once it ends.
  Future<void> _decompile() async {
    await ref.read(decompileJobProvider.notifier).start();
    if (!mounted) return;
    final job = ref.read(decompileJobProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (job.error != null) {
      showAppError(messenger, context, job.error!);
    } else if (job.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.decompileCancelled)));
    }
  }

  void _cancelDecompile() => ref.read(decompileJobProvider.notifier).cancel();

  /// Builds the cross-reference index and reports an error or cancellation as a SnackBar once it ends.
  Future<void> _index() async {
    await ref.read(xrefJobProvider.notifier).start();
    if (!mounted) return;
    final job = ref.read(xrefJobProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (job.error != null) {
      showAppError(messenger, context, job.error!);
    } else if (job.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.xrefCancelled)));
    }
  }

  void _cancelIndex() => ref.read(xrefJobProvider.notifier).cancel();

  void _retrySummary() => ref
    ..invalidate(scanSummaryProvider)
    ..invalidate(extractionSummaryProvider)
    ..invalidate(decompilationSummaryProvider)
    ..invalidate(xrefSummaryProvider);

  List<Widget> _workspaceMenuItems(WorkspaceEntity? workspace, List<RecentWorkspaceEntity> recent) {
    final l10n = context.l10n;
    final others = recent.where((r) => r.path != workspace?.path).toList();

    return [
      MenuItemButton(
        key: const Key('workspaceMenu.new'),
        leadingIcon: const Icon(Icons.create_new_folder_outlined, size: 18),
        shortcut: _newShortcut,
        onPressed: _newWorkspace,
        child: Text(l10n.workspaceNew),
      ),
      MenuItemButton(
        key: const Key('workspaceMenu.open'),
        leadingIcon: const Icon(Icons.folder_open_outlined, size: 18),
        shortcut: _openShortcut,
        onPressed: _openWorkspace,
        child: Text(l10n.workspaceOpen),
      ),
      if (others.isNotEmpty) ...[
        const Divider(height: 1),
        for (final r in others)
          // Tooltip around the item: inside it, the item would merge the popup owner away (arc42 TD-1).
          AppTooltip(
            message: r.path,
            child: MenuItemButton(
              key: Key('workspaceMenu.recent.${r.path}'),
              leadingIcon: const Icon(Icons.history, size: 18),
              onPressed: () => _openRecent(r.path),
              child: Text(r.name),
            ),
          ),
      ],
      if (workspace != null) ...[
        const Divider(height: 1),
        MenuItemButton(
          key: const Key('workspaceMenu.close'),
          leadingIcon: const Icon(Icons.close, size: 18),
          onPressed: _closeWorkspace,
          child: Text(l10n.workspaceClose),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workspaceState = ref.watch(workspaceProvider);
    final workspace = workspaceState.value;
    final recent = ref.watch(recentWorkspacesProvider).value ?? const <RecentWorkspaceEntity>[];
    final summaryState = ref.watch(scanSummaryProvider);
    final summary = summaryState.value;
    final job = ref.watch(scanJobProvider);
    final extractionState = ref.watch(extractionSummaryProvider);
    final extractionJob = ref.watch(extractionJobProvider);
    final decompilationState = ref.watch(decompilationSummaryProvider);
    final decompileJob = ref.watch(decompileJobProvider);
    final xrefState = ref.watch(xrefSummaryProvider);
    final xrefJob = ref.watch(xrefJobProvider);
    // Routes point at archives of the current inventory; a switch or rescan invalidates them.
    ref
      ..listen(workspaceProvider.select((s) => s.value?.path), (_, _) {
        _resetHistory();
        setState(() {
          _pinnedSearches = const [];
          _activePin = 0;
        });
      })
      ..listen(scanSummaryProvider.select((s) => s.value?.lastScanAt), (previous, next) {
        if (previous != null && previous != next) _resetHistory();
      });

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.comma, control: true): _openSettings,
          _newShortcut: _newWorkspace,
          _openShortcut: _openWorkspace,
          _backShortcut: _back,
          _forwardShortcut: _forward,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: AppBackdrop(
              child: Column(
                children: [
                  DashboardTopBar(
                    selectedTab: _selectedTab,
                    // Clicking Archives while it is shown goes back to the archives list.
                    onTabSelected: (tab) => tab == DashboardTab.archives && tab == _selectedTab
                        ? _navigate(stack: const [])
                        : _navigate(tab: tab),
                    onBack: _history.canGoBack ? _back : null,
                    onForward: _history.canGoForward ? _forward : null,
                    workspaceName: workspace?.name,
                    workspaceMenuItems: _workspaceMenuItems(workspace, recent),
                    searchFocusNode: _searchFocusNode,
                    searchEnabled: workspace != null && (summary?.isScanned ?? false),
                    onSearch: _openSearchEverywhere,
                    searchUnavailableReason: workspace == null
                        ? l10n.dashboardSearchUnavailable
                        : l10n.dashboardSearchNotIndexed,
                    onSettingsPressed: _openSettings,
                  ),
                  SizedBox(
                    height: 2,
                    child: workspaceState.isLoading ? const LinearProgressIndicator(minHeight: 2) : null,
                  ),
                  Expanded(
                    // IndexedStack keeps each tab's state (scroll position, filters) while switching.
                    child: IndexedStack(
                      index: _selectedTab.index,
                      children: [
                        for (final tab in DashboardTab.values)
                          _TabPage(
                            tab: tab,
                            child: switch ((workspace, tab)) {
                              (null, _) => EmptyStateView(
                                icon: tab.icon,
                                title: l10n.dashboardEmptyTitle,
                                message: l10n.dashboardEmptyMessage,
                                action: NoWorkspaceActions(
                                  onNew: _newWorkspace,
                                  onOpen: _openWorkspace,
                                  recent: tab == DashboardTab.overview ? recent : const [],
                                  onOpenRecent: _openRecent,
                                  onForgetRecent: _forgetRecent,
                                ),
                              ),
                              (final WorkspaceEntity ws, DashboardTab.overview) => WorkspaceOverview(
                                workspace: ws,
                                summary: summary,
                                summaryError: summaryState.hasError
                                    ? summaryState.error
                                    : extractionState.hasError
                                    ? extractionState.error
                                    : null,
                                job: job,
                                extraction: extractionState.value,
                                extractionJob: extractionJob,
                                decompilation: decompilationState.value,
                                decompileJob: decompileJob,
                                xref: xrefState.value,
                                xrefJob: xrefJob,
                                onIndex: _index,
                                onCancelIndex: _cancelIndex,
                                onAddFiles: _addFiles,
                                onAddFolder: _addFolder,
                                onScan: _scan,
                                onCancelScan: _cancelScan,
                                onExtract: _extract,
                                onCancelExtract: _cancelExtract,
                                onDecompile: _decompile,
                                onCancelDecompile: _cancelDecompile,
                                onRetrySummary: _retrySummary,
                                onOpenArchive: _openArchive,
                                onShowAllArchives: _showArchives,
                                onShowAllFindings: _showFindings,
                              ),
                              (_, DashboardTab.archives) when summary?.isScanned ?? false => ArchivesPage(
                                stack: _archivesStack,
                                onStackChanged: (stack) => _navigate(stack: stack),
                                location: _history.current.view,
                                onLocationChanged: _onViewLocationChanged,
                                onFindInArchive: _findInArchive,
                              ),
                              (_, DashboardTab.connections) when summary?.isScanned ?? false => ConnectionsPage(
                                location: _history.current.connections,
                                onLocationChanged: _onConnectionsLocationChanged,
                                onOpenClass: _openConnectionClass,
                                onOpenUse: (user, used, {at}) => _openConnectionClass(
                                  user,
                                  revealUsageOf: XrefTarget.ofClass(used.className),
                                  at: at,
                                ),
                                onOpenConfigSite: (site) => unawaited(
                                  _openSearchTarget(
                                    OpenFileTarget(
                                      sha256: site.sha256,
                                      archivePath: site.archivePath,
                                      entryName: site.entryName,
                                      find: CodeFind(line: site.line),
                                    ),
                                  ),
                                ),
                              ),
                              (_, DashboardTab.findings) when summary?.isScanned ?? false => FindingsPage(
                                onOpenArchive: _openFindingArchive,
                                onOpenClass: _openFindingClass,
                                location: _history.current.findings,
                                onLocationChanged: _onFindingsLocationChanged,
                              ),
                              (_, _) => EmptyStateView(
                                icon: tab.icon,
                                title: l10n.dashboardNotScannedTitle,
                                message: l10n.dashboardNotScannedMessage,
                              ),
                            },
                          ),
                      ],
                    ),
                  ),
                  if (_pinnedSearches.isNotEmpty && workspace != null)
                    ResizablePane(
                      id: 'search.results',
                      side: PaneSide.bottom,
                      defaultWidth: 240,
                      minWidth: 96,
                      maxWidth: MediaQuery.sizeOf(context).height * 0.6,
                      child: SearchResultsPanel(
                        pinned: _pinnedSearches,
                        active: _activePin,
                        onSelect: (index) => setState(() => _activePin = index),
                        onClose: _unpin,
                        onOpen: (target) => unawaited(_openSearchTarget(target)),
                      ),
                    ),
                  DashboardStatusBar(workspacePath: workspace?.path),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Page of one tab. The overview of an open workspace and the archives page bring their own header;
/// every other page gets the tab title as header.
final class _TabPage extends StatelessWidget {
  final DashboardTab tab;
  final Widget child;

  const _TabPage({required this.tab, required this.child});

  @override
  Widget build(BuildContext context) {
    // The archives list has a title with its count; drill-down views a back link + breadcrumb.
    final hasOwnHeader = child is WorkspaceOverview || child is ArchivesPage;

    return Padding(
      key: Key('dashboard.page.${tab.name}'),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xl, vertical: Spacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!hasOwnHeader)
            Text(
              tab.label(context.l10n),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          Expanded(child: _ScrollableIfEmptyState(child: child)),
        ],
      ),
    );
  }
}

/// Empty states (with the recent list) can be taller than small windows; let them scroll.
/// The overview manages its own scrolling (input list).
final class _ScrollableIfEmptyState extends StatelessWidget {
  final Widget child;

  const _ScrollableIfEmptyState({required this.child});

  @override
  Widget build(BuildContext context) {
    if (child is! EmptyStateView) return child;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}

/// One entry of the navigation history: the selected tab, the Archives tab's drill-down stack and the state of
/// its top view (`null` = what the route says) and the Findings tab's state (`null` = the default).
typedef _Location = ({
  DashboardTab tab,
  List<ArchivesRoute> stack,
  ArchivesViewLocation? view,
  FindingsLocation? findings,
  ConnectionsLocation? connections,
});
