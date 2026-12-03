import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/bytecode_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/app_localizations_delegates.dart';

import '../../../helpers/fake_bytecode_repo.dart';
import '../../../helpers/overlay_semantics.dart';
import '../../../helpers/pump_app.dart';

const _entry = ArchiveEntryEntity(index: 1, name: 'com/acme/Invoice.class', size: 100, compressedSize: 80);

void main() {
  late FakeBytecodeRepo repo;

  setUp(() => repo = FakeBytecodeRepo());

  Future<void> pump(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
    Locale locale = const Locale('en'),
    bool settle = true,
  }) async {
    const widget = Scaffold(
      body: BytecodeView(sha256: 'abc', entry: _entry),
    );
    final overrides = await defaultTestOverrides(const {}, null, null, null, repo);
    if (settle) {
      await tester.pumpScreen(widget, overrides: overrides, themeMode: themeMode, locale: locale);
    } else {
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            home: widget,
          ),
        ),
      );
    }
  }

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('renders highlighted javap output in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        await pump(tester, themeMode: themeMode, locale: locale);
        expect(find.byKey(const Key('bytecode.text')), findsOneWidget);
        expect(find.textContaining('invokespecial'), findsOneWidget);

        final code = Theme.of(tester.element(find.byKey(const Key('bytecode.text')))).extension<CodeTheme>()!;
        final root = tester.widget<Text>(find.byKey(const Key('bytecode.text'))).textSpan! as TextSpan;
        final spans = {for (final s in root.children!.cast<TextSpan>()) s.text: s.style?.color};
        expect(spans['invokespecial'], code.keyword);
        expect(spans['#1'], code.number);
        expect(spans['// Method java/lang/Object."<init>":()V'], code.comment);
        await tester.expectOverlayPortalsOwnSemanticsNodes();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('runs javap for exactly this entry and shows progress meanwhile', (tester) async {
    repo.release = Completer<void>();
    await pump(tester, settle: false);
    await tester.pump();
    expect(find.byKey(const Key('bytecode.loading')), findsOneWidget);
    expect(find.text('Running javap…'), findsOneWidget);
    repo.release!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bytecode.text')), findsOneWidget);
    expect(repo.calls, ['abc:com/acme/Invoice.class:']);
  });

  testWidgets('a javap failure is shown with a retry', (tester) async {
    repo.failure = const DisassemblerFailed(className: 'com/acme/Invoice.class');
    await pump(tester);
    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.text('javap could not disassemble com/acme/Invoice.class.'), findsOneWidget);

    repo.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bytecode.text')), findsOneWidget);
  });
}
