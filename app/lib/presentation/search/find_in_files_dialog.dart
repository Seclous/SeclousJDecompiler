import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/core/search/state/search_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';
import 'package:seclous_jdecompiler/presentation/search/search_target.dart';

/// Opens Find in Files (F7.2) and returns what to open. [where] is the archive / file the user is at (offered as
/// scopes); [scope] preselects one.
Future<SearchTarget?> showFindInFiles(BuildContext context, {SearchContext? where, SearchScope? scope}) =>
    showDialog<SearchTarget>(
      context: context,
      builder: (_) => FindInFilesDialog(where: where, initialScope: scope),
    );

enum _ScopeKind { all, archive, file }

/// Find in Files, like the JetBrains dialog: query with match case · whole words · regex, scope (*All* ·
/// *Archive* with or without nested archives · *File*), file mask; results grouped by archive → file with a preview
/// of the selected match. Searches while typing. ↑↓ / F4 / Shift+F4 select a match, Enter opens it at its line.
final class FindInFilesDialog extends ConsumerStatefulWidget {
  final SearchContext? where;
  final SearchScope? initialScope;

  const FindInFilesDialog({this.where, this.initialScope, super.key});

  static const debounce = Duration(milliseconds: 300);

  @override
  ConsumerState<FindInFilesDialog> createState() => _FindInFilesDialogState();
}

/// A row of the result list: an archive header, a file, or a matching line of a file.
typedef _Row = ({String? archive, TextFileHitEntity? file, TextLineMatch? line});

final class _FindInFilesDialogState extends ConsumerState<FindInFilesDialog> {
  late final FindInFilesState _initial = ref.read(findInFilesProvider);
  late final _text = TextEditingController(text: _initial.query?.text ?? '');
  late final _mask = TextEditingController(text: _initial.mask);
  late var _query = _initial.query ?? const TextQuery('');
  late _ScopeKind _scopeKind;
  ({String sha256, String path})? _archive;
  var _includeNested = true;
  final _scroll = ScrollController();
  Timer? _debounce;

  /// Index into the rows of the selected line row (`-1` = none).
  var _selected = -1;
  CodeFind? _previewFind;
  (int, TextLineMatch)? _previewFor;

