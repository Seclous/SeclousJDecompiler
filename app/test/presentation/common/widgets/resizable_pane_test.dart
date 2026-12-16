import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/layout/data/pane_layout_repo_impl.dart';
import 'package:seclous_jdecompiler/core/layout/state/pane_layout_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/resizable_pane.dart';

import '../../../helpers/pump_app.dart';

void main() {
  Widget layout(PaneSide side) => Scaffold(
    body: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (side == PaneSide.right) const Expanded(child: SizedBox()),
        ResizablePane(
          id: 'test',
          side: side,
          defaultWidth: 200,
          minWidth: 100,
          maxWidth: 400,
          child: const ColoredBox(color: Colors.red),
        ),
        if (side == PaneSide.left) const Expanded(child: SizedBox()),
      ],
    ),
  );

  double paneWidth(WidgetTester tester) => tester.getSize(find.byKey(const Key('pane.test'))).width;
  final handle = find.byKey(const Key('pane.test.handle'));

  Map<String, double>? saved(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(handle)).read(paneLayoutProvider).value;

  testWidgets('left pane: dragging right grows it, the width is saved, clamped to min/max', (tester) async {
    await tester.pumpScreen(layout(PaneSide.left), overrides: await defaultTestOverrides());
    expect(paneWidth(tester), 200);

    await tester.drag(handle, const Offset(60, 0), touchSlopX: 0);
    await tester.pumpAndSettle();
    expect(paneWidth(tester), 260);
    expect(saved(tester), {'test': 260.0});

    await tester.drag(handle, const Offset(1000, 0), touchSlopX: 0);
    await tester.pumpAndSettle();
    expect(paneWidth(tester), 400);

    await tester.drag(handle, const Offset(-1000, 0), touchSlopX: 0);
    await tester.pumpAndSettle();
    expect(paneWidth(tester), 100);
  });

  testWidgets('right pane: dragging left grows it', (tester) async {
    await tester.pumpScreen(layout(PaneSide.right), overrides: await defaultTestOverrides());

    await tester.drag(handle, const Offset(-50, 0), touchSlopX: 0);
    await tester.pumpAndSettle();
    expect(paneWidth(tester), 250);

    // Arrow keys move the divider in screen direction: → shrinks a right pane.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(paneWidth(tester), 250 - ResizablePane.keyboardStep);
  });

  testWidgets('uses the saved width (clamped) and double-click resets to the default', (tester) async {
    await tester.pumpScreen(
      layout(PaneSide.left),
      overrides: await defaultTestOverrides({PaneLayoutRepoImpl.widthsKey: '{"test": 900}'}),
    );
    expect(paneWidth(tester), 400);
    expect(saved(tester), {'test': 900.0}, reason: 'clamping for display must not overwrite the saved width');

    await tester.tap(handle);
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(paneWidth(tester), 200);
    expect(saved(tester), isEmpty);
  });

  testWidgets('arrow keys resize the focused handle, Home resets', (tester) async {
    await tester.pumpScreen(layout(PaneSide.left), overrides: await defaultTestOverrides());
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(paneWidth(tester), 200 + ResizablePane.keyboardStep);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(paneWidth(tester), 200 - ResizablePane.keyboardStep);

    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(paneWidth(tester), 200);
  });

  testWidgets('bottom pane: dragging up grows its height, ↑/↓ resize the focused handle', (tester) async {
    await tester.pumpScreen(
      const Scaffold(
        body: Column(
          children: [
            Expanded(child: SizedBox()),
            ResizablePane(
              id: 'test',
              side: PaneSide.bottom,
              defaultWidth: 200,
              minWidth: 100,
              maxWidth: 400,
              child: ColoredBox(color: Colors.red),
            ),
          ],
        ),
      ),
      overrides: await defaultTestOverrides(),
    );
    double height() => tester.getSize(find.byKey(const Key('pane.test'))).height;
    expect(height(), 200);

    await tester.drag(handle, const Offset(0, -60), touchSlopY: 0);
    await tester.pumpAndSettle();
    expect(height(), 260);
    expect(saved(tester), {'test': 260.0});

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(height(), 260 - ResizablePane.keyboardStep);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(height(), 260 + ResizablePane.keyboardStep);
  });
}
