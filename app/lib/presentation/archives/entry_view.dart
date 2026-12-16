import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/archive_nav.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/code_scroll_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/hex_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';

/// One entry of an archive (F3.3): text view for text entries, hex view for everything.
final class EntryView extends ConsumerStatefulWidget {
  final EntryRoute route;

  /// Opens the archives list (first breadcrumb segment).
  final VoidCallback onOpenRoot;
  final VoidCallback? Function(String prefix) onOpenPrefix;

  /// Mode to show (navigation history); `null` = text for text entries, hex otherwise. Applied unless it is the one the
  /// view last reported through [onLocationChanged].
  final EntryLocation? location;

  /// Reports a switch between hex and text: a navigation.
  final ValueChanged<EntryLocation>? onLocationChanged;

  const EntryView({
    required this.route,
    required this.onOpenRoot,
    required this.onOpenPrefix,
    this.location,
    this.onLocationChanged,
    super.key,
  });

  @override
  ConsumerState<EntryView> createState() => _EntryViewState();
}

final class _EntryViewState extends ConsumerState<EntryView> {
  /// `null` until chosen: text for text entries, hex otherwise.
  late bool? _hex = widget.location?.hex;

  /// Last location reported to or applied from the parent.
  late EntryLocation? _reported = widget.location;

  @override
  void didUpdateWidget(EntryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final location = widget.location;
    if (identical(location, oldWidget.location) || (location != null && identical(location, _reported))) return;
    _reported = location;
    _hex = location?.hex;
  }

  void _select(bool hex) {
    setState(() => _hex = hex);
    final location = EntryLocation(hex: hex);
    _reported = location;
    widget.onLocationChanged?.call(location);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final entry = widget.route.entry;
    final key = (sha256: widget.route.sha256, entry: entry);
    final state = ref.watch(entryContentProvider(key));
    final content = state.value;
    final isText = content?.isText ?? false;
    final hex = _hex ?? !isText;

    final tags = [
      InfoTag(Formatters.bytes(entry.size, locale)),
      InfoTag('CRC32 ${entry.crc32.toRadixString(16).padLeft(8, '0')}', mono: true),
      InfoTag(
        entry.method == 0 ? l10n.entryStored : l10n.entryDeflated(Formatters.bytes(entry.compressedSize, locale)),
      ),
      if (entry.verified == true) InfoTag(l10n.archiveVerified, icon: Icons.check),
      if (entry.verified == false) InfoTag(l10n.archiveChecksumMismatches(1), icon: Icons.warning_amber_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchivePathBreadcrumb(
          onOpenRoot: widget.onOpenRoot,
          path: '${widget.route.path}!/${entry.name}',
          onOpenPrefix: widget.onOpenPrefix,
        ),
        const SizedBox(height: Spacing.s),
        Wrap(
          spacing: Spacing.s,
          runSpacing: Spacing.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(entry.baseName, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            ...tags,
          ],
        ),
        const SizedBox(height: Spacing.m),
        Row(
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                ButtonSegment(
                  value: false,
                  enabled: isText,
                  label: Text(l10n.entryText, key: const Key('entry.text')),
                  tooltip: isText ? null : l10n.entryNotText,
                ),
                ButtonSegment(value: true, label: Text(l10n.classViewHex, key: const Key('entry.hex'))),
              ],
              selected: {hex},
              onSelectionChanged: (s) => _select(s.single),
            ),
            const SizedBox(width: Spacing.m),
            if (content != null && content.truncated)
              Expanded(
                child: Text(
                  l10n.entryTruncated(
                    Formatters.bytes(content.bytes.length, locale),
                    Formatters.bytes(content.totalSize, locale),
                  ),
                  key: const Key('entry.truncated'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
        const SizedBox(height: Spacing.s),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: switch (state) {
              AsyncValue(value: final EntryContentEntity c) =>
                hex ? HexView(bytes: c.bytes) : _TextBody(text: c.text, find: widget.route.find),
              AsyncValue(:final error?) => AppErrorView(
                error: error,
                onRetry: () => ref.invalidate(entryContentProvider(key)),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ),
      ],
    );
  }
}

/// Text with line numbers and a find bar (F7.4); very large texts are virtualized by line instead (no find bar).
final class _TextBody extends StatelessWidget {
  /// Larger texts are laid out line by line (one paragraph would be slow).
  static const maxFindableLength = 2 * 1024 * 1024;

  final String text;
  final CodeFind? find;

  const _TextBody({required this.text, this.find});

  @override
  Widget build(BuildContext context) {
    if (text.length <= maxFindableLength) {
      return HighlightedCodeView(
        text: text,
        tokens: const [],
        textKey: const Key('entry.textView.text'),
        scrollKey: const Key('entry.textView'),
        horizontalKey: const Key('entry.textView.hscroll'),
        find: find,
      );
    }
    final theme = Theme.of(context);
    final style = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final numberStyle = style.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final lines = text.split(RegExp(r'\r\n|\n|\r'));
    final gutter = CodeScrollView.linesWidth(context, ['${lines.length}'], numberStyle);

    return SelectionArea(
      child: CodeScrollView(
        horizontalKey: const Key('entry.textView.hscroll'),
        contentWidth: CodeScrollView.linesWidth(context, lines, style) + gutter + 3 * Spacing.m,
        builder: (context, vertical) => ListView.builder(
          key: const Key('entry.textView'),
          controller: vertical,
          padding: const EdgeInsets.all(Spacing.m),
          itemCount: lines.length,
          itemBuilder: (context, index) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: gutter,
                child: SelectionContainer.disabled(
                  child: Text('${index + 1}', style: numberStyle, textAlign: TextAlign.right),
                ),
              ),
              const SizedBox(width: Spacing.m),
              Expanded(child: Text(lines[index], style: style, softWrap: false)),
            ],
          ),
        ),
      ),
    );
  }
}
