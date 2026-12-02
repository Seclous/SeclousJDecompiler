import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/common/errors/error_reporter.dart';
import 'package:seclous_jdecompiler/core/settings/domain/app_settings_entity.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/app_localizations_delegates.dart';

final class SeclousJDecompilerApp extends ConsumerStatefulWidget {
  const SeclousJDecompilerApp({super.key});

  @override
  ConsumerState<SeclousJDecompilerApp> createState() => _SeclousJDecompilerAppState();
}

final class _SeclousJDecompilerAppState extends ConsumerState<SeclousJDecompilerApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<Object>? _errorSubscription;

  @override
  void initState() {
    super.initState();
    // Unhandled errors from the global handlers are shown as SnackBars.
    _errorSubscription = ref.read(errorReporterProvider).errors.listen(_showError);
  }

  @override
  void dispose() {
    _errorSubscription?.cancel();
    super.dispose();
  }

  void _showError(Object error) {
    final messenger = _messengerKey.currentState;
    final context = _messengerKey.currentContext;
    if (messenger == null || context == null) return;
    showAppError(messenger, context, error);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? AppSettingsEntity.defaults;

    // Errors while changing settings are reported non-blocking.
    ref.listen(settingsProvider, (previous, next) {
      if (next case AsyncError(:final error)) _showError(error);
    });

    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,

      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode(settings.themePreference),

      locale: settings.languageCode == null ? null : Locale(settings.languageCode!),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,

      initialRoute: Routes.home,
      routes: Routes.routes,
    );
  }

  static ThemeMode _themeMode(ThemePreference preference) => switch (preference) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };
}
