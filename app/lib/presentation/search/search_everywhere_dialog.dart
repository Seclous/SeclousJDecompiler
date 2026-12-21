import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_usecases.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/core/search/state/search_provider.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/search/search_target.dart';

/// Opens Search Everywhere (F7.1) on [tab] — Go to File is the *Files* tab — and returns what to open. [archive]
/// replaces the archive filter (the mask stays). [onPin] receives the search when the user pins its results.
Future<SearchTarget?> showSearchEverywhere(
  BuildContext context, {
  NameSearchTab tab = NameSearchTab.all,
  ArchiveScope? archive,
  ValueChanged<PinnedSearch>? onPin,
}) => showDialog<SearchTarget>(
  context: context,
  barrierColor: Colors.black26,
  builder: (_) => SearchEverywhereDialog(initialTab: tab, archive: archive, onPin: onPin),
);

/// Search Everywhere as a class picker ([SearchEverywhereDialog.pickTitle]): the picked class, `null` when dismissed.
Future<OpenFileTarget?> showClassPicker(BuildContext context, {required String title, String initialQuery = ''}) async {
  final target = await showDialog<SearchTarget>(
    context: context,
    barrierColor: Colors.black26,
    builder: (_) => SearchEverywhereDialog(pickTitle: title, initialQuery: initialQuery),
  );
  return target is OpenFileTarget ? target : null;
}

/// Search Everywhere / Go to File, like the JetBrains popup: tabs *All · Classes · Members · Files · Archives · Text*
/// (Tab / Shift+Tab switch, Ctrl+Shift+F = *All*, Ctrl+Shift+N = *Files*), live results while typing, ↑↓ select,
/// Enter opens, Esc closes. `Foo:42` opens at line 42. Every tab can be filtered by a file mask and an archive
/// (with or without its nested archives); the filters are kept for the session.
///
/// The *Text* tab searches file contents (decompiled sources, text files, the constants of classes not decompiled
/// yet) with match case / whole words / regex toggles; a hit opens its file with the find bar at that line.
///
/// It opens with the workspace's latest query (selected, so typing replaces it); the last 10 queries are in the
/// history menu next to the field (Alt+↓). Every non-blank query the popup closes with is recorded. With [onPin],
/// *Pin results* (Ctrl+Enter) closes the popup and hands the search to the results panel.
final class SearchEverywhereDialog extends ConsumerStatefulWidget {
  final NameSearchTab initialTab;

  /// Archive filter to start with instead of the session's.
  final ArchiveScope? archive;

  final ValueChanged<PinnedSearch>? onPin;

  /// Class picker mode (connection finder, F12): this title instead of the tabs, only *Classes*, starting with
  /// [initialQuery] (selected) and unfiltered; it neither reads nor changes the search history or the session's filters.
  final String? pickTitle;
  final String initialQuery;

  const SearchEverywhereDialog({
    this.initialTab = NameSearchTab.all,
    this.archive,
    this.onPin,
    this.pickTitle,
    this.initialQuery = '',
    super.key,
  });

  bool get picking => pickTitle != null;

  static const debounce = Duration(milliseconds: 120);

  /// Debounce of the *Text* tab (each search reads file contents).
  static const textDebounce = Duration(milliseconds: 250);

  /// Hits shown per kind on the *All* tab (the kind's own tab shows more).
  static const allTabPerKind = 8;

  @override
  ConsumerState<SearchEverywhereDialog> createState() => _SearchEverywhereDialogState();
}

final class _SearchEverywhereDialogState extends ConsumerState<SearchEverywhereDialog> {
  late var _tab = widget.initialTab;
  final _text = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  var _query = '';
  var _selected = 0;

  /// The filters searched with (the mask field is debounced like the query).
  late NameSearchFilter _filter;
  late final TextEditingController _mask;
  Timer? _maskDebounce;

  /// Last hits shown, kept while the next query loads.
  List<NameHitEntity> _shown = const [];

  /// *Text* tab: the last result shown (kept while the next query loads) and its matching lines.
  TextSearchResultEntity? _textResult;
  List<TextHitLine> _textShown = const [];

  bool get _isText => _tab == NameSearchTab.text;

  int get _rowCount => _isText ? _textShown.length : _shown.length;

  final _field = FocusNode(debugLabel: 'searchEverywhere.field');
  final _historyMenu = MenuController();

  /// The user typed or picked a query: a history that loads late doesn't replace it.
  var _edited = false;

