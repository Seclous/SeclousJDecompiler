import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/layout/domain/dependency_view_mode.dart';
import 'package:seclous_jdecompiler/core/layout/state/dependency_view_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/build_index_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/empty_state_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/star_graph_view.dart';
import 'package:seclous_jdecompiler/presentation/connections/class_picker_dialog.dart';
import 'package:seclous_jdecompiler/presentation/connections/connection_graph_view.dart';
import 'package:seclous_jdecompiler/presentation/connections/connection_list_view.dart';
import 'package:seclous_jdecompiler/presentation/connections/connection_type_label.dart';

/// What the Connections tab shows of a search: the chains A → B, or the meeting points of A and B (F12.9).
enum ConnectionsView { chains, meetings }

/// State of the Connections tab that the navigation history restores: the inputs, whether their search is shown,
/// the [view] and the selected chain or meeting point (an index into the shown chains of A → B, resp. into
/// [ConnectionMeetingsEntity.all]).
final class ConnectionsLocation {
  final ConnectionClassRef? from;
  final ConnectionClassRef? to;
  final int maxHops;

  /// Connection types the search may use (F12.7).
  final Set<ConnectionType> types;

  /// The search for the inputs is shown (*Find* was pressed and not cancelled, the inputs didn't change since).
  final bool searched;
  final int? selectedPath;
  final ConnectionsView view;

  const ConnectionsLocation({
    this.from,
    this.to,
    this.maxHops = ConnectionQuery.defaultMaxHops,
    this.types = ConnectionType.defaults,
    this.searched = false,
    this.selectedPath,
    this.view = ConnectionsView.chains,
  });

  ConnectionQuery? get query =>
      from != null && to != null ? ConnectionQuery(from: from!, to: to!, maxHops: maxHops, types: types) : null;

  /// The same inputs and view; [searched] and [selectedPath] as given.
  ConnectionsLocation _with({bool searched = false, int? selectedPath, ConnectionsView? view}) => ConnectionsLocation(
    from: from,
    to: to,
    maxHops: maxHops,
    types: types,
    searched: searched,
    selectedPath: selectedPath,
    view: view ?? this.view,
  );
}

/// Connections tab (F12, UI guidelines §9): every chain of class references between two classes of at most
/// *Max hops*, from A to B (both directions are searched; the swap button shows B → A), as a layered graph or a list
/// of chains. Chains through red-flagged classes are not shown (F12.8).
final class ConnectionsPage extends ConsumerStatefulWidget {
  /// State to show (navigation history); `null` = nothing chosen. Applied unless it is the one the page last reported.
  final ConnectionsLocation? location;

  /// Reports a new state: a navigation when `navigation` is set, otherwise an update of the current entry (cancel).
  final void Function(ConnectionsLocation location, {required bool navigation})? onLocationChanged;
  final OpenConnectionClass onOpenClass;
  final OpenConnectionUse onOpenUse;

  /// Opens a configuration file at the line that makes a hop (F12.6).
  final OpenConfigLinkSite onOpenConfigSite;

  const ConnectionsPage({
    required this.onOpenClass,
    required this.onOpenUse,
    required this.onOpenConfigSite,
    this.location,
    this.onLocationChanged,
    super.key,
  });

  @override
  ConsumerState<ConnectionsPage> createState() => _ConnectionsPageState();
}

final class _ConnectionsPageState extends ConsumerState<ConnectionsPage> {
  late ConnectionsLocation _location;

  /// Last location reported to or applied from the parent.
  ConnectionsLocation? _reported;

  @override
  void initState() {
    super.initState();
    _apply(widget.location);
  }

  @override
  void didUpdateWidget(ConnectionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final location = widget.location;
    if (identical(location, oldWidget.location) || (location != null && identical(location, _reported))) return;
    _apply(location);
  }

  void _apply(ConnectionsLocation? location) {
    _location = location ?? const ConnectionsLocation();
    _reported = location;
  }

  void _report(ConnectionsLocation location, {bool navigation = true}) {
    setState(() => _location = location);
    _reported = location;
    widget.onLocationChanged?.call(location, navigation: navigation);
  }

  /// New inputs: their search isn't shown until *Find*.
  void _setInputs({ConnectionClassRef? from, ConnectionClassRef? to, int? maxHops, Set<ConnectionType>? types}) =>
      _report(
        ConnectionsLocation(
          from: from ?? _location.from,
          to: to ?? _location.to,
          maxHops: maxHops ?? _location.maxHops,
          types: types ?? _location.types,
          view: _location.view,
        ),
      );

