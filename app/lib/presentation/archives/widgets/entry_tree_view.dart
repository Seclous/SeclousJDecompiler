import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';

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

final class _EntryTreeViewState extends State<EntryTreeView> {
  static const _rowHeight = 28.0;

  final _filter = TextEditingController();
  final _scroll = ScrollController();
  late final Set<String> _expanded = widget.expandAll ? _allFolders(widget.tree.roots) : {};

  static Set<String> _allFolders(List<EntryTreeNode> nodes) => {
    for (final n in nodes)
      if (n.isFolder) ...{n.key, ..._allFolders(n.children)},
  };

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

  /// Clears the filter, expands the requested folder and scrolls it to the top after the next layout.
  void _reveal() {
    final key = widget.reveal?.key;
    if (key == null) return;
    _filter.clear();
    _expanded.add(key);
    final index = widget.tree.rows(expanded: _expanded).indexWhere((r) => r.node.key == key);
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo((index * _rowHeight).clamp(0.0, _scroll.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _filter.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final muted = theme.textTheme.bodySmall;
    final rows = widget.tree.rows(expanded: _expanded, filter: _filter.text);
    final trailing = widget.trailing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(Spacing.s),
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
                    final release = node.release;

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