  @override
  void initState() {
    super.initState();
    final where = widget.where;
    final scope = widget.initialScope ?? _initial.scope;
    switch (scope) {
      case ArchiveScope(:final sha256, :final path, :final includeNested):
        _scopeKind = _ScopeKind.archive;
        _archive = (sha256: sha256, path: path);
        _includeNested = includeNested;
      case FileScope() when where?.entryName != null:
        _scopeKind = _ScopeKind.file;
      case _:
        _scopeKind = _ScopeKind.all;
    }
    _archive ??= where == null ? null : (sha256: where.sha256, path: where.archivePath);
    // A new scope or a previous search that doesn't match what is shown: search again.
    if (_text.text.isNotEmpty && (_initial.scope != _scope || _initial.status == FindStatus.idle)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _mask.dispose();
    _scroll.dispose();
    super.dispose();
  }

  SearchScope get _scope {
    final where = widget.where;
    return switch (_scopeKind) {
      _ScopeKind.file when where?.entryName != null => FileScope(
        sha256: where!.sha256,
        archivePath: where.archivePath,
        entryName: where.entryName!,
      ),
      _ScopeKind.archive when _archive != null => ArchiveScope(
        sha256: _archive!.sha256,
        path: _archive!.path,
        includeNested: _includeNested,
      ),
      _ => const AllScope(),
    };
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(FindInFilesDialog.debounce, _run);
  }

  void _run() {
    _debounce?.cancel();
    if (!mounted) return;
    setState(() => _selected = -1);
    if (_query.text.isEmpty) return;
    unawaited(ref.read(findInFilesProvider.notifier).search(_query, _scope, _mask.text));
  }

  void _setQuery(TextQuery query) {
    setState(() => _query = query);
    _schedule();
  }

  List<_Row> _rows(TextSearchResultEntity? result) {
    if (result == null) return const [];
    final rows = <_Row>[];
    String? archive;
    for (final file in result.files) {
      if (file.archivePath != archive) {
        archive = file.archivePath;
        rows.add((archive: archive, file: null, line: null));
      }
      rows.add((archive: null, file: file, line: null));
      for (final line in file.lines) {
        rows.add((archive: null, file: file, line: line));
      }
    }
    return rows;
  }

  void _move(List<_Row> rows, int delta) {
    if (rows.isEmpty) return;
    var i = _selected;
    do {
      i += delta;
    } while (i >= 0 && i < rows.length && rows[i].line == null);
    if (i < 0 || i >= rows.length) {
      // Wrap around (F4 at the end goes to the first match).
      i = delta > 0 ? rows.indexWhere((r) => r.line != null) : rows.lastIndexWhere((r) => r.line != null);
    }
    if (i < 0) return;
    setState(() => _selected = i);
    if (_scroll.hasClients) {
      const row = _ResultRow.height;
      final position = _scroll.position;
      final top = i * row;
      if (top < position.pixels) {
        _scroll.jumpTo(top);
      } else if (top + row > position.pixels + position.viewportDimension) {
        _scroll.jumpTo((top + row - position.viewportDimension).clamp(0, position.maxScrollExtent));
      }
    }
  }

  void _open(List<_Row> rows, [int? index]) {
    final i = index ?? _selected;
    if (i < 0 || i >= rows.length) {
      _run();
      return;
    }
    final row = rows[i];
    final file = row.file;
    if (file == null) return;
    final line = row.line ?? file.lines.first;
    Navigator.of(context).pop(
      OpenFileTarget(
        sha256: file.archiveSha256,
        archivePath: file.archivePath,
        entryName: file.entryName,
        // Constants have no line in the source: the find bar goes to the first match there.
        find: CodeFind(query: _query, line: file.kind == SearchedTextKind.constants ? null : line.line),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(findInFilesProvider);
    final result = state.result;
    final rows = _rows(result);
    if (_selected >= rows.length) _selected = -1;
    if (_selected < 0) {
      final first = rows.indexWhere((r) => r.line != null);
      if (first >= 0) _selected = first;
    }
    final selected = _selected >= 0 ? rows[_selected] : null;
    final size = MediaQuery.sizeOf(context);

    return Dialog(
      key: const Key('findInFiles'),
      insetPadding: const EdgeInsets.all(Spacing.l),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: size.width * 0.92 > 1100 ? 1100 : size.width * 0.92,
        height: size.height * 0.88 > 820 ? 820 : size.height * 0.88,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(rows, 1),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(rows, -1),
            const SingleActivator(LogicalKeyboardKey.f4): () => _move(rows, 1),
            const SingleActivator(LogicalKeyboardKey.f4, shift: true): () => _move(rows, -1),
            const SingleActivator(LogicalKeyboardKey.enter): () => _open(rows),
            const SingleActivator(LogicalKeyboardKey.numpadEnter): () => _open(rows),
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.l, Spacing.m, Spacing.s, 0),
                child: Row(
                  children: [
                    Text(l10n.findInFilesTitle, style: theme.textTheme.titleMedium),
                    const Spacer(),
                    PopupOwner(
                      child: IconButton(
                        key: const Key('findInFiles.close'),
                        tooltip: l10n.commonClose,
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('findInFiles.query'),
                        controller: _text,
                        autofocus: true,
                        style: theme.extension<CodeTheme>()!.textStyle,
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: l10n.findInFilesHint,
                          border: const OutlineInputBorder(),
                          errorText: state.invalidQuery == null ? null : l10n.searchInvalidRegex,
                        ),
                        onChanged: (text) => _setQuery(_query.copyWith(text: text)),
                      ),
                    ),
                    const SizedBox(width: Spacing.s),
                    SearchOptionToggles(query: _query, onChanged: _setQuery, keyPrefix: 'findInFiles'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.l),
                child: Wrap(
                  spacing: Spacing.m,
                  runSpacing: Spacing.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SegmentedButton<_ScopeKind>(
                      key: const Key('findInFiles.scope'),
                      showSelectedIcon: false,
                      style: const ButtonStyle(visualDensity: VisualDensity.compact),
                      segments: [
                        ButtonSegment(
                          value: _ScopeKind.all,
                          label: Text(l10n.findInFilesScopeAll, key: const Key('findInFiles.scope.all')),
                        ),
                        ButtonSegment(
                          value: _ScopeKind.archive,
                          label: Text(l10n.findInFilesScopeArchive, key: const Key('findInFiles.scope.archive')),
                        ),
                        ButtonSegment(
                          value: _ScopeKind.file,
                          enabled: widget.where?.entryName != null,
                          tooltip: widget.where?.entryName == null ? l10n.findInFilesScopeFileUnavailable : null,
                          label: Text(l10n.findInFilesScopeFile, key: const Key('findInFiles.scope.file')),
                        ),
                      ],
                      selected: {_scopeKind},
                      onSelectionChanged: (s) {
                        setState(() => _scopeKind = s.single);
                        _schedule();
                      },
                    ),
                    if (_scopeKind == _ScopeKind.archive) ...[
                      _ArchivePicker(
                        selected: _archive,
                        onSelected: (a) {
                          setState(() => _archive = a);
                          _schedule();
                        },
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            key: const Key('findInFiles.nested'),
                            value: _includeNested,
                            onChanged: (v) {
                              setState(() => _includeNested = v ?? true);
                              _schedule();
                            },
                          ),
                          Text(l10n.findInFilesIncludeNested, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ],
                    if (_scopeKind == _ScopeKind.file && widget.where?.entryName != null)
                      Text(widget.where!.entryName!, style: theme.extension<CodeTheme>()!.textStyle),
                    if (_scopeKind != _ScopeKind.file)
                      SizedBox(
                        width: 260,
                        child: TextField(
                          key: const Key('findInFiles.mask'),
                          controller: _mask,
                          style: theme.extension<CodeTheme>()!.textStyle,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.findInFilesMask,
                            hintText: '*.xml, *.properties, !*Test*',
                            border: const OutlineInputBorder(),
                            suffixIcon: state.recentMasks.isEmpty
                                ? null
                                : PopupOwner(
                                    child: MenuAnchor(
                                      menuChildren: [
                                        for (final (i, m) in state.recentMasks.indexed)
                                          MenuItemButton(
                                            key: Key('findInFiles.mask.recent.$i'),
                                            onPressed: () {
                                              _mask.text = m;
                                              _run();
                                            },
                                            child: Text(m),
                                          ),
                                      ],
                                      builder: (context, controller, _) => PopupOwner(
                                        child: IconButton(
                                          key: const Key('findInFiles.mask.recent'),
                                          tooltip: l10n.findInFilesRecentMasks,
                                          iconSize: 18,
                                          icon: const Icon(Icons.history),
                                          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                          onChanged: (_) => _schedule(),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.s),
              const Divider(height: 1),
              Expanded(
                child: state.error != null
                    ? AppErrorView(error: state.error!, onRetry: _run)
                    : rows.isEmpty
                    ? _EmptyResults(state: state)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 3,
                            child: ListView.builder(
                              key: const Key('findInFiles.results'),
                              controller: _scroll,
                              itemExtent: _ResultRow.height,
                              itemCount: rows.length,
                              itemBuilder: (context, index) => _ResultRow(
                                key: Key('findInFiles.row.$index'),
                                row: rows[index],
                                selected: index == _selected,
                                onTap: () => setState(() => _selected = index),
                                onOpen: () => _open(rows, index),
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          Expanded(flex: 2, child: _preview(selected)),
                        ],
                      ),
              ),
              _StatusBar(state: state, onCancel: ref.read(findInFilesProvider.notifier).cancel),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview(_Row? row) {
    final file = row?.file;
    final line = row?.line;
    final docId = file?.docId;
    if (file == null || line == null) return const SizedBox.shrink();
    if (docId == null) {
      return _LinesPreview(file: file, query: _query);
    }
    final key = (docId, line);
    if (_previewFor != key) {
      _previewFor = key;
      _previewFind = CodeFind(query: _query, line: line.line);
    }
    final state = ref.watch(searchDocTextProvider(docId));
    final text = state.value;
    if (text == null) {
      return state.hasError ? AppErrorView(error: state.error!) : const Center(child: CircularProgressIndicator());
    }
    return _Preview(key: ValueKey(docId), text: text, java: file.kind == SearchedTextKind.source, find: _previewFind!);
  }
}

/// The selected file's text with the matches highlighted, scrolled to the selected one.
final class _Preview extends StatefulWidget {
  final String text;
  final bool java;
  final CodeFind find;

  const _Preview({required this.text, required this.java, required this.find, super.key});

  @override
  State<_Preview> createState() => _PreviewState();
}

final class _PreviewState extends State<_Preview> {
  late List<CodeToken> _tokens = widget.java ? JavaTokenizer.tokenize(widget.text).tokens : const [];

  @override
  void didUpdateWidget(_Preview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _tokens = widget.java ? JavaTokenizer.tokenize(widget.text).tokens : const [];
  }

  @override
  Widget build(BuildContext context) => HighlightedCodeView(
    key: const Key('findInFiles.preview'),
    text: widget.text,
    tokens: _tokens,
    find: widget.find,
    showFindBar: false,
  );
}

/// Preview of a file read directly (not indexed): its matching lines.
final class _LinesPreview extends StatelessWidget {
  final TextFileHitEntity file;
  final TextQuery query;

  const _LinesPreview({required this.file, required this.query});

  @override
  Widget build(BuildContext context) => HighlightedCodeView(
    key: const Key('findInFiles.preview'),
    text: file.lines.map((l) => l.text).join('\n'),
    tokens: const [],
    find: CodeFind(query: query),
    showFindBar: false,
  );
}

/// Picks the archive of the *Archive* scope (filterable list of every archive).
final class _ArchivePicker extends ConsumerWidget {
  final ({String sha256, String path})? selected;
  final ValueChanged<({String sha256, String path})> onSelected;

  const _ArchivePicker({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paths = ref.watch(searchArchivePathsProvider).value ?? const <String, String>{};
    final entries = paths.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    String nameOf(String path) => path.split('!/').last.split(RegExp(r'[/\\]')).last;
    return DropdownMenu<String>(
      key: const Key('findInFiles.archive'),
      width: 320,
      initialSelection: selected?.sha256,
      enableFilter: true,
      requestFocusOnTap: true,
      label: Text(context.l10n.findInFilesScopeArchive),
      dropdownMenuEntries: [
        for (final e in entries) DropdownMenuEntry(value: e.key, label: nameOf(e.value), labelWidget: Text(e.value)),
      ],
      onSelected: (sha256) {
        if (sha256 != null) onSelected((sha256: sha256, path: paths[sha256]!));
      },
    );
  }
}

final class _ResultRow extends StatelessWidget {
  static const height = 26.0;

  final _Row row;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onOpen;

  const _ResultRow({required this.row, required this.selected, required this.onTap, required this.onOpen, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final Widget child;
    if (row.archive case final archive?) {
      child = Row(
        children: [
          Icon(Icons.inventory_2_outlined, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: Spacing.xs),
          Expanded(
            child: Text(
              archive,
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else if (row.line case final line?) {
      // Long lines: show the text from a little before the first match.
      final first = line.ranges.first.$1;
      final cut = first > 60 ? first - 40 : 0;
      final text = cut > 0 ? '…${line.text.substring(cut)}' : line.text;
      final shift = cut > 0 ? 1 - cut : 0;
      child = Row(
        children: [
          const SizedBox(width: 2 * Spacing.l),
          SizedBox(
            width: 48,
            child: Text('${line.line}', style: mono.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          Expanded(
            child: HighlightedName(
              name: text.trimRight(),
              ranges: [for (final (s, e) in line.ranges) (s + shift, e + shift)],
              style: mono,
            ),
          ),
        ],
      );
    } else {
      final file = row.file!;
      final slash = file.entryName.lastIndexOf('/');
      child = Row(
        children: [
          const SizedBox(width: Spacing.l),
          Icon(
            file.kind == SearchedTextKind.text ? Icons.description_outlined : Icons.data_object,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: Spacing.xs),
          Text(file.entryName.substring(slash + 1), style: theme.textTheme.bodySmall),
          const SizedBox(width: Spacing.s),
          Expanded(
            child: Text(
              [
                if (slash > 0) file.entryName.substring(0, slash),
                if (file.kind == SearchedTextKind.constants) l10n.findInFilesConstantsOnly,
                l10n.findInFilesMatchCount(file.matchCount),
              ].join(' · '),
              style: muted,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }
    final isLine = row.line != null;
    return Material(
      color: selected ? theme.colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha) : Colors.transparent,
      child: InkWell(
        onTap: isLine ? onTap : null,
        onDoubleTap: row.archive == null ? onOpen : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ),
    );
  }
}

final class _EmptyResults extends StatelessWidget {
  final FindInFilesState state;

  const _EmptyResults({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = switch (state.status) {
      FindStatus.idle => l10n.findInFilesStart,
      FindStatus.running => l10n.findInFilesSearching,
      _ => l10n.searchNothingFound,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.l),
        child: Text(text, key: const Key('findInFiles.empty'), style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}

/// "N matches in M files", progress + cancel while running, and notes on what wasn't searched fully.
final class _StatusBar extends StatelessWidget {
  final FindInFilesState state;
  final VoidCallback onCancel;

  const _StatusBar({required this.state, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final result = state.result;
    final warning = theme.extension<StatusTheme>()!.warning;
    final notes = <String>[
      if (result != null && result.readDirectly) l10n.findInFilesReadDirectly,
      if (result != null && !result.readDirectly && result.unindexedCount > 0)
        l10n.findInFilesNotIndexed(result.unindexedCount),
      if (result != null && result.constantsOnlyCount > 0) l10n.findInFilesConstantsNote(result.constantsOnlyCount),
      if (result != null && result.truncated) l10n.findInFilesTruncated(Formatters.count(result.matchCount, locale)),
      if (state.status == FindStatus.cancelled) l10n.findInFilesCancelled,
    ];
    return Container(
      key: const Key('findInFiles.status'),
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.xs),
      child: Row(
        children: [
          if (state.isRunning) ...[
            const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: Spacing.s),
          ],
          if (result != null)
            Text(
              state.isRunning
                  ? l10n.findInFilesProgress(result.searchedCount, result.candidateCount)
                  : l10n.findInFilesSummary(result.matchCount, result.files.length),
              key: const Key('findInFiles.summary'),
              style: theme.textTheme.bodySmall,
            ),
          if (notes.isNotEmpty) ...[
            const SizedBox(width: Spacing.m),
            Icon(Icons.info_outline, size: 14, color: warning),
            const SizedBox(width: Spacing.xs),
            Expanded(
              child: Text(
                notes.join(' · '),
                key: const Key('findInFiles.notes'),
                style: theme.textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ] else
            const Spacer(),
          if (state.isRunning)
            TextButton(key: const Key('findInFiles.cancel'), onPressed: onCancel, child: Text(l10n.commonCancel)),
          Text(
            l10n.findInFilesKeys,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
