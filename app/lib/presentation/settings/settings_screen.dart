import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/java_runtime/state/java_runtime_provider.dart';
import 'package:seclous_jdecompiler/core/layout/state/pane_layout_provider.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/app_backdrop.dart';

final class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// Language names are shown in their own language (endonyms), so they are not translated.
  static const _languageNames = {'en': 'English', 'de': 'Deutsch'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settingsState = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    final Widget body = switch (settingsState) {
      AsyncData(:final value) => ListView(
        padding: const EdgeInsets.all(Spacing.xl),
        children: [
          _SectionTitle(l10n.settingsThemeLabel),
          SegmentedButton<ThemePreference>(
            key: const Key('settings.theme'),
            segments: [
              ButtonSegment(value: ThemePreference.system, label: Text(l10n.settingsThemeSystem)),
              ButtonSegment(value: ThemePreference.light, label: Text(l10n.settingsThemeLight)),
              ButtonSegment(value: ThemePreference.dark, label: Text(l10n.settingsThemeDark)),
            ],
            selected: {value.themePreference},
            onSelectionChanged: (selection) => notifier.changeThemePreference(selection.single),
          ),
          const SizedBox(height: Spacing.xl),
          _SectionTitle(l10n.settingsLanguageLabel),
          SegmentedButton<String?>(
            key: const Key('settings.language'),
            segments: [
              ButtonSegment(value: null, label: Text(l10n.settingsLanguageSystem)),
              for (final code in SupportedLanguages.codes)
                ButtonSegment(value: code, label: Text(_languageNames[code] ?? code)),
            ],
            selected: {value.languageCode},
            onSelectionChanged: (selection) => notifier.changeLanguage(selection.single),
          ),
          const SizedBox(height: Spacing.xl),
          _SectionTitle(l10n.settingsLayoutLabel),
          const _LayoutSection(),
          const SizedBox(height: Spacing.xl),
          _SectionTitle(l10n.settingsJavaLabel),
          _JavaSection(javaPath: value.javaPath),
        ],
      ),
      AsyncError(:final error) => AppErrorView(error: error, onRetry: () => ref.invalidate(settingsProvider)),
      _ => const Center(child: CircularProgressIndicator()),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.commonSettings)),
      body: AppBackdrop(child: body),
    );
  }
}

final class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.s),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// Resizable pane widths (`ResizablePane`): help text + *Reset layout* (disabled while nothing is saved).
final class _LayoutSection extends ConsumerWidget {
  const _LayoutSection();

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final done = context.l10n.settingsLayoutResetDone;
    await ref.read(paneLayoutProvider.notifier).resetAll();
    if (!context.mounted) return;
    final result = ref.read(paneLayoutProvider);
    if (result.hasError) {
      showAppError(messenger, context, result.error!);
    } else {
      messenger.showSnackBar(SnackBar(content: Text(done), duration: const Duration(seconds: 2)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hasCustomWidths = ref.watch(paneLayoutProvider).value?.isNotEmpty ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.settingsLayoutHelp, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: Spacing.s),
        OutlinedButton.icon(
          key: const Key('settings.layout.reset'),
          icon: const Icon(Icons.restart_alt, size: 18),
          label: Text(l10n.settingsLayoutReset),
          onPressed: hasCustomWidths ? () => _reset(context, ref) : null,
        ),
      ],
    );
  }
}

/// Java runtime of the decompiler (F4.1): the configured path (text field + folder picker + reset) and
/// the result of the detection.
final class _JavaSection extends ConsumerStatefulWidget {
  final String? javaPath;

  const _JavaSection({required this.javaPath});

  @override
  ConsumerState<_JavaSection> createState() => _JavaSectionState();
}

final class _JavaSectionState extends ConsumerState<_JavaSection> {
  late final _controller = TextEditingController(text: widget.javaPath ?? '');

  @override
  void didUpdateWidget(_JavaSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.javaPath != widget.javaPath) _controller.text = widget.javaPath ?? '';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(String? path) => ref.read(settingsProvider.notifier).changeJavaPath(path);

  Future<void> _browse() async {
    final directory = await ref.read(pathPickerProvider).pickDirectory();
    if (directory != null) await _save(directory);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final runtime = ref.watch(javaRuntimeProvider);
    final status = theme.extension<StatusTheme>()!;
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);

    final Widget detection = switch (runtime) {
      AsyncData(:final value) => Column(
        key: const Key('settings.java.found'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline, size: 18, color: status.success),
              const SizedBox(width: Spacing.s),
              Flexible(
                child: Text(
                  l10n.settingsJavaFound(value.version, switch (value.source) {
                    JavaRuntimeSource.configured => l10n.settingsJavaSourceConfigured,
                    JavaRuntimeSource.javaHome => l10n.settingsJavaSourceJavaHome,
                    JavaRuntimeSource.path => l10n.settingsJavaSourcePath,
                  }),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 26, top: Spacing.xs),
            child: SelectableText(value.executable, style: mono),
          ),
          if (!value.hasJavap)
            Padding(
              padding: const EdgeInsets.only(left: 26, top: Spacing.xs),
              child: Text(l10n.settingsJavaNoJavap, style: theme.textTheme.bodySmall),
            ),
        ],
      ),
      AsyncError(:final error) => Container(
        key: const Key('settings.java.error'),
        child: AppErrorView(error: error),
      ),
      _ => Row(
        children: [
          const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: Spacing.s),
          Text(l10n.settingsJavaDetecting),
        ],
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.settingsJavaHelp, style: theme.textTheme.bodySmall),
        const SizedBox(height: Spacing.s),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('settings.java.path'),
                controller: _controller,
                style: mono,
                decoration: InputDecoration(
                  labelText: l10n.settingsJavaPath,
                  hintText: l10n.settingsJavaAutomatic,
                  isDense: true,
                ),
                onSubmitted: _save,
              ),
            ),
            const SizedBox(width: Spacing.s),
            OutlinedButton(
              key: const Key('settings.java.browse'),
              onPressed: _browse,
              child: Text(l10n.settingsJavaBrowse),
            ),
            const SizedBox(width: Spacing.s),
            FilledButton(
              key: const Key('settings.java.apply'),
              onPressed: () => _save(_controller.text),
              child: Text(l10n.settingsJavaApply),
            ),
          ],
        ),
        const SizedBox(height: Spacing.s),
        Wrap(
          spacing: Spacing.s,
          children: [
            TextButton(
              key: const Key('settings.java.reset'),
              onPressed: widget.javaPath == null ? null : () => _save(null),
              child: Text(l10n.settingsJavaReset),
            ),
            TextButton(
              key: const Key('settings.java.redetect'),
              onPressed: runtime.isLoading ? null : () => ref.read(javaRuntimeProvider.notifier).refresh(),
              child: Text(l10n.settingsJavaRedetect),
            ),
          ],
        ),
        const SizedBox(height: Spacing.s),
        detection,
      ],
    );
  }
}
