import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/state/search_provider.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/search/search_target.dart';

/// Opens Search Everywhere (F7.1) on [tab] — Go to File is the *Files* tab — and returns what to open.
Future<SearchTarget?> showSearchEverywhere(BuildContext context, {NameSearchTab tab = NameSearchTab.all}) =>
    showDialog<SearchTarget>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => SearchEverywhereDialog(initialTab: tab),
    );

/// Search Everywhere / Go to File, like the JetBrains popup: tabs *All · Classes · Members · Files · Archives*
/// (Tab / Shift+Tab switch), live results while typing, ↑↓ select, Enter opens, Esc closes. `Foo:42` opens at
/// line 42.
final class SearchEverywhereDialog extends ConsumerStatefulWidget {
  final NameSearchTab initialTab;

  const SearchEverywhereDialog({this.initialTab = NameSearchTab.all, super.key});

  static const debounce = Duration(milliseconds: 120);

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

  /// Last hits shown, kept while the next query loads.
  List<NameHitEntity> _shown = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(SearchEverywhereDialog.debounce, () {
      if (mounted) {
        setState(() {
          _query = text;
          _selected = 0;
        });
      }
    });
  }

  void _selectTab(NameSearchTab tab) => setState(() {
    _tab = tab;
    _selected = 0;
  });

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
    if (_shown.isEmpty) return;
    setState(() => _selected = (_selected + delta).clamp(0, _shown.length - 1));
    _ensureVisible();
  }

  void _ensureVisible() {
    if (!_scroll.hasClients) return;
    const row = _HitRow.height;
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
    if (i < 0 || i >= _shown.length) return;
    final hit = _shown[i];
    final line = NameQuery.parse(_text.text).line;
    final entryName = hit.entryName;
    Navigator.of(context).pop(switch (hit.kind) {
      NameHitKind.archive => OpenArchiveTarget(sha256: hit.archiveSha256, archivePath: hit.archivePath),
      NameHitKind.field || NameHitKind.method => OpenFileTarget(
        sha256: hit.archiveSha256,
        archivePath: hit.archivePath,
        entryName: entryName!,
        declaration: (name: hit.memberName!, descriptor: hit.descriptor!, isMethod: hit.kind == NameHitKind.method),
      ),
      NameHitKind.classType || NameHitKind.file => OpenFileTarget(
        sha256: hit.archiveSha256,
        archivePath: hit.archivePath,
        entryName: entryName!,
        find: line == null ? null : CodeFind(line: line),
      ),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final query = _query.trim();
    final state = query.isEmpty ? null : ref.watch(nameSearchProvider((query: query, tab: _tab)));
    if (query.isEmpty) {
      _shown = const [];
    } else if (state?.value case final hits?) {
      _shown = _visible(hits);
    }
    if (_selected >= _shown.length) _selected = _shown.isEmpty ? 0 : _shown.length - 1;
    final indexed = ref.watch(xrefSummaryProvider).value?.indexedArchiveCount ?? 0;
    final size = MediaQuery.sizeOf(context);

    return Align(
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
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, 0),
                    child: Wrap(
                      spacing: Spacing.xs,
                      children: [
                        for (final tab in NameSearchTab.values)
                          ChoiceChip(
                            key: Key('searchEverywhere.tab.${tab.name}'),
                            label: Text(_tabLabel(tab, l10n)),
                            selected: tab == _tab,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => _selectTab(tab),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Spacing.m),
                    child: TextField(
                      key: const Key('searchEverywhere.field'),
                      controller: _text,
                      autofocus: true,
                      onChanged: _onChanged,
                      style: theme.textTheme.bodyLarge,
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: const Icon(Icons.search, size: 20),
                        hintText: _tab == NameSearchTab.files ? l10n.searchGoToFileHint : l10n.searchEverywhereHint,
                        border: const OutlineInputBorder(),
                        suffixIcon: state?.isLoading ?? false
                            ? const Padding(
                                padding: EdgeInsets.all(Spacing.s),
                                child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: switch (state) {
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
                        itemExtent: _HitRow.height,
                        itemCount: _shown.length,
                        itemBuilder: (context, index) {
                          final hit = _shown[index];
                          final section =
                              _tab == NameSearchTab.all && (index == 0 || _shown[index - 1].kind != hit.kind);
                          return _HitRow(
                            key: Key('searchEverywhere.hit.$index'),
                            hit: hit,
                            section: section ? _kindLabel(hit.kind, l10n) : null,
                            selected: index == _selected,
                            onTap: () => _open(index),
                          );
                        },
                      ),
                    },
                  ),
                  Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.xs),
                    child: Text(l10n.searchEverywhereFooter, style: theme.textTheme.bodySmall),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _tabLabel(NameSearchTab tab, AppLocalizations l10n) => switch (tab) {
    NameSearchTab.all => l10n.searchTabAll,
    NameSearchTab.classes => l10n.searchTabClasses,
    NameSearchTab.members => l10n.searchTabMembers,
    NameSearchTab.files => l10n.searchTabFiles,
    NameSearchTab.archives => l10n.searchTabArchives,
  };

  static String _kindLabel(NameHitKind kind, AppLocalizations l10n) => switch (kind) {
    NameHitKind.classType => l10n.searchTabClasses,
    NameHitKind.field || NameHitKind.method => l10n.searchTabMembers,
    NameHitKind.file => l10n.searchTabFiles,
    NameHitKind.archive => l10n.searchTabArchives,
  };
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

final class _HitRow extends StatelessWidget {
  static const height = 36.0;

  final NameHitEntity hit;

  /// Kind label in front of the first hit of a kind (*All* tab).
  final String? section;
  final bool selected;
  final VoidCallback onTap;

  const _HitRow({required this.hit, required this.section, required this.selected, required this.onTap, super.key});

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
                child: HighlightedName(name: hit.name, ranges: hit.ranges, style: theme.textTheme.bodyMedium),
              ),
              const SizedBox(width: Spacing.s),
              Flexible(
                flex: 3,
                child: Text(hit.detail, style: muted, overflow: TextOverflow.ellipsis, maxLines: 1),
              ),
              const Spacer(),
              Flexible(
                flex: 2,
                child: Text(archive, style: muted, overflow: TextOverflow.ellipsis, maxLines: 1),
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
