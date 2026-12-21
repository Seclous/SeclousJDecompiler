import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/build_index_button.dart';
import 'package:seclous_jdecompiler/presentation/connections/connection_graph_view.dart';
import 'package:seclous_jdecompiler/presentation/connections/connections_page.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';

import '../../helpers/fake_scan_repo.dart';
import '../../helpers/fake_search_repo.dart';
import '../../helpers/fake_workspace_repo.dart';
import '../../helpers/fake_xref_repo.dart';
import '../../helpers/overlay_semantics.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeXrefRepo xref;
  late FakeSearchRepo search;
  late List<String> opened;
  late List<(ConnectionsLocation, bool)> reported;

  setUp(() {
    xref = FakeXrefRepo.indexed();
    search = FakeSearchRepo(history: ['OldQuery']);
    opened = [];
    reported = [];
  });

  const from = ConnectionClassRef(
    sha256: 'web',
    archivePath: '/data/app.ear!/web.war',
    entryName: 'WEB-INF/classes/com/acme/web/Controller.class',
  );
  const to = ConnectionClassRef(
    sha256: 'core',
    archivePath: '/data/app.ear!/lib/core.jar',
    entryName: 'com/acme/core/Entity.class',
  );

  Future<void> pumpPage(
    WidgetTester tester, {
    ConnectionsLocation? location,
    ThemeMode themeMode = ThemeMode.light,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const path = '/analysis/acme-prod';
    await tester.pumpScreen(
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: StatefulBuilder(
            builder: (context, setState) => ConnectionsPage(
              location: location,
              onLocationChanged: (l, {required navigation}) {
                reported.add((l, navigation));
                setState(() => location = l);
              },
              onOpenClass: (c) => opened.add('class ${c.simpleName}'),
              onOpenUse: (user, used, {at}) => opened.add('use ${user.simpleName} ${used.simpleName} $at'),
              onOpenConfigSite: (s) => opened.add('config ${s.entryName}:${s.line}'),
            ),
          ),
        ),
      ),
      overrides: [
        ...await defaultTestOverrides(const {}, null, null, xref, null, search),
        scanRepoProvider.overrideWithValue(FakeScanRepo(summary: FakeScanRepo.scannedSummary())),
        workspaceRepoProvider.overrideWithValue(
          FakeWorkspaceRepo(
            workspaces: {
              path: WorkspaceEntity(
                path: path,
                name: 'acme-prod',
                createdAt: FakeWorkspaceRepo.createdAt,
                inputs: [FakeWorkspaceRepo.input('/data')],
              ),
            },
          ),
        ),
      ],
      themeMode: themeMode,
      locale: locale,
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(ConnectionsPage)));
    await container.read(workspaceProvider.notifier).open(path);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String field) async {
    await tap(tester, find.byKey(Key(field)));
    expect(find.byKey(const Key('searchEverywhere.pickTitle')), findsOneWidget);
    expect(find.byKey(const Key('searchEverywhere.tab.all')), findsNothing);
    await tester.enterText(find.byKey(const Key('searchEverywhere.field')), 'Invoice');
    await tester.pump(SearchEverywhereDialog.debounce);
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const Key('searchEverywhere.hit.0')));
  }

  FilledButton findButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const Key('connections.find')));

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('pick two classes, find, graph opens classes (${themeMode.name})', (tester) async {
      await pumpPage(tester, themeMode: themeMode);
      expect(find.text('Find connections between two classes'), findsOneWidget);
      expect(findButton(tester).onPressed, isNull);

      await pick(tester, 'connections.from');
      expect(reported.last.$1.from?.simpleName, 'InvoiceService');
      expect(reported.last.$2, isTrue);
      expect(find.text('InvoiceService'), findsOneWidget);
      expect(findButton(tester).onPressed, isNull);

      await pick(tester, 'connections.to');
      expect(findButton(tester).onPressed, isNotNull);
      await tap(tester, find.byKey(const Key('connections.find')));

      expect(reported.last.$1.searched, isTrue);
      // Both directions are searched.
      expect(
        [for (final q in xref.connectionQueries) (q.from.simpleName, q.to.simpleName)],
        [('InvoiceService', 'InvoiceService'), ('InvoiceService', 'InvoiceService')],
      );
      expect(xref.connectionQueries.first.maxHops, ConnectionQuery.defaultMaxHops);
      // Only A → B is shown; the other direction is one line.
      expect(find.text('InvoiceService → InvoiceService: no chains'), findsOneWidget);
      expect(find.byKey(const Key('connections.other.show')), findsNothing);
      expect(find.text('2 chains · shortest 2 hops'), findsOneWidget);
      expect(find.byKey(const Key('connections.graph')), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('connections.graph.node.$i')), findsOneWidget);
      }
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      await tap(tester, find.byKey(const Key('connections.graph.node.3')));
      expect(opened, ['class Strings']);
    });
  }

  testWidgets('list: a chain expands into its hops, classes open, selection is a navigation', (tester) async {
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
    );
    await tap(tester, find.byKey(const Key('dependencyView.list')));
    expect(find.byKey(const Key('connections.list')), findsOneWidget);
    expect(find.text('2 hops'), findsOneWidget);
    expect(find.text('3 hops'), findsOneWidget);

    await tap(tester, find.byKey(const Key('connections.path.1.expand')));
    expect(reported.last.$1.selectedPath, 1);
    expect(reported.last.$2, isTrue);
    expect(find.byKey(const Key('connections.path.1.hop.2')), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();

    await tap(tester, find.byKey(const Key('connections.path.1.class.1')));
    expect(opened, ['class Strings']);

    // A hop expands into the uses (the fakes have no source for it: loading, none or an error).
    await tap(tester, find.byKey(const Key('connections.path.1.hop.0')));
    bool isSite(Widget w) => switch (w.key) {
      ValueKey<String>(:final value) => value.startsWith('connections.path.1.hop.0.site'),
      _ => false,
    };
    expect(
      find.byWidgetPredicate(isSite).evaluate().isNotEmpty ||
          find.byType(AppErrorView).evaluate().isNotEmpty ||
          find.byType(LinearProgressIndicator).evaluate().isNotEmpty,
      isTrue,
    );

    await tap(tester, find.byKey(const Key('connections.path.1.expand')));
    expect(reported.last.$1.selectedPath, isNull);
    await tap(tester, find.byKey(const Key('dependencyView.graph')));
  });

  testWidgets('the picker is Search Everywhere on Classes; it leaves the search history alone', (tester) async {
    await pumpPage(tester, location: const ConnectionsLocation(from: from));
    await tap(tester, find.byKey(const Key('connections.from')));
    expect(find.text('Choose class A'), findsOneWidget);
    expect(find.byKey(const Key('searchEverywhere.history')), findsNothing);
    expect(find.byKey(const Key('searchEverywhere.pin')), findsNothing);
    // Starts with the current class's name, not the latest search.
    expect(tester.widget<TextField>(find.byKey(const Key('searchEverywhere.field'))).controller!.text, 'Controller');
    await tester.enterText(find.byKey(const Key('searchEverywhere.field')), 'Invoice');
    await tester.pump(SearchEverywhereDialog.debounce);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('searchEverywhere')), findsNothing);
    expect(search.calls, isNot(contains('saveSearchHistory')));
    expect(search.history, ['OldQuery']);
    expect(reported, isEmpty);
  });

  testWidgets('swap exchanges the classes and keeps the search (now B → A); max hops changes the inputs', (
    tester,
  ) async {
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
    );
    expect(find.byKey(const Key('connections.direction')), findsNothing);
    await tap(tester, find.byKey(const Key('connections.swap')));
    expect((reported.last.$1.from, reported.last.$1.to), (to, from));
    expect(reported.last.$1.searched, isTrue);
    // The new search asks A → B (now Entity → Controller), then B → A.
    expect([for (final q in xref.connectionQueries.skip(2)) q.from], [to, from]);
    // Only the new A → B (Entity → Controller) is shown.
    expect(find.text('Entity → Controller'), findsOneWidget);
    expect(find.text('Controller → Entity'), findsNothing);

    await tap(tester, find.byKey(const Key('connections.maxHops')));
    await tap(tester, find.byKey(const Key('connections.maxHops.3')).last);
    expect(reported.last.$1.maxHops, 3);
    expect(reported.last.$1.searched, isFalse);
    expect(find.text('Find connections between two classes'), findsOneWidget);
  });

  testWidgets('a running search can be cancelled (not a navigation)', (tester) async {
    xref.connectionRelease = Completer<void>();
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to),
    );
    await tester.tap(find.byKey(const Key('connections.find')));
    await tester.pump();
    expect(find.byKey(const Key('connections.searching')), findsOneWidget);
    expect(findButton(tester).onPressed, isNull);
    await tester.tap(find.byKey(const Key('connections.cancel')));
    await tester.pumpAndSettle();
    expect(reported.last.$1.searched, isFalse);
    expect(reported.last.$2, isFalse);
    expect(find.text('Find connections between two classes'), findsOneWidget);
  });

  testWidgets('no chain, problems, truncated result and errors', (tester) async {
    xref.connectionResult = const ConnectionResultEntity(classes: [], paths: []);
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, maxHops: 4, searched: true),
    );
    expect(find.byKey(const Key('connections.none')), findsOneWidget);
    expect(find.textContaining('at most 4 hops'), findsOneWidget);
  });

  for (final (problem, text) in [
    (ConnectionProblem.fromNotIndexed, 'Class A is not in the index'),
    (ConnectionProblem.toNotIndexed, 'Class B is not in the index'),
    (ConnectionProblem.sameClass, 'Class A and class B are the same class'),
  ]) {
    testWidgets('problem ${problem.name}', (tester) async {
      xref.connectionResult = ConnectionResultEntity.problem(problem);
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true),
      );
      expect(find.byKey(const Key('connections.problem')), findsOneWidget);
      expect(find.textContaining(text), findsOneWidget);
    });
  }

  testWidgets('truncated result says so; a selected chain is highlighted in the graph', (tester) async {
    xref.connectionResult = const ConnectionResultEntity(
      classes: [FakeXrefRepo.connectionA, FakeXrefRepo.connectionB, FakeXrefRepo.connectionD],
      paths: [
        [0, 1, 2],
      ],
      truncated: true,
    );
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true, selectedPath: 0),
      locale: const Locale('de'),
    );
    expect(find.byKey(const Key('connections.truncated')), findsOneWidget);
    expect(find.text('1 Kette · kürzeste 2 Schritte'), findsOneWidget);
  });

  testWidgets('an error offers a retry', (tester) async {
    xref.failConnections = const StorageFull();
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
    );
    expect(find.byType(AppErrorView), findsOneWidget);
  });

  testWidgets('without an index: build index empty state', (tester) async {
    xref = FakeXrefRepo();
    await pumpPage(tester);
    expect(find.byType(BuildIndexButton), findsOneWidget);
    expect(find.text('The connection finder needs the index'), findsOneWidget);
  });

  testWidgets('connection types: menu toggles are navigations, the search uses them, none disables Find', (
    tester,
  ) async {
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
    );
    expect(xref.connectionQueries.last.types, ConnectionType.defaults);
    expect(find.text('Connection types: All'), findsOneWidget);

    await tap(tester, find.byKey(const Key('connections.types')));
    expect(find.text('Explicit (bytecode)'), findsOneWidget);
    expect(find.text('Implicit'), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    await tap(tester, find.byKey(const Key('connections.types.dispatch')).first);
    expect(reported.last.$1.types, ConnectionType.values.toSet().difference({ConnectionType.dispatch}));
    expect(find.text('Connection types: 8 of 9'), findsOneWidget);
    expect((reported.last.$1.searched, reported.last.$2), (false, true));
    // The menu stays open while toggling.
    await tap(tester, find.byKey(const Key('connections.types.method')).first);
    expect(
      reported.last.$1.types,
      ConnectionType.values.toSet().difference({ConnectionType.dispatch, ConnectionType.method}),
    );
    expect(find.byKey(const Key('connections.types.defaults')), findsNothing);
    await tap(tester, find.byKey(const Key('connections.types.all')));
    expect(find.text('Connection types: All'), findsOneWidget);
    expect(reported.last.$1.types, ConnectionType.defaults);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await tap(tester, find.byKey(const Key('connections.find')));
    expect(xref.connectionQueries.last.types, ConnectionType.defaults);
  });

  testWidgets('Find is disabled without connection types', (tester) async {
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, types: {}),
    );
    expect(findButton(tester).onPressed, isNull);
    expect(find.text('Connection types: 0 of 9'), findsOneWidget);
  });

  testWidgets('hops show their types; a configuration hop expands into file lines that open', (tester) async {
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true, selectedPath: 1),
    );
    await tap(tester, find.byKey(const Key('dependencyView.list')));
    expect(find.byKey(const Key('connections.path.1.hop.0.type.configuration')), findsOneWidget);
    expect(find.byKey(const Key('connections.path.1.hop.1.type.reflection')), findsOneWidget);
    expect(find.byKey(const Key('connections.path.1.hop.2.type.typeUse')), findsOneWidget);
    expect(find.byKey(const Key('connections.path.1.hop.2.type.generic')), findsOneWidget);

    await tap(tester, find.byKey(const Key('connections.path.1.hop.0')));
    expect(find.text('Line 12'), findsOneWidget);
    await tap(tester, find.byKey(const Key('connections.path.1.hop.0.site.config.0')));
    expect(opened, ['config WEB-INF/applicationContext.xml:12']);
    expect(xref.calls, contains('configLinkSites Controller -> Strings'));
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    await tap(tester, find.byKey(const Key('dependencyView.graph')));
  });

  testWidgets('a dispatch hop expands into the uses in both sources under headings', (tester) async {
    xref.connectionResult = const ConnectionResultEntity(
      classes: [FakeXrefRepo.connectionA, FakeXrefRepo.connectionB],
      paths: [
        [0, 1],
      ],
      links: {
        (0, 1): {ConnectionType.dispatch, ConnectionType.method},
      },
    );
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true, selectedPath: 0),
    );
    await tap(tester, find.byKey(const Key('dependencyView.list')));
    await tap(tester, find.byKey(const Key('connections.path.0.hop.0')));
    expect(find.text('Uses in Controller'), findsOneWidget);
    expect(find.text('Uses in Repo'), findsOneWidget);
    await tap(tester, find.byKey(const Key('dependencyView.graph')));
  });

  testWidgets('supertypes without dispatch hops are named, with and without chains', (tester) async {
    xref.connectionResult = const ConnectionResultEntity(
      classes: [],
      paths: [],
      skippedDispatch: [FakeXrefRepo.connectionB],
    );
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
    );
    expect(find.byKey(const Key('connections.none')), findsOneWidget);
    expect(find.text('No dispatch hops from Repo: more than 200 direct subtypes.'), findsOneWidget);
  });

  testWidgets('graph: hovering an edge lists its types; implicit-only edges are dashed', (tester) async {
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
    );
    final a = tester.getRect(find.byKey(const Key('connections.graph.node.0')));
    final b = tester.getRect(find.byKey(const Key('connections.graph.node.1')));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    // The middle of the curve from A's right edge to B's left edge (before the arrow head).
    await mouse.moveTo(Offset((a.right + b.left - 7) / 2, (a.center.dy + b.center.dy) / 2));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('connections.graph.edge')), findsOneWidget);
    expect(find.text('Controller → Repo'), findsOneWidget);
    expect(find.byKey(const Key('connections.graph.edge.type.method')), findsOneWidget);
    await mouse.moveTo(Offset(a.left - 20, a.top - 20));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('connections.graph.edge')), findsNothing);
  });

  testWidgets('one direction at a time: B → A is counted and shown by swapping', (tester) async {
    xref.reverseConnectionResult = const ConnectionResultEntity(
      classes: [FakeXrefRepo.connectionD, FakeXrefRepo.connectionA],
      paths: [
        [0, 1],
      ],
      links: {
        (0, 1): {ConnectionType.dispatch},
      },
    );
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
    );
    expect(find.text('Controller → Entity'), findsOneWidget);
    expect(find.text('2 chains · shortest 2 hops'), findsOneWidget);
    expect(find.text('Entity → Controller: 1 chain'), findsOneWidget);
    expect(find.byKey(const Key('connections.graph')), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();

    await tap(tester, find.byKey(const Key('connections.other.show')));
    expect((reported.last.$1.from, reported.last.$1.to, reported.last.$1.searched), (to, from, true));
    expect(reported.last.$2, isTrue);
    expect(find.text('1 chain · shortest 1 hop'), findsOneWidget);

    await tap(tester, find.byKey(const Key('dependencyView.list')));
    await tap(tester, find.byKey(const Key('connections.path.0.expand')));
    expect(find.byKey(const Key('connections.path.0.hop.0.type.dispatch')), findsOneWidget);
    await tap(tester, find.byKey(const Key('dependencyView.graph')));
  });

  testWidgets('only B → A has chains: empty state for A → B, the other direction can be shown', (tester) async {
    xref
      ..connectionResult = const ConnectionResultEntity(classes: [], paths: [])
      ..reverseConnectionResult = FakeXrefRepo.sampleConnections;
    await pumpPage(
      tester,
      location: const ConnectionsLocation(from: from, to: to, searched: true),
      locale: const Locale('de'),
    );
    expect(find.byKey(const Key('connections.none')), findsOneWidget);
    expect(find.textContaining('führt von Controller nach Entity'), findsOneWidget);
    expect(find.text('Entity → Controller: 2 Ketten'), findsOneWidget);
    expect(find.byKey(const Key('connections.other.show')), findsOneWidget);
  });

  group('red flags (F12.8)', () {
    const strings = ConnectionClassRef(
      sha256: 'util',
      archivePath: '/data/app.ear!/web.war!/WEB-INF/lib/util.jar',
      entryName: 'com/acme/util/Strings.class',
    );

    testWidgets('flagging a graph node hides its chains; the flag is stored; unflag in the menu', (tester) async {
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true, selectedPath: 1),
      );
      expect(find.byKey(const Key('connections.hidden')), findsNothing);
      expect(find.text('Flagged classes'), findsOneWidget);

      await tap(tester, find.byKey(const Key('connections.graph.node.3.flag')));
      expect(xref.calls, contains('saveFlaggedClasses Strings'));
      expect(xref.flagged, [strings]);
      // The shown chains changed: the selection is dropped without a navigation.
      expect((reported.last.$1.selectedPath, reported.last.$2), (null, false));
      expect(find.text('Flagged classes: 1'), findsOneWidget);
      expect(find.text('1 chain through flagged classes hidden'), findsOneWidget);
      expect(find.text('1 chain · shortest 2 hops'), findsOneWidget);
      expect(find.text('Strings'), findsNothing);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      await tap(tester, find.byKey(const Key('connections.flags')));
      expect(find.byKey(const Key('connections.flags.0')), findsOneWidget);
      expect(find.byKey(const Key('connections.flags.hide')), findsNothing);
      await tester.expectOverlayPortalsOwnSemanticsNodes();
      await tap(tester, find.byKey(const Key('connections.flags.0')));
      expect(xref.flagged, isEmpty);
      expect(find.byKey(const Key('connections.flags.none')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('connections.hidden')), findsNothing);
      expect(find.text('2 chains · shortest 2 hops'), findsOneWidget);
    });

    testWidgets('stored flags load and hide chains; right-click in the list flags; every chain hidden', (tester) async {
      xref.flagged = const [strings];
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true),
      );
      await tap(tester, find.byKey(const Key('dependencyView.list')));
      expect(find.byKey(const Key('connections.path.0')), findsOneWidget);
      expect(find.byKey(const Key('connections.path.1')), findsNothing);

      // Right-click on Repo flags it: now every chain runs through a flagged class.
      await tester.tap(find.byKey(const Key('connections.path.0.class.1')), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text('Flagged classes: 2'), findsOneWidget);
      expect(find.text('2 chains through flagged classes hidden'), findsOneWidget);
      expect(find.byKey(const Key('connections.none')), findsOneWidget);
      expect(find.text('Every chain from Controller to Entity runs through a flagged class.'), findsOneWidget);
    });

    testWidgets('list: a class shows a flag button while hovered; it flags the class', (tester) async {
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true),
      );
      await tap(tester, find.byKey(const Key('dependencyView.list')));
      Visibility flagOf(String key) =>
          tester.widget<Visibility>(find.ancestor(of: find.byKey(Key('$key.flag')), matching: find.byType(Visibility)));
      const strings = 'connections.path.1.class.1';
      expect(flagOf(strings).visible, isFalse);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byKey(const Key(strings))));
      await tester.pumpAndSettle();
      expect(flagOf(strings).visible, isTrue);
      await tester.expectOverlayPortalsOwnSemanticsNodes();
      await tester.tap(find.byKey(const Key('$strings.flag')));
      await tester.pumpAndSettle();
      expect(xref.flagged.map((f) => f.simpleName), ['Strings']);
      expect(find.text('1 chain through flagged classes hidden'), findsOneWidget);
      await tap(tester, find.byKey(const Key('dependencyView.graph')));
    });

    testWidgets('the other direction counts only valid chains; unflag all; flags in German', (tester) async {
      xref
        ..flagged = const [strings, from]
        ..reverseConnectionResult = FakeXrefRepo.sampleConnections;
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true),
        locale: const Locale('de'),
      );
      expect(find.text('Markierte Klassen: 2'), findsOneWidget);
      // Class A itself is flagged: every chain is hidden, in both directions.
      expect(find.text('2 Ketten über markierte Klassen ausgeblendet'), findsOneWidget);
      expect(find.text('Entity → Controller: keine Kette'), findsOneWidget);
      await tap(tester, find.byKey(const Key('connections.flags')));
      await tap(tester, find.byKey(const Key('connections.flags.clear')));
      expect(xref.flagged, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('connections.hidden')), findsNothing);
      expect(find.text('Entity → Controller: 2 Ketten'), findsOneWidget);
    });
  });

  group('meeting points (F12.9)', () {
    testWidgets('the view switch shows the meeting points as a graph: users left, A and B middle, dependencies right', (
      tester,
    ) async {
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true, selectedPath: 0),
      );
      expect(xref.meetingQueries, isEmpty);
      await tap(tester, find.byKey(const Key('connections.view.meetings')));
      expect(
        (reported.last.$1.view, reported.last.$1.selectedPath, reported.last.$2),
        (ConnectionsView.meetings, null, true),
      );
      expect(xref.meetingQueries.single.query, const ConnectionQuery(from: from, to: to));
      expect(find.text('Meeting points of Controller and Entity'), findsOneWidget);
      expect(find.text('1 common user · 1 common dependency'), findsOneWidget);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      // Every link points to the right: Strings → Repo → Entity, Strings → Controller, Controller / Entity → Ids.
      double x(int i) => tester.getTopLeft(find.byKey(Key('connections.meetings.graph.node.$i'))).dx;
      expect(x(2), lessThan(x(3)));
      expect(x(3), lessThan(x(0)));
      expect(x(0), x(1));
      expect(x(1), lessThan(x(4)));

      await tap(tester, find.byKey(const Key('connections.meetings.graph.node.4')));
      expect(opened, ['class Ids']);

      // Back to the chains.
      await tap(tester, find.byKey(const Key('connections.view.chains')));
      expect(reported.last.$1.view, ConnectionsView.chains);
      expect(find.text('Controller → Entity'), findsOneWidget);
    });

    testWidgets('list: both kinds under headings, a meeting point expands into the hops of its two chains', (
      tester,
    ) async {
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true, view: ConnectionsView.meetings),
      );
      await tap(tester, find.byKey(const Key('dependencyView.list')));
      expect(find.text('Common users (1): link to both'), findsOneWidget);
      expect(find.text('Common dependencies (1): both link to them'), findsOneWidget);
      expect(find.text('1 + 2 hops'), findsOneWidget);
      expect(find.text('1 + 1 hops'), findsOneWidget);
      // The user's chains start at it, the dependency's end at it.
      expect(find.byKey(const Key('connections.meeting.0.chain.1.class.0')), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('connections.meeting.1.chain.1.class.1')),
                matching: find.byType(Text),
              ),
            )
            .data,
        'Ids',
      );

      await tap(tester, find.byKey(const Key('connections.meeting.1.expand')));
      expect((reported.last.$1.selectedPath, reported.last.$2), (1, true));
      expect(find.byKey(const Key('connections.meeting.1.chain.0.hop.0.type.method')), findsOneWidget);
      expect(find.byKey(const Key('connections.meeting.1.chain.1.hop.0.type.field')), findsOneWidget);
      await tap(tester, find.byKey(const Key('connections.meeting.1.chain.1.hop.0')));
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      // Flagging a class searches again without it (and drops the selection).
      await tester.tap(find.byKey(const Key('connections.meeting.0.chain.1.class.1')), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(xref.meetingQueries.last.flags.map((f) => f.entryName), ['com/acme/core/Repo.class']);
      expect((reported.last.$1.selectedPath, reported.last.$2), (null, false));
      await tap(tester, find.byKey(const Key('dependencyView.graph')));
    });

    testWidgets('no meeting point (German)', (tester) async {
      xref.meetingsResult = const ConnectionMeetingsEntity(classes: []);
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true, view: ConnectionsView.meetings),
        locale: const Locale('de'),
      );
      expect(find.byKey(const Key('connections.meetings.none')), findsOneWidget);
      expect(find.text('Kein Treffpunkt gefunden'), findsOneWidget);
    });

    testWidgets('a meeting-point problem', (tester) async {
      xref.meetingsResult = const ConnectionMeetingsEntity.problem(ConnectionProblem.toNotIndexed);
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true, view: ConnectionsView.meetings),
      );
      expect(find.byKey(const Key('connections.problem')), findsOneWidget);
    });

    testWidgets('truncated meeting points and skipped dispatch say so', (tester) async {
      xref.meetingsResult = ConnectionMeetingsEntity(
        classes: FakeXrefRepo.sampleMeetings.classes,
        users: FakeXrefRepo.sampleMeetings.users,
        links: FakeXrefRepo.sampleMeetings.links,
        skippedDispatch: const [FakeXrefRepo.connectionB],
        truncated: true,
      );
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true, view: ConnectionsView.meetings),
      );
      expect(find.byKey(const Key('connections.meetings.truncated')), findsOneWidget);
      expect(find.byKey(const Key('connections.dispatchSkipped')), findsOneWidget);
      expect(find.text('1 common user · 0 common dependencies'), findsOneWidget);
    });

    testWidgets('an error in the meeting-point search offers a retry', (tester) async {
      xref.failConnections = const StorageFull();
      await pumpPage(
        tester,
        location: const ConnectionsLocation(from: from, to: to, searched: true, view: ConnectionsView.meetings),
      );
      expect(find.byType(AppErrorView), findsOneWidget);
      xref.failConnections = null;
      await tap(tester, find.widgetWithText(TextButton, 'Retry'));
      expect(find.text('1 common user · 1 common dependency'), findsOneWidget);
    });

    test('meetingLayers: longest run to / from A and B, so links point right', () {
      expect(meetingLayers(FakeXrefRepo.sampleMeetings), [
        [2],
        [3],
        [0, 1],
        [4],
      ]);
      expect(meetingLayers(const ConnectionMeetingsEntity(classes: [])), isEmpty);
      final chains = meetingChains(FakeXrefRepo.sampleMeetings);
      expect(chains.paths, hasLength(4));
      expect(chains.typesOf(1, 4), {ConnectionType.field});
    });
  });

  group('connectionLayers', () {
    test('start first, target last, others at their shortest distance', () {
      expect(connectionLayers(FakeXrefRepo.sampleConnections), [
        [0],
        [1, 3],
        [2],
      ]);
      expect(connectionLayers(const ConnectionResultEntity(classes: [], paths: [])), isEmpty);
    });
  });
}
