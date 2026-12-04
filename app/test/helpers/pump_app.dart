import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/bytecode/data/bytecode_repo_impl.dart';
import 'package:seclous_jdecompiler/core/decompilation/data/decompilation_repo_impl.dart';
import 'package:seclous_jdecompiler/core/findings/data/findings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/java_runtime/data/java_runtime_repo_impl.dart';
import 'package:seclous_jdecompiler/core/search/data/search_repo_impl.dart';
import 'package:seclous_jdecompiler/core/xref/data/xref_repo_impl.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/app_localizations_delegates.dart';
import 'package:seclous_jdecompiler/services/storage/shared_preferences_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_bytecode_repo.dart';
import 'fake_decompilation_repo.dart';
import 'fake_findings_repo.dart';
import 'fake_java_runtime_repo.dart';
import 'fake_search_repo.dart';
import 'fake_xref_repo.dart';

/// Creates in-memory SharedPreferences (no platform channel needed).
Future<SharedPreferences> fakeSharedPreferences([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Overrides every provider that `main.dart` normally overrides, plus the ones that would start external
/// processes (Java detection, decompiler bridge): [java] / [decompilation] default to fakes that report
/// Java 21 and a workspace with nothing decompiled yet; [xref] defaults to a fake with nothing indexed,
/// [bytecode] to a fake `javap`, [search] to a small index over the `FakeInspectionRepo` archives, [findings] to
/// `FakeFindingsRepo.sample`.
Future<List<Override>> defaultTestOverrides([
  Map<String, Object> prefs = const {},
  FakeJavaRuntimeRepo? java,
  FakeDecompilationRepo? decompilation,
  FakeXrefRepo? xref,
  FakeBytecodeRepo? bytecode,
  FakeSearchRepo? search,
  FakeFindingsRepo? findings,
]) async {
  final sharedPreferences = await fakeSharedPreferences(prefs);
  return [
    sharedPreferencesProvider.overrideWithValue(sharedPreferences),
    javaRuntimeRepoProvider.overrideWithValue(java ?? FakeJavaRuntimeRepo()),
    decompilationRepoProvider.overrideWithValue(decompilation ?? FakeDecompilationRepo()),
    xrefRepoProvider.overrideWithValue(xref ?? FakeXrefRepo()),
    bytecodeRepoProvider.overrideWithValue(bytecode ?? FakeBytecodeRepo()),
    searchRepoProvider.overrideWithValue(search ?? FakeSearchRepo()),
    findingsRepoProvider.overrideWithValue(findings ?? FakeFindingsRepo()),
  ];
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
