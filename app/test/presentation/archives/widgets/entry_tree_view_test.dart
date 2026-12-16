import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/entry_tree_view.dart';

import '../../../helpers/overlay_semantics.dart';
import '../../../helpers/pump_app.dart';

/// Switches between reveal requests like the archive detail does.
final class _Host extends StatefulWidget {
  final EntryTree tree;

  const _Host(this.tree);

  @override
  State<_Host> createState() => _HostState();
}

final class _HostState extends State<_Host> {
  EntryTreeReveal? reveal;

  void show(String key) => setState(() => reveal = EntryTreeReveal(key));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SizedBox(
      height: 400,
      child: EntryTreeView(keyPrefix: 'tree', tree: widget.tree, onOpen: (_) {}, reveal: reveal, expandButtons: true),
    ),
  );
}

void main() {
  // 60 packages with 3 classes each: far more rows than fit into 400 px.
  var index = 0;
  final tree = EntryTree.classes([
    for (var p = 0; p < 60; p++)
      for (var c = 0; c < 3; c++)
        ArchiveEntryEntity(index: index++, name: 'pkg/p${'$p'.padLeft(2, '0')}/C$c.class', size: 10),
  ], nested: true);

  Future<_HostState> pump(WidgetTester tester) async {
    await tester.pumpScreen(_Host(tree), overrides: await defaultTestOverrides());
    return tester.state<_HostState>(find.byType(_Host));
  }

  test('packageKey matches the keys of EntryTree.classes', () {
    expect(tree.roots.single.key, EntryTree.packageKey('pkg'));
    expect(tree.roots.single.children.first.key, EntryTree.packageKey('pkg.p00'));
    expect(EntryTree.packageKey('a.b', release: 11), 'p:11:a.b');
  });

  testWidgets('a reveal request expands, scrolls to and highlights the package', (tester) async {
    final host = await pump(tester);
    expect(find.byKey(const Key('tree.p::pkg.p50')), findsNothing); // off screen

    await tester.enterText(find.byKey(const Key('tree.filter')), 'p01');
    await tester.pumpAndSettle();

    host.show(EntryTree.packageKey('pkg.p50'));
    await tester.pumpAndSettle();
    // Filter cleared, package scrolled to the top of the list and expanded.
    expect(find.text('p01'), findsNothing);
    final list = tester.getTopLeft(find.byKey(const Key('tree.list'))).dy;
    expect(tester.getTopLeft(find.byKey(const Key('tree.p::pkg.p50'))).dy, list);
    expect(find.byKey(const Key('tree.e:${50 * 3 + 2}')), findsOneWidget);

    // Collapsing and asking for the same package again reveals it again (identity, not key).
    await tester.tap(find.byKey(const Key('tree.p::pkg.p50')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.e:${50 * 3}')), findsNothing);
    host.show(EntryTree.packageKey('pkg.p50'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.e:${50 * 3}')), findsOneWidget);

    // The last package can't scroll to the top: the list stops at its end.
    host.show(EntryTree.packageKey('pkg.p59'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.p::pkg.p59')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('locate', () {
    ArchiveEntryEntity entryAt(int i) => tree.roots.single.children[i ~/ 3].children[i % 3].entry!;

    Future<void> pumpLocate(WidgetTester tester, {ArchiveEntryEntity? selected, String? tooltip = 'Locate'}) async {
      await tester.pumpScreen(
        Scaffold(
          body: SizedBox(
            height: 400,
            child: EntryTreeView(
              keyPrefix: 'tree',
              tree: tree,
              onOpen: (_) {},
              selected: selected,
              locateTooltip: tooltip,
            ),
          ),
        ),
        overrides: await defaultTestOverrides(),
      );
    }

    testWidgets('expands the package, scrolls to the class and flashes it', (tester) async {
      await pumpLocate(tester, selected: entryAt(50 * 3 + 1));
      await tester.enterText(find.byKey(const Key('tree.filter')), 'p01');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('tree.locate')));
      await tester.pump();
      await tester.pump();
      expect(find.text('p01'), findsNothing); // filter cleared
      final row = find.byKey(const Key('tree.e:${50 * 3 + 1}'));
      expect(row, findsOneWidget);
      final list = tester.getRect(find.byKey(const Key('tree.list')));
      expect(list.contains(tester.getRect(row).topLeft) && list.contains(tester.getRect(row).bottomLeft), isTrue);
      final flash = find.descendant(of: row, matching: find.byKey(const Key('tree.flash')));
      expect(flash, findsOneWidget);
      expect(tester.widget<FadeTransition>(flash).opacity.value, 1.0);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      // The flash fades out and disappears.
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tree.flash')), findsNothing);
      expect(row, findsOneWidget);
    });

    testWidgets('a visible class does not scroll the list', (tester) async {
      await pumpLocate(tester, selected: entryAt(1));
      await tester.tap(find.byKey(const Key('tree.locate')));
      await tester.pump();
      await tester.pump();
      final list = tester.getTopLeft(find.byKey(const Key('tree.list'))).dy;
      expect(tester.getTopLeft(find.byKey(const Key('tree.p::pkg'))).dy, list);
      expect(find.byKey(const Key('tree.flash')), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('disabled without a selection, hidden without a tooltip', (tester) async {
      await pumpLocate(tester);
      expect(tester.widget<IconButton>(find.byKey(const Key('tree.locate'))).onPressed, isNull);
      await pumpLocate(tester, tooltip: null, selected: entryAt(0));
      expect(find.byKey(const Key('tree.locate')), findsNothing);
    });
  });

  testWidgets('packages nest and expand / collapse one level at a time, or all at once', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('tree.p::pkg.p00')), findsNothing);

    await tester.tap(find.byKey(const Key('tree.p::pkg')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.p::pkg.p00')), findsOneWidget);
    expect(find.text('p00'), findsOneWidget); // labelled by its last segment
    expect(find.byKey(const Key('tree.e:0')), findsNothing);

    await tester.tap(find.byKey(const Key('tree.p::pkg.p00')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.e:0')), findsOneWidget);

    // Collapsing the parent hides the whole subtree; expanding it again keeps the child's state.
    await tester.tap(find.byKey(const Key('tree.p::pkg')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.p::pkg.p00')), findsNothing);
    await tester.tap(find.byKey(const Key('tree.p::pkg')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.e:0')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tree.collapseAll')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.p::pkg.p00')), findsNothing);

    await tester.tap(find.byKey(const Key('tree.expandAll')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.e:0')), findsOneWidget);
    expect(find.byKey(const Key('tree.e:1')), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the top-level folders of a multi-release tree name the release', (tester) async {
    await tester.pumpScreen(
      Scaffold(
        body: EntryTreeView(
          keyPrefix: 'tree',
          tree: EntryTree.classes([
            const ArchiveEntryEntity(index: 0, name: 'META-INF/versions/11/a/b/C.class', size: 1),
          ], nested: true),
          onOpen: (_) {},
          expandAll: true,
        ),
      ),
      overrides: await defaultTestOverrides(),
    );
    expect(find.text('a (Java 11)'), findsOneWidget);
    expect(find.text('b'), findsOneWidget);
  });

  testWidgets('an unknown key is ignored', (tester) async {
    final host = await pump(tester);
    host.show('p::missing');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.p::pkg')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
