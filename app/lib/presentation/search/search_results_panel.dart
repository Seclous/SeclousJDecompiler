import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/core/search/state/search_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';
import 'package:seclous_jdecompiler/presentation/search/search_target.dart';

/// Pinned Search Everywhere results (F7.1), docked below the dashboard's pages: one tab per pinned search (label =
/// its query, × closes it), the [active] one's hits below. They stay while the user browses; every hit opens like
/// in the popup (the opened one stays highlighted, per tab, like the scroll position). The hits follow the index (an
/// *Index* run or a rescan reloads them). ↑↓ select, Enter opens while the list has the focus. A pinned *Text*
/// search shows its matching lines (opening one shows its file at that line) and its status line.
final class SearchResultsPanel extends ConsumerStatefulWidget {
  /// The pinned searches, in tab order; never empty.
  final List<PinnedSearch> pinned;
  final int active;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onClose;
  final ValueChanged<SearchTarget> onOpen;

  const SearchResultsPanel({
    required this.pinned,
    required this.active,
    required this.onSelect,
    required this.onClose,
    required this.onOpen,
    super.key,
  });

  @override
  ConsumerState<SearchResultsPanel> createState() => _SearchResultsPanelState();
}

final class _SearchResultsPanelState extends ConsumerState<SearchResultsPanel> {
  /// Same metrics as the class view's open-class tabs.
  static const _tabHeight = 36.0;
  static const _closeSize = 28.0;
  static const _toolbarHeight = 32.0;
  static const _maxTabLabelWidth = 240.0;

  final _focus = FocusNode(debugLabel: 'searchResults');
  final _tabsScroll = ScrollController();

  /// Per pinned search: its list's scroll controller and highlighted hit (the last one opened or moved to).
  final _scrolls = <PinnedSearch, ScrollController>{};
  final _selected = <PinnedSearch, int>{};

  PinnedSearch get _request => widget.pinned[widget.active];

  /// Rows of the shown tab, set by [build]: name hits, or the matching lines of a *Text* search.
  List<NameHitEntity> _hits = const [];
  List<TextHitLine> _lines = const [];

  /// The *Text* result [_lines] were made from.
  TextSearchResultEntity? _linesOf;

  int get _rowCount => _request.isText ? _lines.length : _hits.length;

  ScrollController get _scroll => _scrolls.putIfAbsent(_request, ScrollController.new);

  // ----- find bar (like the code viewer's: Ctrl+F, Enter / F3 next, Shift+Enter / Shift+F3 previous, Esc) -----
  var _findOpen = false;
  final _findText = TextEditingController();
  final _findFocus = FocusNode(debugLabel: 'searchResults.find');
  var _findQuery = const TextQuery('');

  /// Index into the matching rows of the shown tab; -1 = none yet.
  var _findCurrent = -1;

  /// The compiled find query, `null` while closed or empty; an invalid regex sets [_findError].
  TextMatcher? get _matcher {
    if (!_findOpen || _findQuery.text.isEmpty) return null;
    try {
      return TextMatcher.compile(_findQuery);
    } on FormatException {
      return null;
    }
  }

  bool get _findError {
    if (!_findOpen || _findQuery.text.isEmpty) return false;
    try {
      TextMatcher.compile(_findQuery);
      return false;
    } on FormatException {
      return true;
    }
  }

  /// Rows of the shown tab with a match of [matcher] in a shown text.
  List<int> _matchingRows(TextMatcher? matcher) {
    if (matcher == null) return const [];
    final l10n = context.l10n;
    bool matches(List<String> texts) => texts.any((t) => SearchHitRow.findRanges(matcher, t).isNotEmpty);
    return _request.isText
        ? [
            for (final (i, line) in _lines.indexed)
              if (matches(TextHitRow.textsOf(line, l10n))) i,
          ]
        : [
            for (final (i, hit) in _hits.indexed)
              if (matches(SearchHitRow.textsOf(hit))) i,
          ];
  }

  void _openFind() {
    setState(() => _findOpen = true);
    _findFocus.requestFocus();
    _findText.selection = TextSelection(baseOffset: 0, extentOffset: _findText.text.length);
  }

  void _closeFind() {
    if (!_findOpen) return;
    setState(() {
      _findOpen = false;
      _findCurrent = -1;
    });
    _focus.requestFocus();
  }

  /// A changed query jumps to the first match at or after the selected row (like the code viewer).
  void _onFindChanged(TextQuery query) {
    setState(() {
      _findQuery = query;
      _findCurrent = -1;
    });
    final rows = _matchingRows(_matcher);
    if (rows.isEmpty) return;
    final from = _selected[_request] ?? 0;
    final at = rows.indexWhere((r) => r >= from);
    setState(() => _findCurrent = at < 0 ? 0 : at);
    _select(rows[_findCurrent]);
  }

