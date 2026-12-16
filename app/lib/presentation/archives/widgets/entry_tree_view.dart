import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Virtualized tree of archive entries with a filter field: directories or packages expand and
/// collapse, entries open on tap. Optional per-row trailing cells (size, CRC32, …).
final class EntryTreeView extends StatefulWidget {
  final EntryTree tree;
  final ValueChanged<ArchiveEntryEntity> onOpen;

  /// Cells right of the name for an entry row; `null` for none.
  final List<Widget> Function(ArchiveEntryEntity entry)? trailing;

  /// Header labels of the trailing cells (shown when [trailing] is set).
  final List<String> trailingHeaders;
  final double trailingWidth;
  final ArchiveEntryEntity? selected;
  final String keyPrefix;

  /// Expand every folder initially (small trees such as the class list of one package).
  final bool expandAll;

  /// Folder to reveal when the tree is shown or the request changes.
  final EntryTreeReveal? reveal;

  /// Tooltip of a *locate* button next to the filter (`<keyPrefix>.locate`, IntelliJ's "Select Opened File"): it
  /// expands the folders of [selected], scrolls to it and flashes its row like a code reveal. `null` = no button.
  final String? locateTooltip;

  /// *Expand all* / *Collapse all* buttons next to the filter (`<keyPrefix>.expandAll` / `.collapseAll`).
  final bool expandButtons;

  const EntryTreeView({
    required this.tree,
    required this.onOpen,
    required this.keyPrefix,
    this.trailing,
    this.trailingHeaders = const [],
    this.trailingWidth = 88,
    this.selected,
    this.expandAll = false,
    this.reveal,
    this.locateTooltip,
    this.expandButtons = false,
    super.key,
  });

  @override
  State<EntryTreeView> createState() => _EntryTreeViewState();
}

/// A request to show one folder of an [EntryTreeView]: expanded, highlighted and scrolled to the top.
/// Compared by identity, so a new request for the same folder reveals it again.
final class EntryTreeReveal {
  /// [EntryTreeNode.key] of the folder (`p::com.acme` for a package of [EntryTree.classes]).
  final String key;

  EntryTreeReveal(this.key);
}

final class _EntryTreeViewState extends State<EntryTreeView> with SingleTickerProviderStateMixin {
  static const _rowHeight = 28.0;

