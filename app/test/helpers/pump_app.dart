import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/app_localizations_delegates.dart';
import 'package:seclous_jdecompiler/services/storage/shared_preferences_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Creates in-memory SharedPreferences (no platform channel needed).
Future<SharedPreferences> fakeSharedPreferences([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Overrides every provider that `main.dart` normally overrides.
Future<List<Override>> defaultTestOverrides([Map<String, Object> prefs = const {}]) async {
  final sharedPreferences = await fakeSharedPreferences(prefs);
  return [sharedPreferencesProvider.overrideWithValue(sharedPreferences)];
}

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside a themed, localized MaterialApp with a ProviderScope.
  Future<void> pumpScreen(
    Widget widget, {
    List<Override> overrides = const [],
    ThemeMode themeMode = ThemeMode.light,
    Locale locale = const Locale('en'),
    Map<String, WidgetBuilder> routes = const {},
  }) async {
    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          home: widget,
          routes: routes,
        ),
      ),
    );
    await pumpAndSettle();
  }
}