  /// Exchanges class A and class B; a shown search stays shown (now B → A).
  void _swap() => _report(
    ConnectionsLocation(
      from: _location.to,
      to: _location.from,
      maxHops: _location.maxHops,
      types: _location.types,
      searched: _location.searched,
      view: _location.view,
    ),
  );

  Future<void> _pick({required bool from}) async {
    final current = from ? _location.from : _location.to;
    final picked = await showConnectionClassPicker(
      context,
      title: from ? context.l10n.connectionsPickClassATitle : context.l10n.connectionsPickClassBTitle,
      initialQuery: current?.simpleName.split('.').last ?? '',
    );
    if (picked == null || !mounted || picked == current) return;
    from ? _setInputs(from: picked) : _setInputs(to: picked);
  }

  void _find() => _report(_location._with(searched: true));

  void _cancel() => _report(_location._with(), navigation: false);

  void _select(int? path) => _report(_location._with(searched: true, selectedPath: path));

  /// Shows the chains or the meeting points of the shown search.
  void _setView(ConnectionsView view) => _report(_location._with(searched: _location.searched, view: view));

  /// Flags or unflags classes (F12.8): the shown chains change, so the selection is dropped (not a navigation).
  void _changeFlags(Future<void> Function(FlaggedClassesNotifier flags) change) {
    if (_location.selectedPath != null) _report(_location._with(searched: _location.searched), navigation: false);
    unawaited(change(ref.read(flaggedClassesProvider.notifier)));
  }

  /// Flags [cls] unless it is flagged already.
  void _flag(ConnectionClassRef cls) {
    final flags = ref.read(flaggedClassesProvider).value ?? const <ConnectionClassRef>[];
    if (!flags.contains(cls)) _changeFlags((n) => n.toggle(cls));
  }

  void _flagClass(ConnectionClassEntity cls) =>
      _flag(ConnectionClassRef(sha256: cls.sha256, archivePath: cls.archivePath, entryName: cls.entryName));

