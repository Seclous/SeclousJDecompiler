import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/copy_button.dart';

/// Breadcrumb of the drill-down views: an "All archives" segment that opens the archives list, then the
/// archive path with original names, one segment per nesting level (`app.ear !/ web.war !/ …`).
/// Segments that are archives of the workspace can be opened; the full path can be copied.
final class ArchivePathBreadcrumb extends StatelessWidget {
  /// Display path (`/opt/app.ear!/WEB-INF/lib/core.jar!/com/acme/Foo.class`).
  final String path;

  /// Opens the archive at the given prefix of [path]; `null` if the prefix isn't an archive.
  final VoidCallback? Function(String prefix) onOpenPrefix;

  /// Opens the archives list (the "All archives" segment).
  final VoidCallback onOpenRoot;

  const ArchivePathBreadcrumb({required this.path, required this.onOpenPrefix, required this.onOpenRoot, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final separator = mono.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final segments = path.split('!/');

    final children = <Widget>[];
    for (final (i, segment) in segments.indexed) {
      final last = i == segments.length - 1;
      final prefix = segments.take(i + 1).join('!/');
      final onTap = last ? null : onOpenPrefix(prefix);
      if (i > 0) children.add(Text(' !/ ', style: separator));
      final label = Text(
        segment,
        style: last ? mono.copyWith(fontWeight: FontWeight.w700) : mono,
        overflow: TextOverflow.ellipsis,
      );
      children.add(
        onTap == null
            ? label
            : InkWell(key: Key('breadcrumb.$i'), onTap: onTap, mouseCursor: SystemMouseCursors.click, child: label),
      );
    }

    return Row(
      children: [
        // Pinned left: stays visible while a long path is scrolled to its end.
        TextButton.icon(
          key: const Key('breadcrumb.root'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
            minimumSize: Size.zero,
          ),
          onPressed: onOpenRoot,
          icon: const Icon(Icons.inventory_2_outlined, size: 16),
          label: Text(context.l10n.archiveBreadcrumbRoot),
        ),
        Icon(Icons.chevron_right, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: Spacing.xs),
        Expanded(
          // Left-aligned while it fits; scrolled to the end (innermost level) when it doesn't.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(children: children),
              ),
            ),
          ),
        ),
        CopyButton(value: path, tooltip: context.l10n.archiveCopyPath),
      ],
    );
  }
}

/// Small rounded label next to a title (GAV, module name, "multi-release", …).
final class InfoTag extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool mono;

  const InfoTag(this.label, {this.icon, this.mono = false, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = mono
        ? theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12)
        : theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(Styling.controlRadius),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14), const SizedBox(width: Spacing.xs)],
          Flexible(
            child: Text(label, style: style, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

/// Label/value pairs in two columns (identity, class info).
final class KeyValueList extends StatelessWidget {
  final List<(String, Widget)> rows;
  final double labelWidth;

  const KeyValueList({required this.rows, this.labelWidth = 120, super.key});

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: labelWidth,
                  child: Text(label, style: labelStyle),
                ),
                Expanded(child: value),
              ],
            ),
          ),
      ],
    );
  }
}
