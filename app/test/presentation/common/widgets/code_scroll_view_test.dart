import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/code_scroll_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/hex_view.dart';

import '../../../helpers/pump_app.dart';

void main() {
  final lines = [for (var i = 0; i < 200; i++) i == 50 ? 'x' * 400 : 'line $i'];

  Widget view() => Scaffold(
    body: Builder(
      builder: (context) {
        final style = Theme.of(context).extension<CodeTheme>()!.textStyle;
        return CodeScrollView(
          horizontalKey: const Key('h'),
          contentWidth: CodeScrollView.linesWidth(context, lines, style),
          builder: (context, vertical) => ListView.builder(
            key: const Key('v'),
            controller: vertical,
            itemCount: lines.length,
            itemBuilder: (context, i) => Text(lines[i], style: style, softWrap: false),
          ),
        );
      },
    ),
  );

  ScrollController controllerOf(WidgetTester tester, String key) =>
      tester.widget<ScrollView>(find.byKey(Key(key))).controller!;
  ScrollController horizontalOf(WidgetTester tester, String key) =>
      tester.widget<SingleChildScrollView>(find.byKey(Key(key))).controller!;

  testWidgets('long lines scroll horizontally (Shift + wheel), the wheel scrolls vertically', (tester) async {
    await tester.pumpScreen(view());
    final horizontal = horizontalOf(tester, 'h');
    final vertical = controllerOf(tester, 'v');
    expect(horizontal.position.maxScrollExtent, greaterThan(1000));
    expect(find.byType(Scrollbar), findsNWidgets(2));

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(tester.getCenter(find.byKey(const Key('h')))));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 300)));
    await tester.pumpAndSettle();
    expect(vertical.offset, 300);
    expect(horizontal.offset, 0);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 200)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(horizontal.offset, 200);
    expect(vertical.offset, 300);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('the widest line is measured, so it never wraps', (tester) async {
    await tester.pumpScreen(view());
    controllerOf(tester, 'v').jumpTo(800);
    await tester.pump();
    expect(tester.getSize(find.text('x' * 400)).height, tester.getSize(find.text('line 51')).height);
  });

  testWidgets('short content does not scroll horizontally', (tester) async {
    // The test font draws square glyphs: a hex line is ~1000 px wide here.
    tester.view.physicalSize = const Size(1600, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(Scaffold(body: HexView(bytes: Uint8List(64))));
    expect(horizontalOf(tester, 'hexView.hscroll').position.maxScrollExtent, 0);
  });

  testWidgets('the hex view scrolls horizontally in a narrow window', (tester) async {
    tester.view.physicalSize = const Size(300, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(Scaffold(body: HexView(bytes: Uint8List(4096))));
    expect(horizontalOf(tester, 'hexView.hscroll').position.maxScrollExtent, greaterThan(100));
    expect(tester.takeException(), isNull);
  });
}
