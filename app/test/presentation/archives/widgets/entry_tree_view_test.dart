import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/entry_tree.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/entry_tree_view.dart';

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
      child: EntryTreeView(keyPrefix: 'tree', tree: widget.tree, onOpen: (_) {}, reveal: reveal),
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
  ]);

  Future<_HostState> pump(WidgetTester tester) async {
    await tester.pumpScreen(_Host(tree), overrides: await defaultTestOverrides());
    return tester.state<_HostState>(find.byType(_Host));
  }

  test('packageKey matches the keys of EntryTree.classes', () {
    expect(tree.roots.first.key, EntryTree.packageKey('pkg.p00'));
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

  testWidgets('an unknown key is ignored', (tester) async {
    final host = await pump(tester);
    host.show('p::missing');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tree.p::pkg.p00')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
