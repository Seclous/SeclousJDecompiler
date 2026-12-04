import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';

import '../../../helpers/overlay_semantics.dart';
import '../../../helpers/pump_app.dart';

final _text = [for (var i = 1; i <= 120; i++) 'int line$i = $i;'].join('\n');

void main() {
  Future<void> pump(WidgetTester tester, {GoToLineCallback? onGoToLine, Locale locale = const Locale('en')}) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(
      Scaffold(
        body: HighlightedCodeView(
          text: _text,
          tokens: const [],
          textKey: const Key('code'),
          scrollKey: const Key('scroll'),
          onGoToLine: onGoToLine,
        ),
      ),
      overrides: await defaultTestOverrides(),
      locale: locale,
    );
    // The code takes focus on click, so its shortcuts reach it.
    await tester.tapAt(tester.getTopLeft(find.byKey(const Key('code'))) + const Offset(20, 10));
    await tester.pumpAndSettle();
  }

  Future<void> ctrlG(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  double scrollOffset(WidgetTester tester) =>
      tester.widget<SingleChildScrollView>(find.byKey(const Key('scroll'))).controller!.offset;

  for (final locale in const [Locale('en'), Locale('de')]) {
    testWidgets('Ctrl+G opens the bar; Enter jumps to the line and flashes it (${locale.languageCode})', (
      tester,
    ) async {
      await pump(tester, locale: locale);
      expect(find.byKey(const Key('codeView.goToLine')), findsNothing);
      await ctrlG(tester);
      expect(find.byKey(const Key('codeView.goToLine')), findsOneWidget);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      await tester.enterText(find.byKey(const Key('codeView.goToLine.field')), '100');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.byKey(const Key('codeView.goToLine')), findsNothing);
      expect(find.byKey(const Key('codeView.reveal')), findsOneWidget);
      expect(scrollOffset(tester), greaterThan(0));
      await tester.pump(HighlightedCodeView.revealDuration);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('codeView.reveal')), findsNothing);
    });
  }

  testWidgets('an empty field is invalid; digits only; Escape and the close button close the bar', (tester) async {
    await pump(tester);
    await ctrlG(tester);
    await tester.tap(find.byKey(const Key('codeView.goToLine.go')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('codeView.goToLine.error'))).data, 'Enter a line number');
    expect(find.byKey(const Key('codeView.goToLine')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('codeView.goToLine.field')), 'a1b2');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const Key('codeView.goToLine.field'))).controller!.text, '12');
    expect(tester.widget<Text>(find.byKey(const Key('codeView.goToLine.error'))).data, '');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('codeView.goToLine')), findsNothing);

    await ctrlG(tester);
    await tester.tap(find.byKey(const Key('codeView.goToLine.close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('codeView.goToLine')), findsNothing);
  });

  testWidgets('with a callback the jump is reported (line clamped, from = the visible line)', (tester) async {
    final jumps = <(CodeRange?, CodeRange)>[];
    await pump(tester, onGoToLine: (from, to) => jumps.add((from, to)));
    await ctrlG(tester);
    await tester.enterText(find.byKey(const Key('codeView.goToLine.field')), '9999');
    await tester.tap(find.byKey(const Key('codeView.goToLine.go')));
    await tester.pumpAndSettle();

    final (from, to) = jumps.single;
    expect(_text.substring(to.start, to.end), 'int line120 = 120;');
    expect(from, isNotNull);
    expect(_text.substring(from!.start, from.end), startsWith('int line'));
    // Revealing is up to the caller.
    expect(find.byKey(const Key('codeView.reveal')), findsNothing);
    expect(scrollOffset(tester), 0);
  });

  test('lineRange / lineRangeAt cover a whole line without its break', () {
    const text = 'a\r\nbb\nccc';
    expect(HighlightedCodeView.lineRange(text, 1), (start: 0, end: 1));
    expect(HighlightedCodeView.lineRange(text, 2), (start: 3, end: 5));
    expect(HighlightedCodeView.lineRange(text, 3), (start: 6, end: 9));
    expect(HighlightedCodeView.lineRange(text, 99), (start: 6, end: 9));
    expect(HighlightedCodeView.lineRangeAt(text, 4), (start: 3, end: 5));
    expect(HighlightedCodeView.lineRangeAt(text, 0), (start: 0, end: 1));
    expect(HighlightedCodeView.lineRangeAt(text, 100), (start: 6, end: 9));
  });
}