  /// Selects the next / previous matching row (from the selected row on) and scrolls to it.
  void _findStep(int delta) {
    final rows = _matchingRows(_matcher);
    if (rows.isEmpty) return;
    if (!_findOpen) setState(() => _findOpen = true);
    final int next;
    if (_findCurrent >= 0 && _findCurrent < rows.length) {
      next = (_findCurrent + delta + rows.length) % rows.length;
    } else {
      final from = _selected[_request] ?? -1;
      final after = rows.indexWhere((r) => delta > 0 ? r > from : r >= from);
      next = delta > 0 ? (after < 0 ? 0 : after) : (after <= 0 ? rows.length - 1 : after - 1);
    }
    setState(() => _findCurrent = next);
    _select(rows[next]);
  }

  @override
  void didUpdateWidget(SearchResultsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Forget closed tabs.
    final open = widget.pinned.toSet();
    for (final request in _scrolls.keys.where((r) => !open.contains(r)).toList()) {
      _scrolls.remove(request)!.dispose();
    }
    _selected.removeWhere((request, _) => !open.contains(request));
  }

  @override
  void dispose() {
    for (final controller in _scrolls.values) {
      controller.dispose();
    }
    _tabsScroll.dispose();
    _findText.dispose();
    _findFocus.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _open(int index) {
    final request = _request;
    if (index < 0 || index >= _rowCount) return;
    setState(() => _selected[request] = index);
    widget.onOpen(
      request.isText
          ? textSearchTargetOf(_lines[index], request.textRequest.query)
          : searchTargetOf(_hits[index], line: NameQuery.parse(request.query).line),
    );
  }

  void _move(int delta) {
    if (_rowCount == 0) return;
    _select(((_selected[_request] ?? -1) + delta).clamp(0, _rowCount - 1));
  }

  /// Highlights row [index] of the shown tab and scrolls it into view.
  void _select(int index) {
    setState(() => _selected[_request] = index);
    final scroll = _scroll;
    if (!scroll.hasClients) return;
    const row = SearchHitRow.height;
    final top = index * row;
    final position = scroll.position;
    if (top < position.pixels) {
      scroll.jumpTo(top);
    } else if (top + row > position.pixels + position.viewportDimension) {
      scroll.jumpTo((top + row - position.viewportDimension).clamp(0, position.maxScrollExtent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final request = _request;
    final AsyncValue<Object> state;
    TextSearchResultEntity? textResult;
    if (request.isText) {
      final textState = ref.watch(textSearchProvider(request.textRequest));
      state = textState;
      textResult = textState.value;
      if (textResult == null) {
        _lines = const [];
      } else if (!identical(textResult, _linesOf)) {
        _lines = TextHitLine.flatten(textResult);
      }
      _linesOf = textResult;
      _hits = const [];
    } else {
      final nameState = ref.watch(nameSearchProvider(request.nameRequest));
      state = nameState;
      _hits = nameState.value ?? const <NameHitEntity>[];
      _lines = const [];
      _linesOf = null;
    }
    final count = _rowCount;
    final loading = state.isLoading || (textResult != null && !textResult.done);
    final picked = _selected[request];
    final selected = picked != null && picked < count ? picked : null;
    final filter = request.filter;
    final scroll = _scroll;
    final matcher = _matcher;
    final matchRows = _matchingRows(matcher);

    return Material(
      key: const Key('searchResults'),
      color: theme.colorScheme.surface,
      shape: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
      // Like the code viewer: work while the focus is anywhere in the panel (a click on the list takes it).
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): _openFind,
          const SingleActivator(LogicalKeyboardKey.f3): () => _findStep(1),
          const SingleActivator(LogicalKeyboardKey.f3, shift: true): () => _findStep(-1),
          const SingleActivator(LogicalKeyboardKey.escape): _closeFind,
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tab strip like the class view's open classes: one tab per pinned search, × inside the tab.
            Container(
              height: _tabHeight,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
              ),
              child: Row(
                children: [
                  Flexible(
                    child: Semantics(
                      label: l10n.searchResultsTitle,
                      container: true,
                      child: SingleChildScrollView(
                        key: const Key('searchResults.tabs'),
                        controller: _tabsScroll,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [for (final (i, r) in widget.pinned.indexed) _tab(context, i, r)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Toolbar of the shown tab's view, right under the tabs: find toggle on the left, then the summary.
            Container(
              key: const Key('searchResults.toolbar'),
              height: _toolbarHeight,
              padding: const EdgeInsets.only(left: Spacing.xs, right: Spacing.s),
              child: Row(
                children: [
                  PopupOwner(
                    child: IconButton(
                      key: const Key('searchResults.findButton'),
                      tooltip: l10n.searchResultsFind,
                      iconSize: 16,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: _closeSize, height: _closeSize),
                      isSelected: _findOpen,
                      color: theme.colorScheme.onSurfaceVariant,
                      selectedIcon: Icon(Icons.manage_search, color: theme.colorScheme.primary),
                      icon: const Icon(Icons.manage_search),
                      onPressed: _findOpen ? _closeFind : _openFind,
                    ),
                  ),
                  const SizedBox(width: Spacing.xs),
                  Flexible(
                    child: Text(
                      [
                        searchTabLabel(request.tab, l10n),
                        if (request.isText) ...[
                          if (request.options.matchCase) 'Aa',
                          if (request.options.wholeWords) 'W',
                          if (request.options.regex) '.*',
                        ],
                        if (filter.mask.trim().isNotEmpty) filter.mask.trim(),
                        if (filter.archive case final archive?) archiveNameOf(archive.path),
                        if (state.hasValue && !request.isText) l10n.searchResultsCount(count),
                      ].join(' · '),
                      key: const Key('searchResults.summary'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: Spacing.s),
                      child: SizedBox.square(dimension: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (_findOpen) ...[
              FindBar(
                keyPrefix: 'searchResults.find',
                controller: _findText,
                focusNode: _findFocus,
                query: _findQuery,
                matchCount: matchRows.length,
                current: _findCurrent.clamp(-1, matchRows.length - 1),
                error: _findError ? l10n.searchInvalidRegex : null,
                onChanged: _onFindChanged,
                onStep: _findStep,
                onClose: _closeFind,
              ),
              const Divider(height: 1),
            ],
            Expanded(child: _body(context, state, selected, matcher, scroll)),
            if (textResult != null) TextSearchStatus(result: textResult, keyName: 'searchResults.textStatus'),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AsyncValue<Object> state,
    int? selected,
    TextMatcher? matcher,
    ScrollController scroll,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final request = _request;
    final count = _rowCount;
    final textDone = switch (state.value) {
      final TextSearchResultEntity result => result.done,
      _ => true,
    };
    return switch (state) {
      AsyncValue(:final error?) when !state.isLoading => AppErrorView(error: error),
      _ when count == 0 && !state.isLoading && textDone => Padding(
        padding: const EdgeInsets.all(Spacing.m),
        child: Text(l10n.searchNothingFound, style: muted),
      ),
      _ => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
          const SingleActivator(LogicalKeyboardKey.pageDown): () => _move(8),
          const SingleActivator(LogicalKeyboardKey.pageUp): () => _move(-8),
          const SingleActivator(LogicalKeyboardKey.enter): () {
            if (selected != null) _open(selected);
          },
        },
        child: Focus(
          focusNode: _focus,
          child: Scrollbar(
            // Keyed per search: each tab's list gets its own scroll position.
            key: ObjectKey(scroll),
            controller: scroll,
            child: ListView.builder(
              key: const Key('searchResults.list'),
              controller: scroll,
              itemExtent: SearchHitRow.height,
              itemCount: count,
              itemBuilder: (context, index) {
                if (request.isText) {
                  return TextHitRow(
                    key: Key('searchResults.hit.$index'),
                    hit: _lines[index],
                    selected: index == selected,
                    find: matcher,
                    onTap: () {
                      _focus.requestFocus();
                      _open(index);
                    },
                  );
                }
                final hit = _hits[index];
                final section = request.tab == NameSearchTab.all && (index == 0 || _hits[index - 1].kind != hit.kind);
                return SearchHitRow(
                  key: Key('searchResults.hit.$index'),
                  hit: hit,
                  section: section ? searchKindLabel(hit.kind, l10n) : null,
                  selected: index == selected,
                  find: matcher,
                  onTap: () {
                    _focus.requestFocus();
                    _open(index);
                  },
                );
              },
            ),
          ),
        ),
      ),
    };
  }

  Widget _tab(BuildContext context, int index, PinnedSearch request) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle;
    final selected = index == widget.active;
    return Semantics(
      selected: selected,
      child: InkWell(
        key: Key('searchResults.tab.$index'),
        onTap: () {
          setState(() => _findCurrent = -1);
          widget.onSelect(index);
        },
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
              Icon(
                request.isText ? Icons.text_fields : Icons.search,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: Spacing.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxTabLabelWidth),
                child: Text(
                  request.query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mono.copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.normal),
                ),
              ),
              const SizedBox(width: Spacing.xs),
              PopupOwner(
                child: IconButton(
                  key: Key('searchResults.close.$index'),
                  tooltip: l10n.searchResultsClose,
                  iconSize: 14,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: _closeSize, height: _closeSize),
                  icon: const Icon(Icons.close),
                  onPressed: () => widget.onClose(index),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
