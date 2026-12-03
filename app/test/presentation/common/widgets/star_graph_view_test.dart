import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/layout/domain/dependency_view_mode.dart';
import 'package:seclous_jdecompiler/core/layout/state/dependency_view_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/star_graph_view.dart';

import '../../../helpers/overlay_semantics.dart';
import '../../../helpers/pump_app.dart';

void main() {
  final tapped = <String>[];
  setUp(tapped.clear);

  GraphNode node(String id, {int weight = 1}) => GraphNode(
    key: Key(id),
    label: id,
    detail: 'detail',
    tooltip: 'tip $id',
    weight: weight,
    onTap: () => tapped.add(id),
  );

  Widget graph({int incoming = 2, int outgoing = 2, bool withOutgoing = true, int maxPerSide = 40}) => Scaffold(
    body: StarGraphView(
      id: 'g',
      focus: const GraphNode(key: Key('focus'), label: 'Focus'),
      incomingTitle: 'In',
      incoming: [for (var i = 0; i < incoming; i++) node('in$i', weight: i * 100)],
      outgoingTitle: withOutgoing ? 'Out' : null,
      outgoing: [for (var i = 0; i < outgoing; i++) node('out$i')],
      maxPerSide: maxPerSide,
      moreLabel: (n) => '+$n more',
      onMore: () => tapped.add('more'),
    ),
  );

  Future<void> pump(WidgetTester tester, Widget child, {Size size = const Size(1000, 600)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(child, overrides: await defaultTestOverrides());
  }

  testWidgets('users left of the focus, used nodes right of it; tapping a node calls it', (tester) async {
    await pump(tester, graph());
    final focus = tester.getRect(find.byKey(const Key('focus')));
    expect(tester.getRect(find.byKey(const Key('in0'))).right, lessThan(focus.left));
    expect(tester.getRect(find.byKey(const Key('out1'))).left, greaterThan(focus.right));
    expect(find.text('In'), findsOneWidget);
    expect(find.text('Out'), findsOneWidget);

    await tester.tap(find.byKey(const Key('out1')));
    expect(tapped, ['out1']);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
  });

  testWidgets('without an outgoing side the focus sits on the right', (tester) async {
    await pump(tester, graph(outgoing: 0, withOutgoing: false));
    expect(find.text('Out'), findsNothing);
    expect(tester.getRect(find.byKey(const Key('focus'))).right, greaterThan(900));
  });

  testWidgets('a side over the limit ends in a "+N more" node; the graph scrolls', (tester) async {
    await pump(tester, graph(incoming: 30, maxPerSide: 10));
    expect(find.byKey(const Key('in8')), findsOneWidget);
    expect(find.byKey(const Key('in9')), findsNothing);
    final more = find.byKey(const Key('g.more.incoming'));
    expect(find.text('+21 more'), findsOneWidget);
    expect(find.byKey(const Key('g.more.outgoing')), findsNothing);

    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    expect(tapped, ['more']);
  });

  testWidgets('hovering a node highlights it; narrow and empty graphs lay out', (tester) async {
    await pump(tester, graph());
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byKey(const Key('in1'))));
    await tester.pump();
    final shape = tester.widget<Material>(find.byKey(const Key('in1'))).shape! as RoundedRectangleBorder;
    expect(shape.side.width, 2);
    await mouse.moveTo(Offset.zero);
    await tester.pump();

    await pump(tester, graph(incoming: 0, outgoing: 0), size: const Size(300, 200));
    expect(find.byKey(const Key('focus')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the switch selects the shared mode; graph is the default', (tester) async {
    await pump(tester, const Scaffold(body: Center(child: DependencyViewSwitch())));
    final container = ProviderScope.containerOf(tester.element(find.byType(DependencyViewSwitch)));
    expect(container.read(dependencyViewModeProvider), DependencyViewMode.graph);

    await tester.tap(find.byKey(const Key('dependencyView.list')));
    await tester.pumpAndSettle();
    expect(container.read(dependencyViewModeProvider), DependencyViewMode.list);

    await tester.tap(find.byKey(const Key('dependencyView.graph')));
    await tester.pumpAndSettle();
    expect(container.read(dependencyViewModeProvider), DependencyViewMode.graph);
  });
}
