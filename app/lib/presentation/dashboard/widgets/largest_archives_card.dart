import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/scan/domain/archive_summary_entity.dart';
import 'package:seclous_jdecompiler/core/scan/domain/java_version.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// The archives with the most classes (name, classes, Java range, size, locations). A row opens the
/// archive's detail, *Show all* the Archives tab.
final class LargestArchivesCard extends StatelessWidget {
  final List<ArchiveSummaryEntity> archives;
  final ValueChanged<ArchiveSummaryEntity>? onOpen;
  final VoidCallback? onShowAll;

  const LargestArchivesCard({required this.archives, this.onOpen, this.onShowAll, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final headerStyle = theme.textTheme.bodySmall;

    return OverviewCard(
      title: l10n.overviewLargestArchives,
      trailing: onShowAll == null
          ? null
          : TextButton(
              key: const Key('largestArchives.showAll'),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: onShowAll,
              child: Text(l10n.overviewShowAll),
            ),
      flush: true,
      child: archives.isEmpty
          ? OverviewEmptyText(l10n.overviewNoArchives)
          : Column(
              children: [
                _Row(
                  cells: [
                    Text(l10n.overviewColumnArchive, style: headerStyle),
                    Text(l10n.overviewColumnClasses, style: headerStyle),
                    Text(l10n.overviewColumnJava, style: headerStyle),
                    Text(l10n.overviewColumnSize, style: headerStyle),
                    Text(l10n.overviewColumnLocations, style: headerStyle),
                  ],
                ),
                for (final archive in archives) ...[
                  const Divider(height: 1),
                  _Row(
                    key: Key('largestArchives.${archive.sha256}'),
                    onTap: onOpen == null ? null : () => onOpen!(archive),
                    cells: [
                      AppTooltip(
                        message: '${archive.path}\nSHA-256 ${archive.sha256}',
                        child: Row(
                          children: [
                            Icon(Icons.inventory_2_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
                            const SizedBox(width: Spacing.s),
                            Expanded(child: Text(archive.name, overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                      Text(Formatters.count(archive.classCount, locale)),
                      Text(JavaVersion.range(archive.minClassMajor, archive.maxClassMajor) ?? '–'),
                      Text(Formatters.bytes(archive.size, locale)),
                      Text(Formatters.count(archive.locationCount, locale)),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

final class _Row extends StatelessWidget {
  final List<Widget> cells;
  final VoidCallback? onTap;

  const _Row({required this.cells, this.onTap, super.key});

  static const _flex = [5, 2, 2, 2, 2];

  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, child: _content(context));

  Widget _content(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
    child: DefaultTextStyle.merge(
      style: Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            Expanded(
              flex: _flex[i],
              child: Padding(
                padding: EdgeInsets.only(right: i == cells.length - 1 ? 0 : Spacing.s),
                child: cell,
              ),
            ),
        ],
      ),
    ),
  );
}
