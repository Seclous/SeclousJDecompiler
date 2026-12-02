import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';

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
        ],
      ),
      AsyncError(:final error) => AppErrorView(error: error, onRetry: () => ref.invalidate(settingsProvider)),
      _ => const Center(child: CircularProgressIndicator()),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.commonSettings)),
      body: body,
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