  final _filter = TextEditingController();
  final _scroll = ScrollController();
  late final Set<String> _expanded = widget.expandAll ? widget.tree.folderKeys : {};

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(EntryTreeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.reveal, oldWidget.reveal)) _reveal();
  }

  /// Clears the filter, expands the requested folder and its parents and scrolls it to the top after the next layout.
  void _reveal() {
    final key = widget.reveal?.key;
    final path = key == null ? null : widget.tree.pathOfKey(key);
    if (path == null) return;
    _filter.clear();
    _expanded.addAll(path);
    final index = widget.tree.rows(expanded: _expanded).indexWhere((r) => r.node.key == key);
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo((index * _rowHeight).clamp(0.0, _scroll.position.maxScrollExtent));
    });
  }

  /// Key of the row flashed by [_locate]; `null` = none.
  String? _flashKey;
  late final _flash = AnimationController(vsync: this, duration: HighlightedCodeView.revealDuration)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) setState(() => _flashKey = null);
    });

  /// Same curve as the code views' reveal: solid for the first half, then fading out.
  late final Animation<double> _flashOpacity = TweenSequence([
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeOut)), weight: 1),
  ]).animate(_flash);

  /// Shows [EntryTreeView.selected]: clears the filter, expands its folders, scrolls it ~⅓ from the top when it
  /// isn't fully visible and flashes the row.
  void _locate() {
    final entry = widget.selected;
    final path = entry == null ? null : widget.tree.pathOf(entry);
    if (path == null) return;
    final key = path.last;
    setState(() {
      _filter.clear();
      _expanded.addAll(path.take(path.length - 1));
      _flashKey = key;
    });
    _flash.forward(from: 0);
    final index = widget.tree.rows(expanded: _expanded).indexWhere((r) => r.node.key == key);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || index < 0) return;
      final position = _scroll.position;
      final top = index * _rowHeight;
      final visible = top >= position.pixels && top + _rowHeight <= position.pixels + position.viewportDimension;
      if (visible) return;
      _scroll.jumpTo((top - position.viewportDimension / 3).clamp(0.0, position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _flash.dispose();
    _filter.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final codeTheme = theme.extension<CodeTheme>()!;
    final mono = codeTheme.textStyle.copyWith(fontSize: 12);
    final muted = theme.textTheme.bodySmall;
    final rows = widget.tree.rows(expanded: _expanded, filter: _filter.text);
    final trailing = widget.trailing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(Spacing.s),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: Key('${widget.keyPrefix}.filter'),
                  controller: _filter,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.filter_list, size: 18),
                    hintText: l10n.commonFilterHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              // Own semantics nodes for the tooltip popups (PopupOwner, arc42 TD-1).
              if (widget.expandButtons) ...[
                PopupOwner(
                  child: IconButton(
                    key: Key('${widget.keyPrefix}.expandAll'),
                    tooltip: l10n.commonExpandAll,
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.unfold_more),
                    onPressed: () => setState(() => _expanded.addAll(widget.tree.folderKeys)),
                  ),
                ),
                PopupOwner(
                  child: IconButton(
                    key: Key('${widget.keyPrefix}.collapseAll'),
                    tooltip: l10n.commonCollapseAll,
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.unfold_less),
                    onPressed: () => setState(_expanded.clear),
                  ),
                ),
              ],
              if (widget.locateTooltip case final tooltip?)
                PopupOwner(
                  child: IconButton(
                    key: Key('${widget.keyPrefix}.locate'),
                    tooltip: tooltip,
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.my_location),
                    onPressed: widget.selected == null ? null : _locate,
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null && widget.trailingHeaders.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
            child: Row(
              children: [
                const Spacer(),
                for (final h in widget.trailingHeaders)
                  SizedBox(
                    width: widget.trailingWidth,
                    child: Text(
                      h,
                      style: muted?.copyWith(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.right,
                    ),
                  ),
              ],
            ),
          ),
        const Divider(height: 1),
        Expanded(
          child: rows.isEmpty
              ? Center(child: Text(l10n.commonNothingFound, style: muted))
              : ListView.builder(
                  key: Key('${widget.keyPrefix}.list'),
                  controller: _scroll,
                  itemCount: rows.length,
                  itemExtent: _rowHeight,
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    final node = row.node;
                    final entry = node.entry;
                    final isSelected = node.isFolder
                        ? node.key == widget.reveal?.key
                        : entry != null && entry == widget.selected;
                    final label = node.isFolder && node.label.isEmpty ? l10n.classViewDefaultPackage : node.label;
                    // A multi-release tree names its release on its top-level folders only.
                    final release = row.depth == 0 ? node.release : null;

                    return InkWell(
                      key: Key('${widget.keyPrefix}.${node.key}'),
                      onTap: node.isFolder
                          ? () => setState(() {
                              if (!_expanded.remove(node.key)) _expanded.add(node.key);
                            })
                          : () => widget.onOpen(entry!),
                      child: Container(
                        color: isSelected
                            ? theme.colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha)
                            : null,
                        child: Stack(
                          children: [
                            if (node.key == _flashKey)
                              Positioned.fill(
                                child: FadeTransition(
                                  key: Key('${widget.keyPrefix}.flash'),
                                  opacity: _flashOpacity,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: codeTheme.revealHighlight,
                                      border: Border(
                                        left: BorderSide(
                                          color: codeTheme.revealHighlight.withValues(alpha: 1),
                                          width: Styling.revealHighlightBarWidth,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Padding(
                              padding: EdgeInsets.only(left: Spacing.s + row.depth * 16.0, right: Spacing.s),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 18,
                                    child: node.isFolder
                                        ? Icon(row.expanded ? Icons.expand_more : Icons.chevron_right, size: 16)
                                        : null,
                                  ),
                                  Icon(_iconOf(node), size: 16, color: theme.colorScheme.onSurfaceVariant),
                                  const SizedBox(width: Spacing.xs),
                                  Expanded(
                                    child: Text(
                                      release == null ? label : l10n.classViewReleasePackage(label, '$release'),
                                      style: node.isFolder ? mono.copyWith(fontWeight: FontWeight.w600) : mono,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (node.isFolder)
                                    Text('${node.leafCount}', style: muted)
                                  else if (trailing != null && entry != null)
                                    for (final cell in trailing(entry))
                                      SizedBox(
                                        width: widget.trailingWidth,
                                        child: Align(alignment: Alignment.centerRight, child: cell),
                                      ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  static IconData _iconOf(EntryTreeNode node) {
    if (node.isFolder) {
      return node.release != null || node.key.startsWith('p:') ? Icons.inventory_outlined : Icons.folder_outlined;
    }
    final entry = node.entry!;
    if (entry.isClass) return Icons.data_object;
    if (entry.looksLikeArchive) return Icons.inventory_2_outlined;
    return Icons.description_outlined;
  }
}
