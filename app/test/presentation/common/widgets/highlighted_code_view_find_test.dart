import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';

import '../../../helpers/overlay_semantics.dart';
import '../../../helpers/pump_app.dart';

final _text = [for (var i = 1; i <= 80; i++) i == 70 ? 'String needle = "late";' : 'int line$i = $i; // needle']
    .join('\n');

void main() {
  Future<void> pump(WidgetTester tester, {CodeFind? find, Locale locale = const Locale('en')}) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(
      Scaffold(
        body: HighlightedCodeView(text: _text, tokens: const [], textKey: const Key('code'), find: find),
      ),
      overrides: await defaultTestOverrides(),
      locale: locale,
    );
  }

  String count(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('codeView.find.count'))).data!;

  Future<void> ctrlF(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  for (final locale in const [Locale('en'), Locale('de')]) {
    testWidgets('Ctrl+F opens the find bar; matches can be stepped through (${locale.languageCode})', (tester) async {
      await pump(tester, locale: locale);
      expect(find.byKey(const Key('codeView.find')), findsNothing);
      await tester.tapAt(tester.getTopLeft(find.byKey(const Key('code'))) + const Offset(20, 10));
      await tester.pumpAndSettle();
      await ctrlF(tester);
      expect(find.byKey(const Key('codeView.find')), findsOneWidget);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      await tester.enterText(find.byKey(const Key('codeView.find.field')), 'needle');
      await tester.pumpAndSettle();
      expect(count(tester), contains('80'));
      expect(find.byKey(const Key('codeView.find.current')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(count(tester), startsWith('2'));
      await tester.tap(find.byKey(const Key('codeView.find.previous')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('codeView.find.previous')));
      await tester.pumpAndSettle();
      expect(count(tester), startsWith('80'));
      await tester.tap(find.byKey(const Key('codeView.find.next')));
      await tester.pumpAndSettle();
      expect(count(tester), startsWith('1'));
      await tester.sendKeyEvent(LogicalKeyboardKey.f3);
      await tester.pumpAndSettle();
      expect(count(tester), startsWith('2'));

      // Whole words, match case, regex.
      await tester.enterText(find.byKey(const Key('codeView.find.field')), 'Line');
      await tester.pumpAndSettle();
      expect(count(tester), contains('79'));
      await tester.tap(find.byKey(const Key('codeView.find.case')));
      await tester.pumpAndSettle();
      expect(count(tester), isNot(contains('79')));
      await tester.tap(find.byKey(const Key('codeView.find.case')));
      await tester.tap(find.byKey(const Key('codeView.find.words')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('codeView.find.current')), findsNothing);
      await tester.tap(find.byKey(const Key('codeView.find.regex')));
      await tester.enterText(find.byKey(const Key('codeView.find.field')), '(');
      await tester.pumpAndSettle();
      expect(count(tester), isNotEmpty);

      await tester.tap(find.byKey(const Key('codeView.find.close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('codeView.find')), findsNothing);
    });
  }

  testWidgets('Escape closes the find bar', (tester) async {
    await pump(tester);
    await tester.tapAt(tester.getTopLeft(find.byKey(const Key('code'))) + const Offset(20, 10));
    await ctrlF(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('codeView.find')), findsNothing);
  });

  testWidgets('an external find opens the bar at the first match from its line', (tester) async {
    await pump(tester, find: CodeFind(query: const TextQuery('late'), line: 60));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('codeView.find')), findsOneWidget);
    expect(count(tester), startsWith('1'));
    expect(find.byKey(const Key('codeView.find.current')), findsOneWidget);
  });

  testWidgets('an external find with a line only reveals the line', (tester) async {
    await pump(tester, find: CodeFind(line: 75));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('codeView.find')), findsNothing);
    expect(HighlightedCodeView.lineStart(_text, 2), _text.indexOf('int line2'));
  });
}