  Future<void> _addFlag() async {
    final picked = await showConnectionClassPicker(context, title: context.l10n.connectionsPickFlagTitle);
    if (picked != null && mounted) _flag(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = ref.watch(xrefSummaryProvider).value;
    final flags = ref.watch(flaggedClassesProvider).value ?? const <ConnectionClassRef>[];
    final query = _location.query;
    final indexed = (summary?.indexedArchiveCount ?? 0) > 0;
    final meetingQuery = query == null ? null : ConnectionMeetingQuery(query, flags: flags.toSet());
    final meetings = _location.view == ConnectionsView.meetings;
    final AsyncValue<Object>? search = !_location.searched || query == null || !indexed
        ? null
        : meetings
        ? ref.watch(connectionMeetingsProvider(meetingQuery!))
        : ref.watch(connectionsProvider(query));
    final mode = ref.watch(dependencyViewModeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Spacing.m),
        Wrap(
          spacing: Spacing.s,
          runSpacing: Spacing.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _ClassField(
              keyName: 'connections.from',
              label: l10n.connectionsClassA,
              value: _location.from,
              onPressed: indexed ? () => _pick(from: true) : null,
            ),
            PopupOwner(
              child: IconButton(
                key: const Key('connections.swap'),
                tooltip: l10n.connectionsSwap,
                icon: const Icon(Icons.swap_horiz),
                onPressed: _location.from != null || _location.to != null ? _swap : null,
              ),
            ),
            _ClassField(
              keyName: 'connections.to',
              label: l10n.connectionsClassB,
              value: _location.to,
              onPressed: indexed ? () => _pick(from: false) : null,
            ),
            const SizedBox(width: Spacing.s),
            Text(l10n.connectionsMaxHops, style: Theme.of(context).textTheme.bodyMedium),
            DropdownButton<int>(
              key: const Key('connections.maxHops'),
              value: _location.maxHops,
              isDense: true,
              items: [
                for (var h = ConnectionQuery.minHops; h <= ConnectionQuery.maxMaxHops; h++)
                  DropdownMenuItem(
                    value: h,
                    child: Text('$h', key: Key('connections.maxHops.$h')),
                  ),
              ],
              onChanged: indexed
                  ? (h) {
                      if (h != null && h != _location.maxHops) _setInputs(maxHops: h);
                    }
                  : null,
            ),
            _TypesButton(
              types: _location.types,
              onChanged: indexed
                  ? (types) {
                      if (types.length != _location.types.length || !types.containsAll(_location.types)) {
                        _setInputs(types: types);
                      }
                    }
                  : null,
            ),
            _FlagsButton(
              flags: flags,
              onAdd: indexed ? () => unawaited(_addFlag()) : null,
              onRemove: (flag) => _changeFlags((n) => n.toggle(flag)),
              onClear: () => _changeFlags((n) => n.clear()),
            ),
            const SizedBox(width: Spacing.s),
            FilledButton.icon(
              key: const Key('connections.find'),
              icon: const Icon(Icons.route_outlined, size: 18),
              label: Text(l10n.connectionsFind),
              onPressed: indexed && query != null && _location.types.isNotEmpty && !(search?.isLoading ?? false)
                  ? _find
                  : null,
            ),
          ],
        ),
        const SizedBox(height: Spacing.m),
        if (search != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<ConnectionsView>(
              key: const Key('connections.view'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ConnectionsView.chains,
                  icon: const Icon(Icons.route_outlined, size: 16),
                  label: Text(l10n.connectionsViewChains, key: const Key('connections.view.chains')),
                ),
                ButtonSegment(
                  value: ConnectionsView.meetings,
                  icon: const Icon(Icons.call_merge, size: 16),
                  label: Text(l10n.connectionsViewMeetings, key: const Key('connections.view.meetings')),
                ),
              ],
              selected: {_location.view},
              onSelectionChanged: (s) {
                if (s.single != _location.view) _setView(s.single);
              },
            ),
          ),
          const SizedBox(height: Spacing.s),
        ],
        Expanded(
          child: switch (search) {
            _ when summary != null && !indexed => EmptyStateView(
              icon: Icons.route_outlined,
              title: l10n.connectionsNeedIndexTitle,
              message: l10n.connectionsNeedIndexMessage,
              action: const BuildIndexButton(),
            ),
            null => EmptyStateView(
              icon: Icons.route_outlined,
              title: l10n.connectionsIntroTitle,
              message: l10n.connectionsIntroMessage,
            ),
            AsyncValue(isLoading: true) => _Searching(onCancel: _cancel),
            AsyncValue(hasError: true, :final error?) => AppErrorView(
              error: error,
              onRetry: () => meetings
                  ? ref.invalidate(connectionMeetingsProvider(meetingQuery!))
                  : ref.invalidate(connectionsProvider(query!)),
            ),
            AsyncValue(value: final ConnectionMeetingsEntity result) => _Meetings(
              meetings: result,
              query: query!,
              mode: mode,
              selected: _location.selectedPath,
              onSelect: _select,
              onFlag: _flagClass,
              onOpenClass: widget.onOpenClass,
              onOpenUse: widget.onOpenUse,
              onOpenConfigSite: widget.onOpenConfigSite,
            ),
            AsyncValue(value: final ConnectionSearchEntity result) => _Result(
              result: result,
              query: query!,
              mode: mode,
              selectedPath: _location.selectedPath,
              onSelectPath: _select,
              onSwap: _swap,
              flags: flags,
              onFlag: _flagClass,
              onOpenClass: widget.onOpenClass,
              onOpenUse: widget.onOpenUse,
              onOpenConfigSite: widget.onOpenConfigSite,
            ),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}

/// The red flags (F12.8): a menu button with the flagged classes (each row unflags its class), *Flag a class…* and
/// *Unflag all*. The menu stays open while unflagging.
final class _FlagsButton extends StatelessWidget {
  final List<ConnectionClassRef> flags;
  final VoidCallback? onAdd;
  final ValueChanged<ConnectionClassRef> onRemove;
  final VoidCallback onClear;

  const _FlagsButton({required this.flags, required this.onAdd, required this.onRemove, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final danger = theme.extension<StatusTheme>()!.danger;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return PopupOwner(
      child: MenuAnchor(
        menuChildren: [
          if (flags.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.s),
              child: Text(l10n.connectionsFlagsNone, key: const Key('connections.flags.none'), style: muted),
            ),
          for (final (i, flag) in flags.indexed)
            MenuItemButton(
              key: Key('connections.flags.$i'),
              closeOnActivate: false,
              leadingIcon: Icon(Icons.flag, size: 18, color: danger),
              trailingIcon: Icon(Icons.close, size: 16, semanticLabel: l10n.connectionsUnflag),
              onPressed: () => onRemove(flag),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: flag.simpleName),
                    TextSpan(text: '  ${ArchivesRoute.nameOf(flag.archivePath)}', style: muted),
                  ],
                ),
              ),
            ),
          const Divider(height: 1),
          MenuItemButton(
            key: const Key('connections.flags.add'),
            leadingIcon: const Icon(Icons.add, size: 18),
            onPressed: onAdd,
            child: Text(l10n.connectionsFlagAdd),
          ),
          MenuItemButton(
            key: const Key('connections.flags.clear'),
            leadingIcon: const Icon(Icons.clear_all, size: 18),
            closeOnActivate: false,
            onPressed: flags.isEmpty ? null : onClear,
            child: Text(l10n.connectionsFlagClear),
          ),
        ],
        builder: (context, controller, _) => AppTooltip(
          message: l10n.connectionsFlagsTooltip,
          child: OutlinedButton.icon(
            key: const Key('connections.flags'),
            icon: Icon(
              flags.isEmpty ? Icons.outlined_flag : Icons.flag,
              size: 18,
              color: flags.isEmpty ? null : danger,
            ),
            label: Text(flags.isEmpty ? l10n.connectionsFlags : l10n.connectionsFlagsCount(flags.length)),
            onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          ),
        ),
      ),
    );
  }
}