  @override
  void initState() {
    super.initState();
    if (widget.picking) {
      _tab = NameSearchTab.classes;
      _filter = NameSearchFilter.none;
      _mask = TextEditingController();
      _text.value = TextEditingValue(
        text: widget.initialQuery,
        selection: TextSelection(baseOffset: 0, extentOffset: widget.initialQuery.length),
      );
      _query = widget.initialQuery;
      _initialized = true;
      return;
    }
    final session = ref.read(nameSearchFilterProvider);
    _filter = widget.archive == null ? session : session.copyWith(archive: () => widget.archive);
    _mask = TextEditingController(text: _filter.mask);
    if (_filter != session) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(nameSearchFilterProvider.notifier).set(_filter);
      });
    }
    // Start with the latest query, selected (typing replaces it); the history may still be loading.
    ref.listenManual(searchHistoryProvider, fireImmediately: true, (_, next) {
      final latest = next.value?.firstOrNull;
      if (latest == null || _edited || _text.text.isNotEmpty) return;
      _text.value = TextEditingValue(
        text: latest,
        selection: TextSelection(baseOffset: 0, extentOffset: latest.length),
      );
      // Fired immediately: still in initState, the first build picks it up.
      if (_initialized) {
        setState(() => _query = latest);
      } else {
        _query = latest;
      }
    });
    _initialized = true;
  }

  var _initialized = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _maskDebounce?.cancel();
    _text.dispose();
    _mask.dispose();
    _scroll.dispose();
    _field.dispose();
    super.dispose();
  }

  /// Every way out of the popup (a hit, pin, Esc, a click outside) records the query.
  void _recordQuery() {
    if (!widget.picking) unawaited(ref.read(searchHistoryProvider.notifier).record(_text.text));
  }

  /// A query from the history menu: searched at once, cursor at the end.
  void _pickHistory(String query) {
    _debounce?.cancel();
    _edited = true;
    _text.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    setState(() {
      _query = query;
      _selected = 0;
    });
    _field.requestFocus();
  }

  void _toggleHistory() {
    if ((ref.read(searchHistoryProvider).value ?? const []).isEmpty) return;
    _historyMenu.isOpen ? _historyMenu.close() : _historyMenu.open();
  }

  bool get _canPin {
    if (widget.onPin == null || _text.text.trim().isEmpty) return false;
    if (!_isText) return true;
    try {
      TextMatcher.compile(ref.read(textSearchOptionsProvider).copyWith(text: _text.text));
      return true;
    } on FormatException {
      return false;
    }
  }

  /// Hands the current search to the results panel and closes the popup.
  void _pin() {
    if (!_canPin) return;
    _debounce?.cancel();
    widget.onPin!((
      // Leading / trailing blanks are part of a text search.
      query: _isText ? _text.text : _text.text.trim(),
      tab: _tab,
      filter: _filter,
      options: _isText ? ref.read(textSearchOptionsProvider) : const TextQuery(''),
    ));
    Navigator.of(context).pop();
  }

  void _setFilter(NameSearchFilter filter) {
    setState(() {
      _filter = filter;
      _selected = 0;
    });
    ref.read(nameSearchFilterProvider.notifier).set(filter);
  }

  void _onMaskChanged(String text) {
    _maskDebounce?.cancel();
    _maskDebounce = Timer(SearchEverywhereDialog.debounce, () {
      if (mounted) _setFilter(_filter.copyWith(mask: text));
    });
  }

  void _clearFilters() {
    _maskDebounce?.cancel();
    _mask.clear();
    _setFilter(NameSearchFilter.none);
  }

  void _onChanged(String text) {
    _edited = true;
    _debounce?.cancel();
    _debounce = Timer(_isText ? SearchEverywhereDialog.textDebounce : SearchEverywhereDialog.debounce, () {
      if (mounted) {
        setState(() {
          _query = text;
          _selected = 0;
        });
      }
    });
  }

  void _selectTab(NameSearchTab tab) {
    if (widget.picking) return;
    setState(() {
      _tab = tab;
      _selected = 0;
    });
  }

  void _cycleTab(int delta) {
    const tabs = NameSearchTab.values;
    _selectTab(tabs[(_tab.index + delta + tabs.length) % tabs.length]);
  }

  List<NameHitEntity> _visible(List<NameHitEntity> hits) {
    if (_tab != NameSearchTab.all) return hits;
    final perKind = <NameHitKind, int>{};
    return [
      for (final h in hits)
        if ((perKind[h.kind] = (perKind[h.kind] ?? 0) + 1) <= SearchEverywhereDialog.allTabPerKind) h,
    ];
  }

  void _move(int delta) {
    if (_rowCount == 0) return;
    setState(() => _selected = (_selected + delta).clamp(0, _rowCount - 1));
    _ensureVisible();
  }

  void _ensureVisible() {
    if (!_scroll.hasClients) return;
    const row = SearchHitRow.height;
    final top = _selected * row;
    final position = _scroll.position;
    if (top < position.pixels) {
      _scroll.jumpTo(top);
    } else if (top + row > position.pixels + position.viewportDimension) {
      _scroll.jumpTo((top + row - position.viewportDimension).clamp(0, position.maxScrollExtent));
    }
  }

  void _open([int? index]) {
    final i = index ?? _selected;
    if (_isText) {
      if (i < 0 || i >= _textShown.length) return;
      Navigator.of(context)
          .pop(textSearchTargetOf(_textShown[i], ref.read(textSearchOptionsProvider).copyWith(text: _query)));
      return;
    }
    if (i < 0 || i >= _shown.length) return;
    Navigator.of(context).pop(searchTargetOf(_shown[i], line: NameQuery.parse(_text.text).line));
  }

  /// Results of the *Text* tab: one row per matching line.
  Widget _textBody(AppLocalizations l10n, String query, int indexed, String? invalid, Object? error) {
    if (error != null) return AppErrorView(error: error);
    if (invalid != null) return _Hint(text: invalid, warning: true);
    if (query.isEmpty) {
      return _Hint(text: indexed == 0 ? l10n.searchTextNeedsIndex : l10n.searchTextEmpty, warning: indexed == 0);
    }
    if (_textShown.isEmpty) {
      if (!(_textResult?.done ?? false)) return const SizedBox(height: SearchHitRow.height);
      return _Hint(text: indexed == 0 ? l10n.searchTextNeedsIndex : l10n.searchNothingFound, warning: indexed == 0);
    }
    return ListView.builder(
      key: const Key('searchEverywhere.textResults'),
      controller: _scroll,
      shrinkWrap: true,
      itemExtent: SearchHitRow.height,
      itemCount: _textShown.length,
      itemBuilder: (context, index) => TextHitRow(
        key: Key('searchEverywhere.textHit.$index'),
        hit: _textShown[index],
        selected: index == _selected,
        onTap: () => _open(index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final query = _query.trim();
    final state = query.isEmpty || _isText
        ? null
        : ref.watch(nameSearchProvider((query: query, tab: _tab, filter: _filter)));
    if (query.isEmpty) {
      _shown = const [];
    } else if (state?.value case final hits?) {
      _shown = _visible(hits);
    }
    final options = ref.watch(textSearchOptionsProvider);
    final textQuery = options.copyWith(text: _query);
    String? invalidText;
    AsyncValue<TextSearchResultEntity>? textState;
    if (_isText && query.isNotEmpty) {
      try {
        TextMatcher.compile(textQuery);
        textState = ref.watch(textSearchProvider((query: textQuery, filter: _filter)));
      } on FormatException {
        invalidText = l10n.searchInvalidRegex;
      }
    }
    if (!_isText || query.isEmpty || invalidText != null) {
      _textResult = null;
      _textShown = const [];
    } else if (textState?.value case final result? when !identical(result, _textResult)) {
      _textResult = result;
      _textShown = TextHitLine.flatten(result);
    }
    if (_selected >= _rowCount) _selected = _rowCount == 0 ? 0 : _rowCount - 1;
    final indexed = ref.watch(xrefSummaryProvider).value?.indexedArchiveCount ?? 0;
    final size = MediaQuery.sizeOf(context);
    final history = widget.picking ? const <String>[] : ref.watch(searchHistoryProvider).value ?? const <String>[];
    final loading = (state?.isLoading ?? false) || (textState != null && !(textState.value?.done ?? false));
    final textError = textState?.error;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _recordQuery();
      },
      child: Align(
        alignment: const Alignment(0, -0.6),
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 760, maxHeight: size.height * 0.7),
            child: Card(
              key: const Key('searchEverywhere'),
              margin: const EdgeInsets.all(Spacing.l),
              clipBehavior: Clip.antiAlias,
              elevation: 8,
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
                  const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
                  const SingleActivator(LogicalKeyboardKey.pageDown): () => _move(8),
                  const SingleActivator(LogicalKeyboardKey.pageUp): () => _move(-8),
                  const SingleActivator(LogicalKeyboardKey.enter): _open,
                  const SingleActivator(LogicalKeyboardKey.numpadEnter): _open,
                  const SingleActivator(LogicalKeyboardKey.tab): () => _cycleTab(1),
                  const SingleActivator(LogicalKeyboardKey.tab, shift: true): () => _cycleTab(-1),
                  const SingleActivator(LogicalKeyboardKey.keyF, control: true, shift: true): () =>
                      _selectTab(NameSearchTab.all),
                  const SingleActivator(LogicalKeyboardKey.keyN, control: true, shift: true): () =>
                      _selectTab(NameSearchTab.files),
                  const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true): _toggleHistory,
                  const SingleActivator(LogicalKeyboardKey.enter, control: true): _pin,
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.pickTitle case final title?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.m, Spacing.m, 0),
                        child: Text(
                          title,
                          key: const Key('searchEverywhere.pickTitle'),
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, 0),
                        child: Wrap(
                          spacing: Spacing.xs,
                          children: [
                            for (final tab in NameSearchTab.values)
                              ChoiceChip(
                                key: Key('searchEverywhere.tab.${tab.name}'),
                                label: Text(searchTabLabel(tab, l10n)),
                                selected: tab == _tab,
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => _selectTab(tab),
                              ),
                          ],
                        ),
                      ),
                    _FilterBar(
                      filter: _filter,
                      mask: _mask,
                      onMaskChanged: _onMaskChanged,
                      onChanged: _setFilter,
                      onClear: _clearFilters,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(Spacing.m),
                      child: TextField(
                        key: const Key('searchEverywhere.field'),
                        controller: _text,
                        focusNode: _field,
                        autofocus: true,
                        onChanged: _onChanged,
                        style: theme.textTheme.bodyLarge,
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: widget.picking
                              ? l10n.searchPickClassHint
                              : _isText
                              ? l10n.searchTextHint
                              : _tab == NameSearchTab.files
                              ? l10n.searchGoToFileHint
                              : l10n.searchEverywhereHint,
                          border: const OutlineInputBorder(),
                          suffixIcon: !loading && history.isEmpty && !_isText
                              ? null
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (loading)
                                      const Padding(
                                        padding: EdgeInsets.all(Spacing.s),
                                        child: SizedBox.square(
                                          dimension: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      ),
                                    if (_isText)
                                      SearchOptionToggles(
                                        keyPrefix: 'searchEverywhere.text',
                                        query: options,
                                        onChanged: (next) {
                                          ref.read(textSearchOptionsProvider.notifier).set(next);
                                          setState(() => _selected = 0);
                                        },
                                      ),
                                    if (history.isNotEmpty)
                                      _HistoryButton(
                                        controller: _historyMenu,
                                        history: history,
                                        onPick: _pickHistory,
                                        onClear: () => unawaited(ref.read(searchHistoryProvider.notifier).clear()),
                                      ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: _isText
                          ? _textBody(l10n, query, indexed, invalidText, textError)
                          : switch (state) {
                              AsyncValue(:final error?) when !state.isLoading => AppErrorView(error: error),
                              _ when query.isEmpty => _Hint(
                                text: indexed == 0 ? l10n.searchNeedsIndex : l10n.searchEverywhereEmpty,
                                warning: indexed == 0,
                              ),
                              _ when _shown.isEmpty && !(state?.isLoading ?? true) => _Hint(
                                text: indexed == 0 ? l10n.searchNeedsIndex : l10n.searchNothingFound,
                                warning: indexed == 0,
                              ),
                              _ => ListView.builder(
                                key: const Key('searchEverywhere.results'),
                                controller: _scroll,
                                shrinkWrap: true,
                                itemExtent: SearchHitRow.height,
                                itemCount: _shown.length,
                                itemBuilder: (context, index) {
                                  final hit = _shown[index];
                                  final section =
                                      _tab == NameSearchTab.all && (index == 0 || _shown[index - 1].kind != hit.kind);
                                  return SearchHitRow(
                                    key: Key('searchEverywhere.hit.$index'),
                                    hit: hit,
                                    section: section ? searchKindLabel(hit.kind, l10n) : null,
                                    selected: index == _selected,
                                    onTap: () => _open(index),
                                  );
                                },
                              ),
                            },
                    ),
                    if (_isText && _textResult != null && query.isNotEmpty && invalidText == null)
                      TextSearchStatus(result: _textResult!),
                    Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.xs),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.picking ? l10n.searchPickClassFooter : l10n.searchEverywhereFooter,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          if (widget.onPin != null)
                            PopupOwner(
                              child: AppTooltip(
                                message: l10n.searchPinTooltip,
                                child: TextButton.icon(
                                  key: const Key('searchEverywhere.pin'),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    textStyle: theme.textTheme.bodySmall,
                                  ),
                                  icon: const Icon(Icons.push_pin_outlined, size: 14),
                                  label: Text(l10n.searchPin),
                                  onPressed: _canPin ? _pin : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label of a Search Everywhere tab.
String searchTabLabel(NameSearchTab tab, AppLocalizations l10n) => switch (tab) {
  NameSearchTab.all => l10n.searchTabAll,
  NameSearchTab.classes => l10n.searchTabClasses,
  NameSearchTab.members => l10n.searchTabMembers,
  NameSearchTab.files => l10n.searchTabFiles,
  NameSearchTab.archives => l10n.searchTabArchives,
  NameSearchTab.text => l10n.searchTabText,
};

/// Section label of a hit kind (*All* tab, results panel).
String searchKindLabel(NameHitKind kind, AppLocalizations l10n) => switch (kind) {
  NameHitKind.classType => l10n.searchTabClasses,
  NameHitKind.field || NameHitKind.method => l10n.searchTabMembers,
  NameHitKind.file => l10n.searchTabFiles,
  NameHitKind.archive => l10n.searchTabArchives,
};

/// Recent queries of Search Everywhere: a small history icon next to the field that opens a menu of the last
/// queries (Alt+↓ opens it too) and *Clear recent searches*.
final class _HistoryButton extends StatelessWidget {
  final MenuController controller;
  final List<String> history;
  final ValueChanged<String> onPick;
  final VoidCallback onClear;

  const _HistoryButton({required this.controller, required this.history, required this.onPick, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle;
    return PopupOwner(
      child: MenuAnchor(
        controller: controller,
        menuChildren: [
          for (final (i, q) in history.indexed)
            MenuItemButton(
              key: Key('searchEverywhere.history.$i'),
              leadingIcon: Icon(Icons.history, size: 16, color: theme.colorScheme.onSurfaceVariant),
              onPressed: () => onPick(q),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(q, maxLines: 1, overflow: TextOverflow.ellipsis, style: mono),
              ),
            ),
          const Divider(height: 1),
          MenuItemButton(
            key: const Key('searchEverywhere.history.clear'),
            leadingIcon: const Icon(Icons.delete_sweep_outlined, size: 16),
            onPressed: onClear,
            child: Text(l10n.searchHistoryClear, style: theme.textTheme.bodySmall),
          ),
        ],
        builder: (context, controller, _) => PopupOwner(
          child: IconButton(
            key: const Key('searchEverywhere.history'),
            tooltip: l10n.searchHistoryTooltip,
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            color: theme.colorScheme.onSurfaceVariant,
            icon: const Icon(Icons.history),
            onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          ),
        ),
      ),
    );
  }
}

/// File mask + archive filter of Search Everywhere (applies to every tab).
final class _FilterBar extends ConsumerWidget {
  final NameSearchFilter filter;
  final TextEditingController mask;
  final ValueChanged<String> onMaskChanged;
  final ValueChanged<NameSearchFilter> onChanged;
  final VoidCallback onClear;

  const _FilterBar({
    required this.filter,
    required this.mask,
    required this.onMaskChanged,
    required this.onChanged,
    required this.onClear,
  });

  /// Value of the *All archives* entry.
  static const _all = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle;
    final paths = ref.watch(searchArchivePathsProvider).value ?? const <String, String>{};
    final archive = filter.archive;
    final empty = filter.isEmpty && mask.text.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.m, Spacing.m, 0),
      child: Wrap(
        spacing: Spacing.s,
        runSpacing: Spacing.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: TextField(
              key: const Key('searchEverywhere.mask'),
              controller: mask,
              style: mono,
              onChanged: onMaskChanged,
              decoration: InputDecoration(
                isDense: true,
                labelText: l10n.searchFilterMask,
                hintText: l10n.searchFilterMaskHint,
                prefixIcon: const Icon(Icons.filter_alt_outlined, size: 18),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            width: 300,
            child: InkWell(
              key: const Key('searchEverywhere.archive'),
              borderRadius: BorderRadius.circular(4),
              onTap: () async {
                final picked = await showDialog<String>(
                  context: context,
                  barrierColor: Colors.black12,
                  builder: (_) => _ArchivePickerDialog(paths: paths, selected: archive?.sha256),
                );
                if (picked == null) return;
                onChanged(
                  filter.copyWith(
                    archive: () => picked == _all
                        ? null
                        : ArchiveScope(
                            sha256: picked,
                            path: paths[picked]!,
                            includeNested: archive?.includeNested ?? true,
                          ),
                  ),
                );
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  isDense: true,
                  labelText: l10n.searchFilterArchive,
                  prefixIcon: const Icon(Icons.inventory_2_outlined, size: 18),
                  suffixIcon: const Icon(Icons.arrow_drop_down),
                  border: const OutlineInputBorder(),
                ),
                child: Text(
                  archive == null ? l10n.searchFilterAllArchives : archiveNameOf(archive.path),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          if (archive != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  key: const Key('searchEverywhere.nested'),
                  value: archive.includeNested,
                  onChanged: (v) => onChanged(
                    filter.copyWith(
                      archive: () => ArchiveScope(sha256: archive.sha256, path: archive.path, includeNested: v ?? true),
                    ),
                  ),
                ),
                Text(l10n.searchFilterNested, style: theme.textTheme.bodySmall),
              ],
            ),
          if (!empty)
            PopupOwner(
              child: IconButton(
                key: const Key('searchEverywhere.clearFilters'),
                tooltip: l10n.searchFilterClear,
                iconSize: 18,
                icon: const Icon(Icons.filter_alt_off_outlined),
                onPressed: onClear,
              ),
            ),
        ],
      ),
    );
  }
}

/// File name of an archive's display path (`app.ear!/lib/core.jar` → `core.jar`).
String archiveNameOf(String path) => path.split('!/').last.split(RegExp(r'[/\\]')).last;

/// An archive in the picker: SHA-256, display path, and both lower-cased for matching.
typedef _PickerArchive = ({String sha256, String path, String lowerPath, String lowerName});

/// Searchable list of every archive for the archive filter (thousands of archives: virtualized). Every
/// whitespace-separated word of the query must occur in the archive's path (case-insensitive); file-name matches
/// come first. ↑↓ select, Enter picks, Esc closes. Returns the SHA-256, `''` for *All archives*.
final class _ArchivePickerDialog extends StatefulWidget {
  final Map<String, String> paths;
  final String? selected;

  const _ArchivePickerDialog({required this.paths, required this.selected});

  @override
  State<_ArchivePickerDialog> createState() => _ArchivePickerDialogState();
}

final class _ArchivePickerDialogState extends State<_ArchivePickerDialog> {
  static const _rowHeight = 40.0;

  late final List<_PickerArchive> _archives = [
    for (final e in widget.paths.entries)
      (sha256: e.key, path: e.value, lowerPath: e.value.toLowerCase(), lowerName: archiveNameOf(e.value).toLowerCase()),
  ]..sort((a, b) => a.path.compareTo(b.path));
  final _scroll = ScrollController();
  var _query = '';
  var _highlighted = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The rows shown; `null` = the *All archives* row (first, only without a query).
  List<_PickerArchive?> get _rows {
    final words = _query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return [null, ..._archives];
    int rank(_PickerArchive a) {
      if (a.lowerName.startsWith(words.first)) return 0;
      if (words.every(a.lowerName.contains)) return 1;
      return 2;
    }

    return <_PickerArchive>[
      for (final a in _archives)
        if (words.every(a.lowerPath.contains)) a,
    ]..sort((a, b) {
      final r = rank(a) - rank(b);
      return r != 0 ? r : a.path.compareTo(b.path);
    });
  }

  void _move(int delta, int count) {
    if (count == 0) return;
    setState(() => _highlighted = (_highlighted + delta).clamp(0, count - 1));
    if (!_scroll.hasClients) return;
    final top = _highlighted * _rowHeight;
    final position = _scroll.position;
    if (top < position.pixels) {
      _scroll.jumpTo(top);
    } else if (top + _rowHeight > position.pixels + position.viewportDimension) {
      _scroll.jumpTo((top + _rowHeight - position.viewportDimension).clamp(0, position.maxScrollExtent));
    }
  }

  void _pick(_PickerArchive? row) => Navigator.of(context).pop(row?.sha256 ?? _FilterBar._all);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final rows = _rows;
    if (_highlighted >= rows.length) _highlighted = rows.isEmpty ? 0 : rows.length - 1;
    void pickHighlighted() {
      if (rows.isNotEmpty) _pick(rows[_highlighted]);
    }

    return Dialog(
      key: const Key('archivePicker'),
      insetPadding: const EdgeInsets.all(Spacing.l),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 560,
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1, rows.length),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1, rows.length),
            const SingleActivator(LogicalKeyboardKey.pageDown): () => _move(8, rows.length),
            const SingleActivator(LogicalKeyboardKey.pageUp): () => _move(-8, rows.length),
            const SingleActivator(LogicalKeyboardKey.enter): pickHighlighted,
            const SingleActivator(LogicalKeyboardKey.numpadEnter): pickHighlighted,
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(Spacing.m),
                child: TextField(
                  key: const Key('archivePicker.field'),
                  autofocus: true,
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    hintText: l10n.searchFilterArchiveHint,
                    border: const OutlineInputBorder(),
                    suffixText: '${rows.where((r) => r != null).length} / ${_archives.length}',
                  ),
                  onChanged: (text) {
                    setState(() {
                      _query = text;
                      _highlighted = 0;
                    });
                    if (_scroll.hasClients) _scroll.jumpTo(0);
                  },
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: rows.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(Spacing.l),
                        child: Text(l10n.searchNothingFound, style: theme.textTheme.bodySmall),
                      )
                    : ListView.builder(
                        key: const Key('archivePicker.list'),
                        controller: _scroll,
                        itemExtent: _rowHeight,
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          final current = (row?.sha256 ?? _FilterBar._all) == (widget.selected ?? _FilterBar._all);
                          final name = row == null ? l10n.searchFilterAllArchives : archiveNameOf(row.path);
                          final folder = row == null ? '' : row.path.substring(0, row.path.length - name.length);
                          return Material(
                            color: index == _highlighted
                                ? theme.colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha)
                                : Colors.transparent,
                            child: InkWell(
                              key: Key('archivePicker.row.$index'),
                              onTap: () => _pick(row),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
                                child: Row(
                                  children: [
                                    Icon(
                                      row == null ? Icons.all_inclusive : Icons.inventory_2_outlined,
                                      size: 16,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: Spacing.s),
                                    Flexible(
                                      flex: 2,
                                      child: Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          fontWeight: current ? FontWeight.w700 : null,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: Spacing.s),
                                    Flexible(
                                      flex: 3,
                                      child: Text(folder, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                                    ),
                                    if (current) ...[
                                      const SizedBox(width: Spacing.s),
                                      Icon(Icons.check, size: 16, color: theme.colorScheme.primary),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _Hint extends StatelessWidget {
  final String text;
  final bool warning;

  const _Hint({required this.text, this.warning = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const Key('searchEverywhere.hint'),
      padding: const EdgeInsets.all(Spacing.l),
      child: Row(
        children: [
          if (warning) ...[
            Icon(Icons.info_outline, size: 18, color: theme.extension<StatusTheme>()!.warning),
            const SizedBox(width: Spacing.s),
          ],
          Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}

final class SearchHitRow extends StatelessWidget {
  static const height = 36.0;

  final NameHitEntity hit;

  /// Kind label in front of the first hit of a kind (*All* tab).
  final String? section;
  final bool selected;
  final VoidCallback onTap;

  /// A find bar's query (pinned results): its matches are highlighted instead of the search's.
  final TextMatcher? find;

  const SearchHitRow({
    required this.hit,
    required this.section,
    required this.selected,
    required this.onTap,
    this.find,
    super.key,
  });

  /// The texts a row shows (name, detail, archive file name): what a find bar searches.
  static List<String> textsOf(NameHitEntity hit) => [hit.name, hit.detail, archiveNameOf(hit.archivePath)];

  /// Matches of [find] in [text].
  static List<(int, int)> findRanges(TextMatcher find, String text) => [
    for (final m in find.regExp.allMatches(text))
      if (m.end > m.start) (m.start, m.end),
  ];

  static IconData iconOf(NameHitKind kind) => switch (kind) {
    NameHitKind.classType => Icons.data_object,
    NameHitKind.field => Icons.label_outline,
    NameHitKind.method => Icons.functions,
    NameHitKind.file => Icons.description_outlined,
    NameHitKind.archive => Icons.inventory_2_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final archive = hit.archivePath.split('!/').last.split(RegExp(r'[/\\]')).last;
    return Material(
      color: selected ? theme.colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                child: section == null
                    ? null
                    : Text(section!, style: muted, overflow: TextOverflow.ellipsis, maxLines: 1),
              ),
              Icon(iconOf(hit.kind), size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: Spacing.s),
              Flexible(
                flex: 3,
                child: HighlightedName(
                  name: hit.name,
                  ranges: find == null ? hit.ranges : findRanges(find!, hit.name),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: Spacing.s),
              Flexible(
                flex: 3,
                child: find == null
                    ? Text(hit.detail, style: muted, overflow: TextOverflow.ellipsis, maxLines: 1)
                    : HighlightedName(name: hit.detail, ranges: findRanges(find!, hit.detail), style: muted),
              ),
              const Spacer(),
              Flexible(
                flex: 2,
                child: find == null
                    ? Text(archive, style: muted, overflow: TextOverflow.ellipsis, maxLines: 1)
                    : HighlightedName(name: archive, ranges: findRanges(find!, archive), style: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [name] with the matched [ranges] in bold and the brand color (search results).
final class HighlightedName extends StatelessWidget {
  final String name;
  final List<(int, int)> ranges;
  final TextStyle? style;

  const HighlightedName({required this.name, required this.ranges, this.style, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strong = TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface);
    final spans = <TextSpan>[];
    var at = 0;
    for (final (start, end) in ranges) {
      if (start < at || end > name.length) continue;
      if (start > at) spans.add(TextSpan(text: name.substring(at, start)));
      spans.add(
        TextSpan(
          text: name.substring(start, end),
          style: strong.copyWith(backgroundColor: theme.extension<CodeTheme>()!.revealHighlight),
        ),
      );
      at = end;
    }
    if (at < name.length) spans.add(TextSpan(text: name.substring(at)));
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// One matching line of a *Text* search: its file and the line.
final class TextHitLine {
  final TextFileHitEntity file;
  final TextLineMatch line;

  const TextHitLine(this.file, this.line);

  /// Every matching line of [result], file by file.
  static List<TextHitLine> flatten(TextSearchResultEntity result) => [
    for (final f in result.files)
      for (final l in f.lines) TextHitLine(f, l),
  ];

  /// File name of the hit: a class's source is shown as its `.java` file.
  String get fileName {
    final name = file.entryName.split('/').last;
    return file.kind == SearchedTextKind.source && name.endsWith('.class')
        ? '${name.substring(0, name.length - 6)}.java'
        : name;
  }
}

/// What opening a *Text* hit shows: its file with the find bar open on [query], at the hit's line (a class searched
/// by its constants has no source lines yet: the find bar starts at the top of its decompiled source).
SearchTarget textSearchTargetOf(TextHitLine hit, TextQuery query) => OpenFileTarget(
  sha256: hit.file.archiveSha256,
  archivePath: hit.file.archivePath,
  entryName: hit.file.entryName,
  find: CodeFind(query: query, line: hit.file.kind == SearchedTextKind.constants ? null : hit.line.line),
);

/// A matching line of the *Text* tab: the line (leading blanks dropped, the first match kept in view) with its
/// matches highlighted, then file name and line, then the archive.
final class TextHitRow extends StatelessWidget {
  final TextHitLine hit;
  final bool selected;
  final VoidCallback onTap;

  /// A find bar's query (pinned results): its matches are highlighted instead of the search's.
  final TextMatcher? find;

  const TextHitRow({required this.hit, required this.selected, required this.onTap, this.find, super.key});

  /// Label of the file: `Foo.java:42`, or `Foo.class · constants only` for a class searched by its constants.
  static String fileLabel(TextHitLine hit, AppLocalizations l10n) => hit.file.kind == SearchedTextKind.constants
      ? '${hit.fileName} · ${l10n.searchTextConstantsOnly}'
      : '${hit.fileName}:${hit.line.line}';

  /// The texts a row shows (line excerpt, file label, archive file name): what a find bar searches.
  static List<String> textsOf(TextHitLine hit, AppLocalizations l10n) => [
    excerpt(hit.line.text, hit.line.ranges).$1,
    fileLabel(hit, l10n),
    archiveNameOf(hit.file.archivePath),
  ];

  /// Characters kept before the first match of a long line.
  static const _context = 32;

  /// The shown part of [text] and its [ranges] moved along.
  static (String, List<(int, int)>) excerpt(String text, List<(int, int)> ranges) {
    var start = 0;
    while (start < text.length && (text[start] == ' ' || text[start] == '\t')) {
      start++;
    }
    final first = ranges.isEmpty ? start : ranges.first.$1;
    var prefix = '';
    if (first - start > _context) {
      start = first - _context;
      prefix = '…';
    }
    if (ranges.isNotEmpty && ranges.first.$1 < start) start = ranges.first.$1;
    final shift = start - prefix.length;
    return (
      '$prefix${text.substring(start)}',
      [
        for (final (a, b) in ranges)
          if (a >= start) (a - shift, b - shift),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final mono = theme.extension<CodeTheme>()!.textStyle;
    final (text, ranges) = excerpt(hit.line.text, hit.line.ranges);
    final label = fileLabel(hit, l10n);
    final archive = archiveNameOf(hit.file.archivePath);
    final find = this.find;
    return Material(
      color: selected ? theme.colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
          child: Row(
            children: [
              Icon(
                switch (hit.file.kind) {
                  SearchedTextKind.source => Icons.code,
                  SearchedTextKind.constants => Icons.data_object,
                  SearchedTextKind.text => Icons.description_outlined,
                },
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: Spacing.s),
              Expanded(
                flex: 5,
                child: HighlightedName(
                  name: text,
                  ranges: find == null ? ranges : SearchHitRow.findRanges(find, text),
                  style: mono,
                ),
              ),
              const SizedBox(width: Spacing.m),
              Flexible(
                flex: 3,
                child: find == null
                    ? Text(label, style: muted, overflow: TextOverflow.ellipsis, maxLines: 1, textAlign: TextAlign.end)
                    : HighlightedName(name: label, ranges: SearchHitRow.findRanges(find, label), style: muted),
              ),
              const SizedBox(width: Spacing.s),
              Flexible(
                flex: 2,
                child: find == null
                    ? Text(
                        archive,
                        style: muted,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        textAlign: TextAlign.end,
                      )
                    : HighlightedName(name: archive, ranges: SearchHitRow.findRanges(find, archive), style: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Summary of a *Text* search below its results: matches and files (or progress while it runs) and why something
/// may be missing (match limit, archives not indexed, classes searched by their constants only).
final class TextSearchStatus extends StatelessWidget {
  final TextSearchResultEntity result;

  /// Key of the status line.
  final String keyName;

  const TextSearchStatus({required this.result, this.keyName = 'searchEverywhere.textStatus', super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final warning = theme.textTheme.bodySmall?.copyWith(color: theme.extension<StatusTheme>()!.warning);
    final parts = <(String, bool)>[
      (
        result.done
            ? l10n.searchTextSummary(result.matchCount, result.files.length)
            : l10n.searchTextProgress(result.searchedCount, result.candidateCount),
        false,
      ),
      if (result.truncated) (l10n.searchTextTruncated(Formatters.count(SearchTextUseCase.maxMatches, locale)), true),
      if (result.unindexedCount > 0) (l10n.searchTextNotIndexed(result.unindexedCount), true),
      if (result.constantsOnlyCount > 0) (l10n.searchTextConstantsNote(result.constantsOnlyCount), false),
    ];
    return Container(
      key: Key(keyName),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.xs),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            for (final (i, (text, warn)) in parts.indexed) ...[
              if (i > 0) TextSpan(text: ' · ', style: muted),
              TextSpan(text: text, style: warn ? warning : muted),
            ],
          ],
        ),
      ),
    );
  }
}
