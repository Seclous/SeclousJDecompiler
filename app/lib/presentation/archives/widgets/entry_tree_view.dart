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

  const EntryTreeView({
    required this.tree,
    required this.onOpen,
    required this.keyPrefix,
    this.trailing,
    this.trailingHeaders = const [],
    this.trailingWidth = 88,
    this.selected,
    this.expandAll = false,
    super.key,
  });

  @override
  State<EntryTreeView> createState() => _EntryTreeViewState();
}

final class _EntryTreeViewState extends State<EntryTreeView> {
  static const _rowHeight = 28.0;

  final _filter = TextEditingController();
  late final Set<String> _expanded = widget.expandAll ? _allFolders(widget.tree.roots) : {};

  static Set<String> _allFolders(List<EntryTreeNode> nodes) => {
    for (final n in nodes)
      if (n.isFolder) ...{n.key, ..._allFolders(n.children)},
  };

  @override
  void dispose() {
    _filter.dispose();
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
                  itemCount: rows.length,
                  itemExtent: _rowHeight,
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    final node = row.node;
                    final entry = node.entry;
                    final isSelected = !node.isFolder && entry != null && entry == widget.selected;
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
