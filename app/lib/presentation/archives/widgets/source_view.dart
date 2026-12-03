import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/copy_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// *Source* sub-tab of the class view (F4.2): the decompiled source of the class (its top-level class for
/// nested classes), decompiled on first open and cached. Plain monospace text until the code viewer (F5)
/// adds highlighting. Without a usable Java it offers to pick one.
final class SourceView extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;

  const SourceView({required this.sha256, required this.entry, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final key = (sha256: sha256, entry: entry);
    final state = ref.watch(decompiledSourceProvider(key));
    void retry() => ref.read(decompiledSourceProvider(key).notifier).retry();

    return switch (state) {
      AsyncData(:final value) when !state.isLoading => _Result(source: value, entry: entry, onRetry: retry),
      AsyncError(:final error) when !state.isLoading => _JavaOrError(error: error, onRetry: retry),
      _ => Center(
        key: const Key('source.loading'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: Spacing.m),
            Text(l10n.sourceDecompiling, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    };
  }
}

final class _Result extends StatefulWidget {
  final DecompiledSourceEntity source;
  final ArchiveEntryEntity entry;
  final VoidCallback onRetry;

  const _Result({required this.source, required this.entry, required this.onRetry});

  @override
  State<_Result> createState() => _ResultState();
}

final class _ResultState extends State<_Result> {
  /// Shared by the [Scrollbar] and the vertical scroll view: on desktop there is no implicit
  /// `PrimaryScrollController`, so a controller-less `Scrollbar` throws on every mouse-wheel scroll.
  final _vertical = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _Result(:source, :entry, :onRetry) = widget;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle;
    final status = theme.extension<StatusTheme>()!;
    final nested = source.entryName != entry.name;

    final text = source.source;
    if (text == null) {
      return ListView(
        key: const Key('source.failed'),
        padding: const EdgeInsets.all(Spacing.l),
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: Spacing.s),
              Flexible(child: Text(l10n.sourceFailedTitle, style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: Spacing.s),
          Text(l10n.sourceFailedMessage, style: theme.textTheme.bodySmall),
          if (source.error case final error?)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.sourceDetails),
              children: [SelectableText(error, style: mono.copyWith(fontSize: 12))],
            ),
          const SizedBox(height: Spacing.s),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('source.retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.sourceRetry),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.xs, Spacing.s, Spacing.xs),
          child: Row(
            children: [
              if (source.engine == DecompilerEngine.cfr) ...[
                Icon(Icons.warning_amber_outlined, size: 16, color: status.warning),
                const SizedBox(width: Spacing.xs),
              ],
              Flexible(
                child: AppTooltip(
                  message: source.engine == DecompilerEngine.cfr ? source.error ?? '' : '',
                  child: Text(
                    [
                      source.engine == DecompilerEngine.cfr ? l10n.sourceByCfr : l10n.sourceByVineflower,
                      if (nested)
                        l10n.sourceNestedNote(
                          JavaDescriptors.className(source.entryName.replaceAll(RegExp(r'\.class$'), '')),
                        ),
                    ].join(' · '),
                    key: const Key('source.engine'),
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const Spacer(),
              CopyButton(value: text, tooltip: l10n.sourceCopy),
              PopupOwner(
                child: IconButton(
                  key: const Key('source.retry'),
                  tooltip: l10n.sourceRetry,
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.refresh),
                  onPressed: onRetry,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: Scrollbar(
            controller: _vertical,
            child: SingleChildScrollView(
              key: const Key('source.scroll'),
              controller: _vertical,
              padding: const EdgeInsets.all(Spacing.l),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(text, key: const Key('source.text'), style: mono),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Error of the source view. Missing or too old Java gets the Java-home prompt (F4.1): pick a folder
/// (saved in the settings) or open the settings.
final class _JavaOrError extends ConsumerWidget {
  final Object error;
  final VoidCallback onRetry;

  const _JavaOrError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final exception = ExceptionMapper.map(error);
    final needsJava = exception is JavaNotFound || exception is JavaTooOld || exception is DecompilerUnavailable;
    if (!needsJava) return AppErrorView(error: exception, onRetry: onRetry);

    Future<void> chooseJava() async {
      final directory = await ref.read(pathPickerProvider).pickDirectory();
      if (directory != null) await ref.read(settingsProvider.notifier).changeJavaPath(directory);
    }

    return SingleChildScrollView(
      key: const Key('source.needsJava'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppErrorView(error: exception),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.l),
            child: Wrap(
              spacing: Spacing.s,
              runSpacing: Spacing.s,
              children: [
                FilledButton.icon(
                  key: const Key('source.chooseJava'),
                  onPressed: chooseJava,
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                  label: Text(l10n.sourceChooseJava),
                ),
                OutlinedButton(
                  key: const Key('source.openSettings'),
                  onPressed: () => Navigator.of(context).pushNamed(Routes.settings),
                  child: Text(l10n.sourceOpenSettings),
                ),
                TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
