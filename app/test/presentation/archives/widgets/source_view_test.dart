import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/source_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/usages_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/app_localizations_delegates.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';

import '../../../helpers/fake_decompilation_repo.dart';
import '../../../helpers/fake_path_picker.dart';
import '../../../helpers/fake_xref_repo.dart';
import '../../../helpers/overlay_semantics.dart';
import '../../../helpers/pump_app.dart';

const _entry = ArchiveEntryEntity(index: 1, name: 'com/acme/Invoice.class', size: 100, compressedSize: 80);
const _nested = ArchiveEntryEntity(index: 2, name: r'com/acme/Invoice$Line.class', size: 50, compressedSize: 40);

void main() {
  late FakeDecompilationRepo repo;

  setUp(() => repo = FakeDecompilationRepo());

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    ArchiveEntryEntity entry = _entry,
    FakePathPicker? picker,
    ThemeMode themeMode = ThemeMode.light,
    Locale locale = const Locale('en'),
    bool settle = true,
    OpenClassCallback? onOpenClass,
    ValueChanged<MemberReferenceEntity>? onOpenMemberUsages,
    FakeXrefRepo? xref,
    SourceReveal? reveal,
  }) async {
    final widget = Scaffold(
      body: SourceView(
        sha256: 'abc',
        entry: entry,
        onOpenClass: onOpenClass,
        onOpenMemberUsages: onOpenMemberUsages,
        reveal: reveal,
      ),
    );
    final overrides = [
      ...await defaultTestOverrides(const {}, null, repo, xref),
      pathPickerProvider.overrideWithValue(picker ?? FakePathPicker()),
    ];
    if (settle) {
      await tester.pumpScreen(
        widget,
        overrides: overrides,
        themeMode: themeMode,
        locale: locale,
        routes: {Routes.settings: (_) => const Scaffold(body: Text('settings-route'))},
      );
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
    return ProviderScope.containerOf(tester.element(find.byType(SourceView)));
  }

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('renders in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        await pump(tester, themeMode: themeMode, locale: locale);
        expect(find.byKey(const Key('source.text')), findsOneWidget);
        expect(find.byKey(const Key('source.engine')), findsOneWidget);
        await tester.expectOverlayPortalsOwnSemanticsNodes();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('shows a progress indicator while decompiling', (tester) async {
    repo.classRelease = Completer<void>();
    await pump(tester, settle: false);
    await tester.pump();
    expect(find.byKey(const Key('source.loading')), findsOneWidget);
    repo.classRelease!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('source.text')), findsOneWidget);
  });

  testWidgets('Vineflower output; a nested class names its top-level class', (tester) async {
    await pump(tester, entry: _nested);
    expect(find.textContaining('public class Invoice'), findsOneWidget);
    expect(find.text('Decompiled with Vineflower · Shown as part of com.acme.Invoice'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_outlined), findsNothing);
  });

  testWidgets('mouse-wheel scrolling a long source works on desktop (Scrollbar has its own controller)', (
    tester,
  ) async {
    repo.source = DecompiledSourceEntity(
      entryName: _entry.name,
      engine: DecompilerEngine.vineflower,
      source: [for (var i = 0; i < 400; i++) '    int field$i;'].join('\n'),
      decompiledAt: DateTime.utc(2026, 12, 3),
    );
    await pump(tester);

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    final center = tester.getCenter(find.byKey(const Key('source.scroll')));
    await tester.sendEventToBinding(pointer.hover(center));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 400)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.widget<SingleChildScrollView>(find.byKey(const Key('source.scroll'))).controller!.offset, 400);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('long source lines scroll horizontally instead of wrapping', (tester) async {
    final longLine = '    String s = "${'a' * 300}";';
    repo.source = DecompiledSourceEntity(
      entryName: _entry.name,
      engine: DecompilerEngine.vineflower,
      source: 'class Invoice {\n$longLine\n}',
      decompiledAt: DateTime.utc(2026, 12, 3),
    );
    await pump(tester);

    final horizontal = tester.widget<SingleChildScrollView>(find.byKey(const Key('source.hscroll'))).controller!;
    expect(horizontal.position.maxScrollExtent, greaterThan(500));
    // Three lines, none wrapped (wrapping the 300-char line in 800 px would add several lines).
    expect(tester.getSize(find.byKey(const Key('source.text'))).height, lessThan(80));
  });

  testWidgets('CFR fallback is marked with a warning; retry forces a new run', (tester) async {
    repo.source = FakeDecompilationRepo.cfrSource;
    await pump(tester);
    expect(find.text('Decompiled with CFR (Vineflower failed)'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);

    repo.source = FakeDecompilationRepo.vineflowerSource;
    await tester.tap(find.byKey(const Key('source.retry')));
    await tester.pumpAndSettle();
    expect(find.text('Decompiled with Vineflower'), findsOneWidget);
    expect(repo.calls.last, endsWith(':force'));
  });

  testWidgets('both engines failed: placeholder with details and retry', (tester) async {
    repo.source = FakeDecompilationRepo.failedSource;
    await pump(tester);
    expect(find.byKey(const Key('source.failed')), findsOneWidget);
    expect(find.text('This class could not be decompiled'), findsOneWidget);

    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('Vineflower: boom\nCFR: bang'), findsOneWidget);

    repo.source = FakeDecompilationRepo.vineflowerSource;
    await tester.tap(find.byKey(const Key('source.retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('source.text')), findsOneWidget);
  });

  for (final failure in const <AppException>[
    JavaNotFound(),
    JavaTooOld(foundVersion: 11, requiredVersion: 17),
    DecompilerUnavailable(),
  ]) {
    testWidgets('${failure.runtimeType} offers to choose a Java home', (tester) async {
      repo.failure = failure;
      final container = await pump(tester, picker: FakePathPicker(directories: ['/opt/jdk-21']));
      expect(find.byKey(const Key('source.needsJava')), findsOneWidget);

      repo.failure = null;
      await tester.tap(find.byKey(const Key('source.chooseJava')));
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).value?.javaPath, '/opt/jdk-21');
      // The new Java path re-runs the decompilation.
      expect(find.byKey(const Key('source.text')), findsOneWidget);
      expect(repo.calls.last, contains(':/opt/jdk-21:'));
    });
  }

  testWidgets('the Java prompt opens the settings and can retry', (tester) async {
    repo.failure = const JavaNotFound();
    await pump(tester);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repo.calls.where((c) => c.endsWith(':force')), hasLength(1));

    await tester.tap(find.byKey(const Key('source.openSettings')));
    await tester.pumpAndSettle();
    expect(find.text('settings-route'), findsOneWidget);
  });

  testWidgets('other errors are shown with a retry', (tester) async {
    repo.failure = const ArchiveChanged(archivePath: '/data/app.jar');
    await pump(tester);
    expect(find.byKey(const Key('source.needsJava')), findsNothing);
    expect(find.byType(AppErrorView), findsOneWidget);
  });

  group('code viewer (F5)', () {
    /// The text spans of the source (one per highlighted piece).
    List<TextSpan> spans(WidgetTester tester) {
      final root = tester.widget<Text>(find.byKey(const Key('source.text'))).textSpan! as TextSpan;
      return [for (final s in root.children!) s as TextSpan];
    }

    TextSpan spanOf(WidgetTester tester, String text) => spans(tester).firstWhere((s) => s.text == text);

    DecompiledSourceEntity sourceOf(String text) => DecompiledSourceEntity(
      entryName: _entry.name,
      engine: DecompilerEngine.vineflower,
      source: text,
      decompiledAt: DateTime.utc(2026, 12, 3),
    );

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('keywords, types, strings, numbers and comments are colored (${themeMode.name})', (tester) async {
        repo.source = sourceOf('// c\npublic class Invoice { String s = "x"; int n = 42; @Deprecated void m() {} }');
        await pump(tester, themeMode: themeMode);
        final code = Theme.of(tester.element(find.byKey(const Key('source.text')))).extension<CodeTheme>()!;
        expect(spanOf(tester, '// c').style!.color, code.comment);
        expect(spanOf(tester, 'public').style!.color, code.keyword);
        expect(spanOf(tester, 'Invoice').style!.color, code.typeName);
        expect(spanOf(tester, '"x"').style!.color, code.string);
        expect(spanOf(tester, '42').style!.color, code.number);
        expect(spanOf(tester, '@Deprecated').style!.color, code.annotation);
        expect(spanOf(tester, ' s = ').style?.color, isNull);
        // Line numbers in the gutter, one per line.
        expect(find.text('1\n2'), findsOneWidget);
      });
    }

    testWidgets('type names the index resolves open their class; others stay plain', (tester) async {
      repo.source = sourceOf(
        'package com.acme;\n\nimport com.acme.core.Entity;\n\npublic class Invoice extends Entity {\n'
        '    Strings missing;\n}\n',
      );
      final opened = <(String, String, String)>[];
      final xref = FakeXrefRepo(indexedArchives: {'abc'});
      await pump(tester, xref: xref, onOpenClass: (sha256, path, entry) => opened.add((sha256, path, entry)));

      final links = spans(tester).where((s) => s.recognizer != null && s.style?.decorationStyle == null).toList();
      // `Entity` in the import and in `extends`; `Strings` is not imported (another package).
      expect(links.map((s) => s.text), ['Entity', 'Entity']);
      expect(links.first.style!.decoration, TextDecoration.underline);
      (links.last.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
      expect(opened, [('core', '/data/app.ear!/lib/core.jar', 'com/acme/core/Entity.class')]);
      expect(xref.calls, contains('uses abc com/acme/Invoice.class +nested'));
      expect(find.byKey(const Key('source.linksNeedIndex')), findsNothing);
    });

    testWidgets('without the index the header says how to get type links', (tester) async {
      await pump(tester, onOpenClass: (_, _, _) {});
      expect(find.byKey(const Key('source.linksNeedIndex')), findsOneWidget);
      expect(spans(tester).where((s) => s.recognizer != null), isEmpty);
      await tester.expectOverlayPortalsOwnSemanticsNodes();
    });

    testWidgets('without an open callback nothing is linked and no hint is shown', (tester) async {
      repo.source = sourceOf('package com.acme;\nimport com.acme.core.Entity;\nclass Invoice extends Entity {}');
      await pump(tester, xref: FakeXrefRepo(indexedArchives: {'abc'}));
      expect(find.byKey(const Key('source.linksNeedIndex')), findsNothing);
      expect(spans(tester).where((s) => s.recognizer != null), isEmpty);
    });

    MemberReferenceEntity plus(String owner, String sha) => MemberReferenceEntity(
      ownerClass: owner,
      kind: XrefMemberKind.method,
      name: 'plus',
      descriptor: '(I)I',
      archiveSha256: sha,
      archivePath: '/data/$sha.jar',
      entryName: '$owner.class',
    );

    testWidgets('a referenced method opens its usages; member links keep their color, dotted underline', (
      tester,
    ) async {
      repo.source = sourceOf('package com.acme;\nclass Invoice {\n  int total(Money a) { return a.plus(1); }\n}');
      final opened = <MemberReferenceEntity>[];
      final xref = FakeXrefRepo(indexedArchives: {'abc'})..memberReferenceList = [plus('com/acme/Money', 'model')];
      await pump(tester, xref: xref, onOpenMemberUsages: opened.add);

      final link = spans(tester).singleWhere((s) => s.text == 'plus');
      expect(link.style!.decorationStyle, TextDecorationStyle.dotted);
      expect(link.style!.color, isNull);
      (link.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
      expect(opened.single.ownerClass, 'com/acme/Money');
      expect(xref.calls, contains('memberReferences abc com/acme/Invoice.class'));
    });

    testWidgets('a name with several candidates offers a menu', (tester) async {
      repo.source = sourceOf('package com.acme;\nclass Invoice {\n  void m(X x) { x.plus(1); }\n}');
      final opened = <MemberReferenceEntity>[];
      final xref = FakeXrefRepo(indexedArchives: {'abc'})
        ..memberReferenceList = [plus('com/acme/Money', 'model'), plus('com/acme/Rate', 'model')];
      await pump(tester, xref: xref, onOpenMemberUsages: opened.add);

      final link = spans(tester).singleWhere((s) => s.text == 'plus');
      (link.recognizer! as TapGestureRecognizer).onTapUp!(
        TapUpDetails(kind: PointerDeviceKind.mouse, globalPosition: const Offset(200, 100)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Show usages of'), findsOneWidget);
      expect(find.text('Money.plus(int)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('source.memberMenu.1')));
      await tester.pumpAndSettle();
      expect(opened.single.ownerClass, 'com/acme/Rate');
    });

    testWidgets('a reveal scrolls to the first use of its target and flashes that line', (tester) async {
      final lines = [
        'package com.acme;',
        'class Invoice {',
        for (var i = 0; i < 200; i++) '  int f$i;',
        '  int total(Money a) { return a.plus(1); }',
        for (var i = 0; i < 200; i++) '  int g$i;',
        '}',
      ];
      repo.source = sourceOf(lines.join('\n'));
      final xref = FakeXrefRepo(indexedArchives: {'abc'})..memberReferenceList = [plus('com/acme/Money', 'model')];
      final reveal = SourceReveal(
        const XrefTarget.ofMember('com/acme/Money', kind: XrefMemberKind.method, name: 'plus', descriptor: '(I)I'),
      );
      await pump(tester, xref: xref, reveal: reveal, settle: false);
      for (var i = 0; i < 20 && find.byKey(const Key('codeView.reveal')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      final highlight = find.byKey(const Key('codeView.reveal'));
      expect(highlight, findsOneWidget);
      expect(tester.widget<FadeTransition>(highlight).opacity.value, 1);
      // Line 203 is on screen, about a third from the top.
      final scroll = find.byKey(const Key('source.scroll'));
      expect(tester.widget<SingleChildScrollView>(scroll).controller!.offset, greaterThan(1000));
      final viewport = tester.getRect(scroll);
      final line = tester.getRect(highlight);
      expect(line.top, greaterThan(viewport.top));
      expect(line.bottom, lessThan(viewport.top + viewport.height / 2));

      // Fades out after about a second and a half; rebuilding with the same reveal does not flash again.
      await tester.pump(const Duration(milliseconds: 1000));
      expect(tester.widget<FadeTransition>(highlight).opacity.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('codeView.reveal')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a reveal without a use in the source just shows the source', (tester) async {
      repo.source = sourceOf('package com.acme;\nclass Invoice {}\n');
      final reveal = SourceReveal(const XrefTarget.ofClass('com/acme/Missing'));
      await pump(
        tester,
        xref: FakeXrefRepo(indexedArchives: {'abc'}),
        reveal: reveal,
      );
      expect(find.byKey(const Key('source.text')), findsOneWidget);
      expect(find.byKey(const Key('codeView.reveal')), findsNothing);
    });
  });
}