/// The connection-type filter (F12.7): a menu button whose label says how many types are on, with a check list
/// grouped into explicit and implicit types, and *Select all*. The menu stays open while toggling.
final class _TypesButton extends StatelessWidget {
  final Set<ConnectionType> types;
  final ValueChanged<Set<ConnectionType>>? onChanged;

  const _TypesButton({required this.types, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final onChanged = this.onChanged;
    final total = ConnectionType.values.length;
    final summary = types.length == total ? l10n.connectionsTypesAll : l10n.connectionsTypesCount(types.length, total);
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, Spacing.xs),
      child: Text(text, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
    Widget item(ConnectionType type) => CheckboxMenuButton(
      key: Key('connections.types.${type.name}'),
      value: types.contains(type),
      closeOnActivate: false,
      onChanged: onChanged == null
          ? null
          : (on) => onChanged(on ?? false ? {...types, type} : types.difference({type})),
      child: Text(connectionTypeLabel(l10n, type)),
    );
    return PopupOwner(
      child: MenuAnchor(
        menuChildren: [
          header(l10n.connectionsTypesExplicit),
          for (final type in ConnectionType.explicit) item(type),
          const Divider(height: 1),
          header(l10n.connectionsTypesImplicit),
          for (final type in ConnectionType.implicit) item(type),
          const Divider(height: 1),
          MenuItemButton(
            key: const Key('connections.types.all'),
            closeOnActivate: false,
            onPressed: onChanged == null ? null : () => onChanged(ConnectionType.values.toSet()),
            child: Text(l10n.connectionsTypesSelectAll),
          ),
        ],
        builder: (context, controller, _) => OutlinedButton.icon(
          key: const Key('connections.types'),
          icon: const Icon(Icons.filter_alt_outlined, size: 18),
          label: Text('${l10n.connectionsTypes}: $summary'),
          onPressed: onChanged == null ? null : () => controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
    );
  }
}

/// A class picker button: the chosen class's simple name and archive, or a prompt.
final class _ClassField extends StatelessWidget {
  final String keyName;
  final String label;
  final ConnectionClassRef? value;
  final VoidCallback? onPressed;

  const _ClassField({required this.keyName, required this.label, required this.value, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 13);
    final value = this.value;
    final button = OutlinedButton(
      key: Key(keyName),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.s),
      ),
      child: SizedBox(
        width: 240,
        child: Row(
          children: [
            Text('$label  ', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            Expanded(
              child: value == null
                  ? Text(l10n.connectionsPickClass, overflow: TextOverflow.ellipsis)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(value.simpleName, style: mono, overflow: TextOverflow.ellipsis),
                        Text(
                          ArchivesRoute.nameOf(value.archivePath),
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
    return value == null
        ? button
        : PopupOwner(
            child: AppTooltip(message: '${value.archivePath}!/${value.entryName}', child: button),
          );
  }
}

final class _Searching extends StatelessWidget {
  final VoidCallback onCancel;

  const _Searching({required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LinearProgressIndicator(),
            const SizedBox(height: Spacing.m),
            Text(l10n.connectionsSearching, key: const Key('connections.searching')),
            const SizedBox(height: Spacing.s),
            TextButton(key: const Key('connections.cancel'), onPressed: onCancel, child: Text(l10n.connectionsCancel)),
          ],
        ),
      ),
    );
  }
}

/// The A → B chains without those through red-flagged classes (F12.8): a heading ("A → B", chain count, hidden
/// chains, the other direction's count with a button that swaps) and the graph / list, or an empty state.
final class _Result extends StatelessWidget {
  final ConnectionSearchEntity result;
  final ConnectionQuery query;
  final DependencyViewMode mode;
  final int? selectedPath;
  final ValueChanged<int?> onSelectPath;
  final VoidCallback onSwap;
  final List<ConnectionClassRef> flags;
  final OpenConnectionClass onFlag;
  final OpenConnectionClass onOpenClass;
  final OpenConnectionUse onOpenUse;
  final OpenConfigLinkSite onOpenConfigSite;

  const _Result({
    required this.result,
    required this.query,
    required this.mode,
    required this.selectedPath,
    required this.onSelectPath,
    required this.onSwap,
    required this.flags,
    required this.onFlag,
    required this.onOpenClass,
    required this.onOpenUse,
    required this.onOpenConfigSite,
  });

  /// [r] without the chains through flagged classes.
  ConnectionResultEntity _valid(ConnectionResultEntity r) =>
      ConnectionFlags.withoutInvalid(r, ConnectionFlags.flaggedIn(r, flags));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    if (result.problem case final problem?) return _ProblemView(problem: problem);
    final (a, b) = (query.from.simpleName, query.to.simpleName);
    final shown = _valid(result.forward);
    final hidden = result.forward.paths.length - shown.paths.length;
    final other = _valid(result.backward).paths.length;
    final skippedTypes = result.skippedDispatch;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Spacing.m,
          runSpacing: Spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('$a → $b', style: theme.textTheme.titleSmall),
            if (shown.paths.isNotEmpty)
              Text(
                l10n.connectionsSummary(shown.paths.length, shown.shortestHops!),
                key: const Key('connections.summary'),
                style: muted,
              ),
            if (hidden > 0)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.flag, size: 14, color: status.danger),
                  const SizedBox(width: Spacing.xs),
                  Text(
                    l10n.connectionsHiddenCount(hidden),
                    key: const Key('connections.hidden'),
                    style: theme.textTheme.bodySmall?.copyWith(color: status.danger),
                  ),
                ],
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.connectionsOtherDirection(b, a, other), key: const Key('connections.other'), style: muted),
                if (other > 0)
                  PopupOwner(
                    child: AppTooltip(
                      message: l10n.connectionsSwap,
                      child: TextButton.icon(
                        key: const Key('connections.other.show'),
                        icon: const Icon(Icons.swap_horiz, size: 16),
                        label: Text(l10n.connectionsShowOther),
                        onPressed: onSwap,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        if (skippedTypes.isNotEmpty) _DispatchNotice(skipped: skippedTypes),
        if (shown.truncated)
          _Notice(
            key: const Key('connections.truncated'),
            text: l10n.connectionsTruncated(shown.paths.length),
            color: status.warning,
          ),
        const SizedBox(height: Spacing.s),
        Expanded(
          child: shown.paths.isEmpty
              ? EmptyStateView(
                  key: const Key('connections.none'),
                  icon: hidden > 0 ? Icons.flag_outlined : Icons.link_off,
                  title: l10n.connectionsNoneTitle,
                  message: hidden > 0
                      ? l10n.connectionsAllHidden(a, b)
                      : l10n.connectionsNoneMessage(a, b, query.maxHops),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(alignment: Alignment.centerRight, child: DependencyViewSwitch()),
                    const SizedBox(height: Spacing.s),
                    Expanded(
                      child: switch (mode) {
                        DependencyViewMode.graph => ConnectionGraphView(
                          result: shown,
                          selectedPaths: {?selectedPath},
                          onFlag: onFlag,
                          onOpenClass: onOpenClass,
                        ),
                        DependencyViewMode.list => ConnectionListView(
                          result: shown,
                          selectedPath: selectedPath,
                          onFlag: onFlag,
                          onSelectPath: onSelectPath,
                          onOpenClass: onOpenClass,
                          onOpenUse: onOpenUse,
                          onOpenConfigSite: onOpenConfigSite,
                        ),
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Why a search has no result although it ran.
final class _ProblemView extends StatelessWidget {
  final ConnectionProblem problem;

  const _ProblemView({required this.problem});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyStateView(
      key: const Key('connections.problem'),
      icon: Icons.info_outline,
      title: l10n.connectionsNoneTitle,
      message: switch (problem) {
        ConnectionProblem.fromNotIndexed => l10n.connectionsFromNotIndexed,
        ConnectionProblem.toNotIndexed => l10n.connectionsToNotIndexed,
        ConnectionProblem.sameClass => l10n.connectionsSameClass,
      },
    );
  }
}

/// Names the supertypes that got no dispatch hops (F12.5).
final class _DispatchNotice extends StatelessWidget {
  final List<ConnectionClassEntity> skipped;

  const _DispatchNotice({required this.skipped});

  @override
  Widget build(BuildContext context) => _Notice(
    key: const Key('connections.dispatchSkipped'),
    text: context.l10n.connectionsDispatchSkipped(
      skipped.map((c) => c.simpleName).join(', '),
      ConnectionQuery.dispatchLimit,
    ),
    color: Theme.of(context).extension<StatusTheme>()!.warning,
  );
}

/// The meeting points of A and B (F12.9): a heading (counts) and a graph with A and B in the middle, common users to
/// their left and common dependencies to their right (every link points to the right), or a list of both kinds.
final class _Meetings extends StatelessWidget {
  final ConnectionMeetingsEntity meetings;
  final ConnectionQuery query;
  final DependencyViewMode mode;
  final int? selected;
  final ValueChanged<int?> onSelect;
  final OpenConnectionClass onFlag;
  final OpenConnectionClass onOpenClass;
  final OpenConnectionUse onOpenUse;
  final OpenConfigLinkSite onOpenConfigSite;

  const _Meetings({
    required this.meetings,
    required this.query,
    required this.mode,
    required this.selected,
    required this.onSelect,
    required this.onFlag,
    required this.onOpenClass,
    required this.onOpenUse,
    required this.onOpenConfigSite,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    if (meetings.problem case final problem?) return _ProblemView(problem: problem);
    final (a, b) = (query.from.simpleName, query.to.simpleName);
    final selected = this.selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Spacing.m,
          runSpacing: Spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.connectionsMeetingsTitle(a, b), style: theme.textTheme.titleSmall),
            if (!meetings.isEmpty)
              Text(
                l10n.connectionsMeetingsSummary(meetings.users.length, meetings.dependencies.length),
                key: const Key('connections.meetings.summary'),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
          ],
        ),
        if (meetings.skippedDispatch.isNotEmpty) _DispatchNotice(skipped: meetings.skippedDispatch),
        if (meetings.truncated)
          _Notice(
            key: const Key('connections.meetings.truncated'),
            text: l10n.connectionsMeetingsTruncated(ConnectionQuery.pathLimit),
            color: status.warning,
          ),
        const SizedBox(height: Spacing.s),
        Expanded(
          child: meetings.isEmpty
              ? EmptyStateView(
                  key: const Key('connections.meetings.none'),
                  icon: Icons.call_merge,
                  title: l10n.connectionsMeetingsNoneTitle,
                  message: l10n.connectionsMeetingsNoneMessage(a, b, query.maxHops),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(alignment: Alignment.centerRight, child: DependencyViewSwitch()),
                    const SizedBox(height: Spacing.s),
                    Expanded(
                      child: switch (mode) {
                        DependencyViewMode.graph => ConnectionGraphView(
                          keyPrefix: 'connections.meetings',
                          result: meetingChains(meetings),
                          layers: meetingLayers(meetings),
                          focus: const {0, 1},
                          selectedPaths: selected == null ? const {} : {2 * selected, 2 * selected + 1},
                          onFlag: onFlag,
                          onOpenClass: onOpenClass,
                        ),
                        DependencyViewMode.list => ConnectionMeetingListView(
                          meetings: meetings,
                          selected: selected,
                          onSelect: onSelect,
                          onFlag: onFlag,
                          onOpenClass: onOpenClass,
                          onOpenUse: onOpenUse,
                          onOpenConfigSite: onOpenConfigSite,
                        ),
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// A warning line.
final class _Notice extends StatelessWidget {
  final String text;
  final Color color;

  const _Notice({required this.text, required this.color, super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.warning_amber_outlined, size: 14, color: color),
      const SizedBox(width: Spacing.xs),
      Flexible(
        child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color)),
      ),
    ],
  );
}
