import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/extraction/data/extraction_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/scan/data/scan_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/presentation/archives/archive_detail_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_page.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/archives/class_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/entry_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/source_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/hex_view.dart';

import '../../helpers/fake_decompilation_repo.dart';
import '../../helpers/fake_extraction_repo.dart';
import '../../helpers/fake_inspection_repo.dart';
import '../../helpers/fake_java_runtime_repo.dart';
import '../../helpers/fake_scan_repo.dart';
import '../../helpers/fake_workspace_repo.dart';
import '../../helpers/fake_xref_repo.dart';
import '../../helpers/overlay_semantics.dart';
import '../../helpers/pump_app.dart';

/// Holds the drill-down stack like the dashboard does.
final class _Host extends StatefulWidget {
  final List<ArchivesRoute> initial;

  const _Host(this.initial);

  @override
  State<_Host> createState() => _HostState();
}

final class _HostState extends State<_Host> {
  late List<ArchivesRoute> stack = widget.initial;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: ArchivesPage(stack: stack, onStackChanged: (s) => setState(() => stack = s)),
    ),
  );
}

const _core = ArchiveDetailRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath);
const _ear = ArchiveDetailRoute(sha256: FakeInspectionRepo.earSha, path: FakeInspectionRepo.earPath);

void main() {
  late FakeInspectionRepo repo;
  late FakeDecompilationRepo decompilation;
  late FakeXrefRepo xref;
  late FakeJavaRuntimeRepo java;

  setUp(() {
    repo = FakeInspectionRepo();
    decompilation = FakeDecompilationRepo();
    xref = FakeXrefRepo();
    java = FakeJavaRuntimeRepo();
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    List<ArchivesRoute> stack = const [],
    ThemeMode themeMode = ThemeMode.light,
    Locale locale = const Locale('en'),
    Size size = const Size(1400, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const path = '/analysis/acme-prod';
    await tester.pumpScreen(
      _Host(stack),
      overrides: [
        ...await defaultTestOverrides(const {}, java, decompilation, xref),
        inspectionRepoProvider.overrideWithValue(repo),
        scanRepoProvider.overrideWithValue(FakeScanRepo(summary: FakeScanRepo.scannedSummary())),
        extractionRepoProvider.overrideWithValue(FakeExtractionRepo()),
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
    final container = ProviderScope.containerOf(tester.element(find.byType(_Host)));
    await container.read(workspaceProvider.notifier).open(path);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Taps without `ensureVisible`, which would page the archive detail's `TabBarView` to a widget's
  /// leading edge (alignment 0) when it sits at the trailing end.
  Future<void> tapDirect(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// The *Usages* of `InvoiceService.finalize` via the target picker (the info panel opens the source instead).
  Future<void> pickFinalizeUsages(WidgetTester tester) async {
    await tap(tester, find.byKey(const Key('classView.sub.usages')));
    await tap(tester, find.byKey(const Key('usages.target')));
    await tap(tester, find.byKey(const Key('usages.target.4')).last);
  }

  /// Pumps frames (the source loads, then the reveal starts) until a revealed line flashes; at most ~1 s.
  Future<void> pumpUntilFlash(WidgetTester tester) async {
    for (var i = 0; i < 20 && find.byKey(const Key('codeView.reveal')).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      group('${themeMode.name} / ${locale.languageCode}', () {
        testWidgets('list renders', (tester) async {
          await pumpPage(tester, themeMode: themeMode, locale: locale);
          expect(find.byKey(const Key('archives.list')), findsOneWidget);
          expect(find.byKey(const Key('archives.row.1')), findsOneWidget);
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });

        testWidgets('detail renders', (tester) async {
          await pumpPage(tester, stack: const [_core], themeMode: themeMode, locale: locale);
          expect(find.byKey(const Key('archive.gav')), findsOneWidget);
          expect(find.byKey(const Key('archive.stat.classes')), findsOneWidget);
          expect(find.byKey(const Key('archive.manifest')), findsOneWidget);
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });

        testWidgets('class view renders', (tester) async {
          await pumpPage(
            tester,
            stack: const [
              _core,
              ClassViewRoute(
                sha256: FakeInspectionRepo.coreSha,
                path: FakeInspectionRepo.corePath,
                entry: FakeInspectionRepo.classEntry,
              ),
            ],
            themeMode: themeMode,
            locale: locale,
          );
          expect(find.byKey(const Key('classView.outline')), findsOneWidget);
          expect(find.byKey(const Key('classView.info')), findsOneWidget);
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });

        testWidgets('entry view renders', (tester) async {
          await pumpPage(
            tester,
            stack: const [
              _core,
              EntryRoute(
                sha256: FakeInspectionRepo.coreSha,
                path: FakeInspectionRepo.corePath,
                entry: FakeInspectionRepo.textEntry,
              ),
            ],
            themeMode: themeMode,
            locale: locale,
          );
          expect(find.byKey(const Key('entry.textView')), findsOneWidget);
          await tester.expectOverlayPortalsOwnSemanticsNodes();
          expect(tester.takeException(), isNull);
        });
      });
    }
  }

  testWidgets('list: modes, filter, expansion and opening an archive', (tester) async {
    await pumpPage(tester);
    // Roots are expanded: the war shows, the jar inside it doesn't.
    expect(find.byKey(const Key('archives.row.2')), findsOneWidget);
    expect(find.byKey(const Key('archives.row.3')), findsNothing);
    await tap(tester, find.byKey(const Key('archives.expandAll')));
    expect(find.byKey(const Key('archives.row.3')), findsOneWidget);
    await tap(tester, find.byKey(const Key('archives.collapseAll')));
    expect(find.byKey(const Key('archives.row.2')), findsNothing);
    await tap(tester, find.byKey(const Key('archives.expand.1')));
    expect(find.byKey(const Key('archives.row.2')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('archives.filter')), 'billing');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archives.row.3')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('archives.filter')), 'nothing-matches');
    await tester.pumpAndSettle();
    expect(find.text('No archive matches the filter.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('archives.filter')), '');
    await tester.pumpAndSettle();

    await tap(tester, find.byKey(const Key('archives.mode.flat')));
    // Flat: one row per unique archive, sortable.
    expect(find.byKey(const Key('archives.row.4')), findsNothing);
    for (final column in ['classes', 'size', 'name']) {
      final sort = find.byKey(Key('archives.sort.$column'));
      if (sort.evaluate().isNotEmpty) await tap(tester, sort);
    }
    await tap(tester, find.byKey(const Key('archives.facet.kind.jar')));
    expect(find.byKey(const Key('archives.row.1')), findsNothing);
    await tap(tester, find.byKey(const Key('archives.clearFilters')));
    expect(find.byKey(const Key('archives.row.1')), findsOneWidget);
    await tap(tester, find.byKey(const Key('archives.facet.status.findings')));
    await tap(tester, find.byKey(const Key('archives.facet.java.null')));
    expect(find.byKey(const Key('archives.row.1')), findsOneWidget);

    await tap(tester, find.byKey(const Key('archives.row.1')));
    expect(find.byKey(const Key('archive.tab.overview')), findsOneWidget);
    expect(find.text('All archives'), findsOneWidget); // breadcrumb root
    await tap(tester, find.byKey(const Key('breadcrumb.root')));
    expect(find.byKey(const Key('archives.list')), findsOneWidget);
  });

  testWidgets('a narrow list hides the facets and drops columns', (tester) async {
    await pumpPage(tester, size: const Size(700, 800));
    expect(find.byKey(const Key('archives.facet.kind.jar')), findsNothing);
    await tap(tester, find.byKey(const Key('archives.mode.flat')));
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail: tabs, nested archives and breadcrumbs', (tester) async {
    await pumpPage(tester, stack: const [_ear]);
    await tap(tester, find.byKey(const Key('archive.tab.findings')));
    expect(find.textContaining('evil.txt'), findsWidgets);

    await tap(tester, find.byKey(const Key('archive.tab.nested')));
    await tap(tester, find.byKey(const Key('archive.nested.${FakeInspectionRepo.warSha}.0')));
    expect(find.byKey(const Key('breadcrumb.0')), findsOneWidget); // the ear

    // The war's files tab: the nested jar opens its detail.
    await tap(tester, find.byKey(const Key('archive.tab.files')));
    await tap(tester, find.byKey(const Key('archive.files.d:WEB-INF/')));
    await tap(tester, find.byKey(const Key('archive.files.d:WEB-INF/lib/')));
    await tap(tester, find.byKey(const Key('archive.files.e:1')));
    expect(find.byKey(const Key('archive.gav')), findsOneWidget);

    // Breadcrumb back to the ear (it is on the stack).
    await tap(tester, find.byKey(const Key('breadcrumb.0')));
    expect(find.byKey(const Key('archive.tab.nested')), findsOneWidget);
    expect(find.text('All archives'), findsOneWidget);
  });

  testWidgets('detail: overview cards, files and opening entries', (tester) async {
    await pumpPage(tester, stack: const [_core]);
    expect(find.byKey(const Key('archive.sha256')), findsOneWidget);
    expect(find.text('com.acme.billing'), findsWidgets);

    await tap(tester, find.byKey(const Key('archive.tab.files')));
    await tap(tester, find.byKey(const Key('archive.files.e:6')));
    expect(find.byType(EntryView), findsOneWidget);
    expect(find.byType(HexView), findsOneWidget); // binary → hex
    await tap(tester, find.byKey(const Key('breadcrumb.2')));

    await tap(tester, find.byKey(const Key('archive.tab.classes')));
    await tap(tester, find.byKey(const Key('archive.classes.p::com.acme.billing')));
    await tap(tester, find.byKey(const Key('archive.classes.e:3')));
    expect(find.byType(ClassView), findsOneWidget);
  });

  testWidgets('detail: a package on the overview card opens it in the Classes tab', (tester) async {
    await pumpPage(tester, stack: const [_core]);
    expect(find.byKey(const Key('archive.packages.showAll')), findsNothing); // only one package

    await tap(tester, find.byKey(const Key('archive.packages.card.com.acme.billing')));
    // Classes tab with the package expanded: its classes are listed without another tap.
    expect(find.byKey(const Key('archive.classes.list')), findsOneWidget);
    expect(find.byKey(const Key('archive.classes.e:3')), findsOneWidget);
    await tap(tester, find.byKey(const Key('archive.classes.e:3')));
    expect(find.byType(ClassView), findsOneWidget);
  });

  testWidgets('detail: Packages tab lists all packages, filters, sorts and opens one', (tester) async {
    final original = FakeInspectionRepo.contents[FakeInspectionRepo.coreSha]!;
    addTearDown(() => FakeInspectionRepo.contents[FakeInspectionRepo.coreSha] = original);
    // 20 packages: pkg.pNN with NN + 1 classes, so pkg.p19 is the largest; plus the default package.
    var index = 0;
    FakeInspectionRepo.contents[FakeInspectionRepo.coreSha] = ArchiveContentEntity(
      entries: [
        for (var p = 0; p < 20; p++)
          for (var c = 0; c <= p; c++)
            ArchiveEntryEntity(index: index++, name: 'pkg/p${'$p'.padLeft(2, '0')}/C$c.class', size: 10),
        ArchiveEntryEntity(index: index++, name: 'Root.class', size: 10),
      ],
    );
    await pumpPage(tester, stack: const [_core]);

    // The overview card shows the top 12 and links to the tab.
    expect(find.byKey(const Key('archive.packages.card.pkg.p19')), findsOneWidget);
    expect(find.byKey(const Key('archive.packages.card.pkg.p00')), findsNothing);
    expect(find.text('Packages (21)'), findsOneWidget);
    await tap(tester, find.byKey(const Key('archive.packages.showAll')));
    expect(find.byKey(const Key('archive.packages.list')), findsOneWidget);

    double topOf(String name) => tester.getTopLeft(find.byKey(Key('archive.packages.row.$name'))).dy;
    // Default: by class count, descending.
    expect(topOf('pkg.p19'), lessThan(topOf('pkg.p18')));

    await tap(tester, find.byKey(const Key('archive.packages.sort.name')));
    expect(topOf(''), lessThan(topOf('pkg.p00'))); // default package sorts first
    expect(find.text('(default package)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('archive.packages.filter')), 'P0'); // case-insensitive
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archive.packages.row.pkg.p05')), findsOneWidget);
    expect(find.byKey(const Key('archive.packages.row.pkg.p15')), findsNothing);
    expect(find.byKey(const Key('archive.packages.row.')), findsNothing);

    await tester.enterText(find.byKey(const Key('archive.packages.filter')), 'nope');
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches the filter.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('archive.packages.filter')), 'p05');
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const Key('archive.packages.row.pkg.p05')));
    // Classes tab: the package is expanded and its classes are visible.
    expect(find.byKey(const Key('archive.classes.p::pkg.p05')), findsOneWidget);
    expect(find.text('C5'), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail: an archive without classes has an empty Packages tab', (tester) async {
    await pumpPage(tester, stack: const [_ear]);
    await tap(tester, find.byKey(const Key('archive.tab.packages')));
    expect(find.text('No classes.'), findsWidgets);
  });

  testWidgets('class view: tabs, info panel and hex', (tester) async {
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    expect(find.text('Pick a class on the left.'), findsOneWidget);

    expect(tester.widget<IconButton>(find.byKey(const Key('classView.tree.locate'))).onPressed, isNull);
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    expect(tester.widget<IconButton>(find.byKey(const Key('classView.tree.locate'))).tooltip, 'Select opened class');
    await tap(tester, find.byKey(const Key('classView.tree.locate')));
    final outline = tester.widget<SelectableText>(find.byKey(const Key('classView.outline'))).data!;
    expect(outline, contains('public class InvoiceService implements java.io.Serializable'));
    expect(find.text('repository : InvoiceRepository'), findsOneWidget);
    expect(find.text('finalize(long)'), findsOneWidget);
    expect(find.textContaining('lambda'), findsNothing); // synthetic
    expect(find.text('65.0 · Java 21'), findsOneWidget);

    await tap(tester, find.byKey(const Key('classView.sub.hex')));
    expect(find.byType(HexView), findsOneWidget);
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    expect(find.byKey(const Key('source.text')), findsOneWidget);
    expect(find.textContaining('Decompiled with Vineflower'), findsOneWidget);
    await tap(tester, find.byKey(const Key('classView.sub.outline')));

    await tap(tester, find.byKey(const Key('classView.tree.e:4')));
    expect(find.byKey(const Key('classView.tab.3')), findsOneWidget);
    expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);
    await tap(tester, find.byKey(const Key('classView.tab.3')));
    await tap(tester, find.byKey(const Key('classView.close.3')));
    await tap(tester, find.byKey(const Key('classView.close.4')));
    expect(find.text('Pick a class on the left.'), findsOneWidget);
  });

  testWidgets('class view: the source keeps its scroll position per class when switching tabs', (tester) async {
    decompilation.source = DecompiledSourceEntity(
      entryName: 'x.class',
      engine: DecompilerEngine.vineflower,
      source: [for (var i = 0; i < 300; i++) 'int field$i;'].join('\n'),
      decompiledAt: DateTime.utc(2026, 12, 3),
    );
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    final scroll = find.byKey(const Key('source.scroll'));
    double offset() => tester.widget<SingleChildScrollView>(scroll).controller!.offset;
    Future<void> wheel(double dy) async {
      tester.binding.handlePointerEvent(
        PointerScrollEvent(position: tester.getCenter(scroll), scrollDelta: Offset(0, dy)),
      );
      await tester.pumpAndSettle();
    }

    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    await wheel(600);
    expect(offset(), 600);

    // Another class starts at the top and keeps its own position.
    await tap(tester, find.byKey(const Key('classView.tree.e:4')));
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    expect(offset(), 0);
    await wheel(200);

    await tap(tester, find.byKey(const Key('classView.tab.3')));
    expect(offset(), 600);
    // Also after visiting another sub-tab.
    await tap(tester, find.byKey(const Key('classView.sub.hex')));
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    expect(offset(), 600);
    await tap(tester, find.byKey(const Key('classView.tab.4')));
    expect(offset(), 200);
  });

  testWidgets('class view: Bytecode tab with a JDK (F5.2)', (tester) async {
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    await tap(tester, find.byKey(const Key('classView.sub.bytecode')));
    expect(find.byKey(const Key('bytecode.text')), findsOneWidget);
    expect(find.text('Disassembled with javap -c -p'), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
  });

  testWidgets('class view: no Bytecode tab without javap (a JRE)', (tester) async {
    java.runtime = const JavaRuntimeEntity(
      executable: '/usr/lib/jvm/jre-21/bin/java',
      home: '/usr/lib/jvm/jre-21',
      version: '21.0.5',
      feature: 21,
      hasJavap: false,
      source: JavaRuntimeSource.path,
    );
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    expect(find.byKey(const Key('classView.sub.source')), findsOneWidget);
    expect(find.byKey(const Key('classView.sub.bytecode')), findsNothing);
  });

  testWidgets('class view: a type link in the source opens the class as a tab (F5.3)', (tester) async {
    xref
      ..indexedArchives = {FakeInspectionRepo.coreSha}
      ..classDependencies = const [
        ClassDependencyEntity(
          className: 'com/acme/billing/Invoice',
          refCount: 1,
          resolution: ClassResolution.archive,
          archiveSha256: FakeInspectionRepo.coreSha,
          archivePath: FakeInspectionRepo.corePath,
          entryName: 'com/acme/billing/Invoice.class',
        ),
      ];
    decompilation.source = DecompiledSourceEntity(
      entryName: 'x.class',
      engine: DecompilerEngine.vineflower,
      source: 'package com.acme.billing;\nclass InvoiceService { Invoice invoice; }',
      decompiledAt: DateTime.utc(2026, 12, 3),
    );
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    final root = tester.widget<Text>(find.byKey(const Key('source.text'))).textSpan! as TextSpan;
    final link = root.children!.cast<TextSpan>().singleWhere((s) => s.recognizer != null);
    expect(link.text, 'Invoice');
    (link.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
    await tester.pumpAndSettle();
    // Same archive: opened as another tab, which becomes active.
    expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);
    final tab = find.ancestor(of: find.byKey(const Key('classView.tab.4')), matching: find.byType(Semantics));
    expect(tester.widget<Semantics>(tab.first).properties.selected, isTrue);
  });

  testWidgets('class view: a method in the source opens its usages; the info panel stays (F5.3)', (tester) async {
    xref
      ..indexedArchives = {FakeInspectionRepo.coreSha}
      ..memberReferenceList = const [
        MemberReferenceEntity(
          ownerClass: 'com/acme/core/Entity',
          kind: XrefMemberKind.method,
          name: 'save',
          descriptor: '()V',
          archiveSha256: 'core',
          archivePath: '/data/app.ear!/lib/core.jar',
          entryName: 'com/acme/core/Entity.class',
        ),
      ];
    decompilation.source = DecompiledSourceEntity(
      entryName: 'com/acme/billing/InvoiceService.class',
      engine: DecompilerEngine.vineflower,
      source:
          'package com.acme.billing;\n\npublic class InvoiceService {\n'
          '   public Invoice finalize(long id) {\n      this.entity.save();\n      return null;\n   }\n}\n',
      decompiledAt: DateTime.utc(2026, 12, 3),
    );
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    expect(find.byKey(const Key('classView.info')), findsOneWidget);

    TextSpan linkOf(String text) => (tester.widget<Text>(find.byKey(const Key('source.text'))).textSpan! as TextSpan)
        .children!
        .cast<TextSpan>()
        .singleWhere((s) => s.text == text && s.recognizer != null);

    // Declared here: the Usages tab of this class, with the method selected.
    (linkOf('finalize').recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('usages.target')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('usages.target')), matching: find.textContaining('finalize(long)')),
      findsWidgets,
    );
    expect(find.byKey(const Key('classView.info')), findsOneWidget);

    // Declared in another archive: a class view of that archive opens on the member's usages.
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    (linkOf('save').recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
    await tester.pumpAndSettle();
    final route = tester.widget<ClassView>(find.byType(ClassView)).route;
    expect((route.sha256, route.entryName), ('core', 'com/acme/core/Entity.class'));
    expect(route.usagesOf, (name: 'save', descriptor: '()V', isMethod: true));
  });

  testWidgets('class view: a call to a method of the class itself jumps to its declaration', (tester) async {
    xref.indexedArchives = {FakeInspectionRepo.coreSha};
    decompilation.source = DecompiledSourceEntity(
      entryName: 'com/acme/billing/InvoiceService.class',
      engine: DecompilerEngine.vineflower,
      source: [
        'package com.acme.billing;',
        '',
        'public class InvoiceService {',
        '   private Invoice finalize(long id) {',
        '      return null;',
        '   }',
        for (var i = 0; i < 300; i++) '   // filler $i',
        '   void run() {',
        '      this.finalize(1L);',
        '   }',
        '}',
      ].join('\n'),
      decompiledAt: DateTime.utc(2026, 12, 3),
    );
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    await tap(tester, find.byKey(const Key('classView.sub.source')));
    final scroll = find.byKey(const Key('source.scroll'));
    final controller = tester.widget<SingleChildScrollView>(scroll).controller!;
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();

    final links = (tester.widget<Text>(find.byKey(const Key('source.text'))).textSpan! as TextSpan).children!
        .cast<TextSpan>()
        .where((s) => s.text == 'finalize' && s.recognizer != null)
        .toList();
    expect(links, hasLength(2)); // declaration + call
    (links.last.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
    await tester.pump();
    await tester.pump();
    // Still the Source tab, scrolled up to the declaration, its line flashed.
    expect(find.byKey(const Key('usages.target')), findsNothing);
    expect(find.byKey(const Key('codeView.reveal')), findsOneWidget);
    expect(controller.offset, lessThan(100));
    await tester.pumpAndSettle();

    // The declaration itself still opens the usages.
    (links.first.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('usages.target')), findsOneWidget);
  });

  testWidgets('class view: a member of the info panel opens its declaration in the source, flashed', (tester) async {
    xref.indexedArchives = {FakeInspectionRepo.coreSha};
    final text = [
      'package com.acme.billing;',
      '',
      'public class InvoiceService {',
      '   private final InvoiceRepository repository;',
      '   public InvoiceService(InvoiceRepository repository) {',
      '      this.repository = repository;',
      '   }',
      for (var i = 0; i < 300; i++) '   // filler $i',
      '   public Invoice finalize(long id) {',
      '      return null;',
      '   }',
      '}',
    ].join('\n');
    decompilation.source = DecompiledSourceEntity(
      entryName: 'com/acme/billing/InvoiceService.class',
      engine: DecompilerEngine.vineflower,
      source: text,
      decompiledAt: DateTime.utc(2026, 12, 16),
    );
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    expect(find.byKey(const Key('classView.outline')), findsOneWidget);
    ScrollController controller() =>
        tester.widget<SingleChildScrollView>(find.byKey(const Key('source.scroll'))).controller!;

    // A method far down: the Source tab, scrolled to its declaration, the line flashed.
    await tester.tap(find.byKey(const Key(r'classView.member.finalize(J)Lcom/acme/billing/Invoice;')));
    await pumpUntilFlash(tester);
    expect(find.byKey(const Key('codeView.reveal')), findsOneWidget);
    expect(find.byKey(const Key('usages.target')), findsNothing);
    final reveal = tester.widget<SourceView>(find.byType(SourceView)).reveal!;
    expect(reveal.declaration, (name: 'finalize', descriptor: '(J)Lcom/acme/billing/Invoice;'));
    await tester.pumpAndSettle();
    expect(controller().offset, greaterThan(1000));

    // The constructor (not a member link) and a field: back up at the top.
    await tap(tester, find.byKey(const Key(r'classView.member.<init>(Lcom/acme/billing/InvoiceRepository;)V')));
    expect(controller().offset, lessThan(100));
    controller().jumpTo(controller().position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('classView.member.repositoryLcom/acme/billing/InvoiceRepository;')));
    await pumpUntilFlash(tester);
    expect(find.byKey(const Key('codeView.reveal')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(controller().offset, lessThan(100));

    // The declaration in the source still opens the usages.
    final link = (tester.widget<Text>(find.byKey(const Key('source.text'))).textSpan! as TextSpan).children!
        .cast<TextSpan>()
        .firstWhere((s) => s.text == 'finalize' && s.recognizer != null);
    (link.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('usages.target')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('class view: tabs that do not fit collapse into a three-dots menu', (tester) async {
    await pumpPage(
      tester,
      size: const Size(800, 700),
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    await tap(tester, find.byKey(const Key('classView.tree.e:3')));
    expect(find.byKey(const Key('classView.tabsMenu')), findsNothing);

    await tap(tester, find.byKey(const Key('classView.tree.e:4')));
    await tap(tester, find.byKey(const Key('classView.tree.e:5')));
    expect(find.byKey(const Key('classView.tabsMenu')), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    expect(tester.takeException(), isNull); // no RenderFlex overflow
    // The active tab stays visible, at least one other one is hidden.
    expect(find.byKey(const Key('classView.tab.5')), findsOneWidget);
    expect(
      find.byKey(const Key('classView.tab.3')).evaluate().length +
          find.byKey(const Key('classView.tab.4')).evaluate().length,
      lessThan(2),
    );

    // The menu lists every open class; picking a hidden one makes it visible.
    await tap(tester, find.byKey(const Key('classView.tabsMenu')));
    for (final i in [3, 4, 5]) {
      expect(find.byKey(Key('classView.tabMenu.$i')), findsOneWidget);
    }
    await tester.expectOverlayPortalsOwnSemanticsNodes(); // menu open
    final hidden = find.byKey(const Key('classView.tab.3')).evaluate().isEmpty ? 3 : 4;
    await tap(tester, find.byKey(Key('classView.tabMenu.$hidden')));
    expect(find.byKey(Key('classView.tab.$hidden')), findsOneWidget);

    // Closing tabs until they fit again removes the menu.
    await tap(tester, find.byKey(Key('classView.close.$hidden')));
    expect(find.byKey(const Key('classView.tabsMenu')), findsNothing);
  });

  testWidgets('class view: right-click on a tab closes others / left / right / all', (tester) async {
    await pumpPage(
      tester,
      stack: const [ClassViewRoute(sha256: FakeInspectionRepo.coreSha, path: FakeInspectionRepo.corePath)],
    );
    Future<void> openAll() async {
      for (final i in [3, 4, 5]) {
        await tap(tester, find.byKey(Key('classView.tree.e:$i')));
      }
    }

    Future<void> contextAction(int tab, String action) async {
      await tester.tap(find.byKey(Key('classView.tab.$tab')), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('classView.tabContext.$action.$tab')));
      await tester.pumpAndSettle();
    }

    List<int> openTabs() => [
      for (final i in [3, 4, 5])
        if (find.byKey(Key('classView.tab.$i')).evaluate().isNotEmpty) i,
    ];

    await openAll();
    // Nothing left of the first tab → disabled.
    await tester.tap(find.byKey(const Key('classView.tab.3')), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(tester.widget<MenuItemButton>(find.byKey(const Key('classView.tabContext.closeLeft.3'))).onPressed, isNull);
    await tester.expectOverlayPortalsOwnSemanticsNodes(); // context menu open
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await contextAction(4, 'closeRight'); // active 5 closed → 4 becomes active
    expect(openTabs(), [3, 4]);
    await contextAction(4, 'closeLeft');
    expect(openTabs(), [4]);

    await openAll();
    await contextAction(4, 'closeOthers');
    expect(openTabs(), [4]);

    await openAll();
    await contextAction(3, 'close');
    expect(openTabs(), [4, 5]);
    await contextAction(5, 'closeAll');
    expect(openTabs(), isEmpty);
    expect(find.text('Pick a class on the left.'), findsOneWidget);
  });

  testWidgets('class view on a narrow window hides tree and info panel', (tester) async {
    await pumpPage(
      tester,
      size: const Size(700, 700),
      stack: const [
        ClassViewRoute(
          sha256: FakeInspectionRepo.coreSha,
          path: FakeInspectionRepo.corePath,
          entry: FakeInspectionRepo.classEntry,
        ),
      ],
    );
    expect(find.byKey(const Key('classView.tree.list')), findsNothing);
    expect(find.byKey(const Key('classView.info')), findsNothing);
    expect(find.byKey(const Key('classView.outline')), findsOneWidget);
    await tester.expectOverlayPortalsOwnSemanticsNodes();
    expect(tester.takeException(), isNull);
  });

  testWidgets('entry view: text and hex, truncation note', (tester) async {
    repo.readTotalSize = 100000;
    await pumpPage(
      tester,
      stack: const [
        EntryRoute(
          sha256: FakeInspectionRepo.coreSha,
          path: FakeInspectionRepo.corePath,
          entry: FakeInspectionRepo.textEntry,
        ),
      ],
    );
    expect(find.textContaining('Manifest-Version: 1.0'), findsOneWidget);
    expect(find.byKey(const Key('entry.truncated')), findsOneWidget);
    await tap(tester, find.byKey(const Key('entry.hex')));
    expect(find.byType(HexView), findsOneWidget);
    await tap(tester, find.byKey(const Key('entry.text')));
    expect(find.byKey(const Key('entry.textView')), findsOneWidget);
  });

  testWidgets('errors are shown inline with retry', (tester) async {
    repo.failWith = const ArchiveChanged(archivePath: FakeInspectionRepo.corePath);
    await pumpPage(tester, stack: const [_core]);
    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.textContaining('has changed since the last scan'), findsOneWidget);
  });

  test('route names', () {
    expect(ArchivesRoute.nameOf('/'), '/');
  });

  group('decompile archive (F4.3)', () {
    testWidgets('runs a batch job for this archive with progress and cancel', (tester) async {
      decompilation.release = Completer<void>();
      await pumpPage(tester, stack: const [_core]);

      await tester.tap(find.byKey(const Key('archive.decompile')));
      await tester.pump();
      expect(find.byKey(const Key('archive.decompile.running')), findsOneWidget);
      expect(find.text('120 / 480'), findsOneWidget);
      expect(decompilation.calls, contains('batch:${FakeInspectionRepo.coreSha}'));

      await tester.tap(find.byKey(const Key('archive.decompile.cancel')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('archive.decompile')), findsOneWidget);
      expect(find.text('The decompilation was cancelled. Classes decompiled so far are kept.'), findsOneWidget);
    });

    testWidgets('a job for another archive disables the button with a reason', (tester) async {
      decompilation.release = Completer<void>();
      await pumpPage(tester, stack: const [_core]);
      final container = ProviderScope.containerOf(tester.element(find.byType(ArchivesPage)));
      unawaited(container.read(decompileJobProvider.notifier).start(sha256: 'other'));
      await tester.pump();

      expect(tester.widget<OutlinedButton>(find.byKey(const Key('archive.decompile'))).onPressed, isNull);
      expect(find.byTooltip('Another job is running.'), findsOneWidget);
      decompilation.release!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a failing run is shown as a SnackBar', (tester) async {
      decompilation.failure = const JavaTooOld(foundVersion: 11, requiredVersion: 17);
      await pumpPage(tester, stack: const [_core]);
      await tap(tester, find.byKey(const Key('archive.decompile')));
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('cross-references (F6)', () {
    const classRoute = ClassViewRoute(
      sha256: FakeInspectionRepo.coreSha,
      path: FakeInspectionRepo.corePath,
      entryName: 'com/acme/billing/InvoiceService.class',
    );

    /// core (this archive) → util, web → core.
    FakeXrefRepo indexedCore() => FakeXrefRepo(
      summary: FakeXrefRepo.doneSummary,
      graph: DependencyGraph(
        nodes: const [
          ArchiveNodeEntity(
            sha256: FakeInspectionRepo.coreSha,
            path: FakeInspectionRepo.corePath,
            kind: 'jar',
            classCount: 3,
            unresolvedCount: 2,
          ),
          FakeXrefRepo.util,
          FakeXrefRepo.web,
        ],
        edges: const [
          DependencyEdgeEntity(fromSha256: FakeInspectionRepo.coreSha, toSha256: 'util', refCount: 4, classCount: 1),
          DependencyEdgeEntity(fromSha256: 'web', toSha256: FakeInspectionRepo.coreSha, refCount: 9, classCount: 2),
        ],
      ),
      indexedArchives: {FakeInspectionRepo.coreSha},
    );

    testWidgets('a class route with an entry name opens that class', (tester) async {
      await pumpPage(tester, stack: const [classRoute]);
      expect(find.byKey(const Key('classView.tab.3')), findsOneWidget);
      expect(find.byKey(const Key('classView.outline')), findsOneWidget);
    });

    testWidgets('Usages without an index offers to build one', (tester) async {
      await pumpPage(tester, stack: const [classRoute]);
      await tap(tester, find.byKey(const Key('classView.sub.usages')));
      expect(find.byKey(const Key('usages.notIndexed')), findsOneWidget);

      await tap(tester, find.byKey(const Key('xref.build')));
      expect(xref.calls, contains('index'));
    });

    testWidgets('Usages lists users and used classes; a member picked as target narrows it', (tester) async {
      xref = indexedCore();
      await pumpPage(tester, stack: const [classRoute]);
      await tap(tester, find.byKey(const Key('classView.sub.usages')));
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));

      expect(find.byKey(const Key('usages.usedBy.0')), findsOneWidget);
      expect(find.byKey(const Key('usages.usedBy.1')), findsOneWidget);
      expect(find.byKey(const Key('usages.uses.3')), findsOneWidget);
      expect(find.textContaining('Controller', findRichText: true), findsOneWidget);
      expect(xref.calls, contains('usedBy com/acme/billing/InvoiceService '));
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      await pickFinalizeUsages(tester);
      expect(find.byKey(const Key('usages.uses')), findsNothing);
      expect(find.textContaining('Plugin', findRichText: true), findsOneWidget);
      expect(xref.calls, contains('usedBy com/acme/billing/InvoiceService finalize'));

      // Back to the class itself via the picker.
      await tap(tester, find.byKey(const Key('usages.target')));
      await tap(tester, find.byKey(const Key('usages.target.0')).last);
      expect(find.byKey(const Key('usages.uses')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a usage in another archive opens that class on top of the stack', (tester) async {
      xref = indexedCore();
      await pumpPage(tester, stack: const [classRoute]);
      await tap(tester, find.byKey(const Key('classView.sub.usages')));
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));
      await tap(tester, find.byKey(const Key('usages.usedBy.0')));
      // Pushed on top of the class we came from.
      expect(tester.widget<ArchivesPage>(find.byType(ArchivesPage)).stack, hasLength(2));
      expect(find.byKey(const Key('classView.tab.3')), findsNothing);
    });

    testWidgets('a member user opens on its Source tab at the use: here as a tab, else on top of the stack', (
      tester,
    ) async {
      const finalize = XrefTarget.ofMember(
        'com/acme/billing/InvoiceService',
        kind: XrefMemberKind.method,
        name: 'finalize',
        descriptor: '(J)Lcom/acme/billing/Invoice;',
      );
      xref = indexedCore()
        ..memberUsageList = [
          const ClassUsageEntity(
            archiveSha256: FakeInspectionRepo.coreSha,
            archivePath: FakeInspectionRepo.corePath,
            entryName: 'com/acme/billing/Invoice.class',
            className: 'com/acme/billing/Invoice',
          ),
          ...FakeXrefRepo.memberUsages,
        ];
      await pumpPage(tester, stack: const [classRoute]);
      await pickFinalizeUsages(tester);
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));

      // Same archive: the user opens as a tab on its Source tab, asked to reveal the member.
      await tap(tester, find.byKey(const Key('usages.usedBy.0')));
      expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);
      final source = tester.widget<SourceView>(find.byType(SourceView));
      expect(source.entry.name, 'com/acme/billing/Invoice.class');
      expect(source.reveal!.target, finalize);

      // Another tab and back: no second reveal.
      await tap(tester, find.byKey(const Key('classView.sub.outline')));
      await tap(tester, find.byKey(const Key('classView.sub.source')));
      expect(tester.widget<SourceView>(find.byType(SourceView)).reveal, isNull);

      // Another archive (the class itself this time): a class view on top of the stack, opening the user at the use.
      await tap(tester, find.byKey(const Key('classView.tab.3')));
      await tap(tester, find.byKey(const Key('classView.sub.usages')));
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));
      await tap(tester, find.byKey(const Key('usages.usedBy.0')));
      final pushed = tester.widget<ClassView>(find.byType(ClassView)).route;
      expect(pushed.sha256, 'web');
      expect(pushed.entryName, 'WEB-INF/classes/com/acme/web/Controller.class');
      expect(pushed.revealUsageOf, const XrefTarget.ofClass('com/acme/billing/InvoiceService'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a member used exactly once opens that use directly; used more often: the usages with counts', (
      tester,
    ) async {
      const finalize = XrefTarget.ofMember(
        'com/acme/billing/InvoiceService',
        kind: XrefMemberKind.method,
        name: 'finalize',
        descriptor: '(J)Lcom/acme/billing/Invoice;',
      );
      const sameArchive = ClassUsageEntity(
        archiveSha256: FakeInspectionRepo.coreSha,
        archivePath: FakeInspectionRepo.corePath,
        entryName: 'com/acme/billing/Invoice.class',
        className: 'com/acme/billing/Invoice',
      );
      xref = indexedCore()..memberUsageList = [sameArchive];
      decompilation.source = DecompiledSourceEntity(
        entryName: 'com/acme/billing/InvoiceService.class',
        engine: DecompilerEngine.vineflower,
        source: 'package com.acme.billing;\n\npublic class InvoiceService {\n   public Invoice finalize(long id) {\n      return null;\n   }\n}\n',
        decompiledAt: DateTime.utc(2026, 12, 3),
      );
      // The method's declaration in the source (the member link that opens its usages).
      Future<void> clickDeclaration() async {
        await tap(tester, find.byKey(const Key('classView.sub.source')));
        final link = (tester.widget<Text>(find.byKey(const Key('source.text'))).textSpan! as TextSpan).children!
            .cast<TextSpan>()
            .firstWhere((s) => s.text == 'finalize' && s.recognizer != null);
        (link.recognizer! as TapGestureRecognizer).onTapUp!(TapUpDetails(kind: PointerDeviceKind.mouse));
        await tester.pumpAndSettle();
      }

      await pumpPage(tester, stack: const [classRoute]);

      // User in this archive: its tab on the Source tab at the use.
      await clickDeclaration();
      expect(find.byKey(const Key('usages.target')), findsNothing);
      expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);
      final source = tester.widget<SourceView>(find.byType(SourceView));
      expect(source.entry.name, 'com/acme/billing/Invoice.class');
      expect(source.reveal!.target, finalize);

      // User in another archive: a class view of it on top of the stack, at the use.
      xref.memberUsageList = [FakeXrefRepo.memberUsages.first];
      await tap(tester, find.byKey(const Key('classView.tab.3')));
      await clickDeclaration();
      final pushed = tester.widget<ClassView>(find.byType(ClassView)).route;
      expect((pushed.sha256, pushed.entryName), ('plugin', 'com/acme/plugin/Plugin.class'));
      expect(pushed.revealUsageOf, finalize);

      // No users: the (empty) usages as before.
      final page = tester.widget<ArchivesPage>(find.byType(ArchivesPage));
      page.onStackChanged(page.stack.sublist(0, page.stack.length - 1));
      await tester.pumpAndSettle();
      xref.memberUsageList = const [];
      await tap(tester, find.byKey(const Key('classView.tab.3')));
      await clickDeclaration();
      expect(find.byKey(const Key('usages.target')), findsOneWidget);

      // One class using it several times: the usages, with the count, not a jump.
      xref.memberUsageList = const [
        ClassUsageEntity(
          archiveSha256: FakeInspectionRepo.coreSha,
          archivePath: FakeInspectionRepo.corePath,
          entryName: 'com/acme/billing/Invoice.class',
          className: 'com/acme/billing/Invoice',
          useCount: 3,
        ),
      ];
      await clickDeclaration();
      expect(find.byKey(const Key('usages.target')), findsOneWidget);
      expect(find.byKey(const Key('classView.tab.4')), findsNothing);
      expect(find.textContaining('3 uses'), findsOneWidget); // graph node detail
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));
      expect(tester.widget<Text>(find.byKey(const Key('usages.usedBy.0.detail'))).data, '3 uses');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a usage row expands into its individual uses; each opens there and the source steps through them', (
      tester,
    ) async {
      xref = indexedCore()
        ..memberUsageList = const [
          ClassUsageEntity(
            archiveSha256: FakeInspectionRepo.coreSha,
            archivePath: FakeInspectionRepo.corePath,
            entryName: 'com/acme/billing/Invoice.class',
            className: 'com/acme/billing/Invoice',
            useCount: 3,
          ),
        ];
      decompilation.source = DecompiledSourceEntity(
        entryName: 'com/acme/billing/Invoice.class',
        engine: DecompilerEngine.vineflower,
        source: [
          'package com.acme.billing;',
          'class Invoice {',
          '   void a(InvoiceService s) { s.finalize(1L); }',
          '   void b(InvoiceService s) {',
          '      s.finalize(2L);',
          '   }',
          '   void c(InvoiceService s) { s.finalize(3L); }',
          '}',
        ].join('\n'),
        decompiledAt: DateTime.utc(2026, 12, 3),
      );
      await pumpPage(tester, stack: const [classRoute]);
      await pickFinalizeUsages(tester);
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));

      await tap(tester, find.byKey(const Key('usages.usedBy.0.expand')));
      String siteText(int j) => tester
          .widgetList<Text>(
            find.descendant(of: find.byKey(Key('usages.usedBy.0.site.$j')), matching: find.byType(Text)),
          )
          .map((t) => t.data)
          .join(' | ');
      expect(siteText(0), 'Line 3 | void a(InvoiceService s) { s.finalize(1L); }');
      expect(siteText(1), 'Line 5 | s.finalize(2L);');
      expect(siteText(2), 'Line 7 | void c(InvoiceService s) { s.finalize(3L); }');
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      // The second use: the class on its Source tab at that use, the bar says where it is.
      await tap(tester, find.byKey(const Key('usages.usedBy.0.site.1')));
      expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);
      String label() => tester.widget<Text>(find.byKey(const Key('source.uses.label'))).data!;
      expect(label(), 'Use 2 of 3 · finalize');
      final source = tester.widget<SourceView>(find.byType(SourceView)).reveal!;
      expect(source.range!.start, decompilation.source.source!.indexOf('finalize(2L)'));

      await tap(tester, find.byKey(const Key('source.uses.next')));
      expect(label(), 'Use 3 of 3 · finalize');
      await tap(tester, find.byKey(const Key('source.uses.next'))); // wraps around
      expect(label(), 'Use 1 of 3 · finalize');
      await tap(tester, find.byKey(const Key('source.uses.previous')));
      expect(label(), 'Use 3 of 3 · finalize');

      await tap(tester, find.byKey(const Key('source.uses.close')));
      expect(find.byKey(const Key('source.uses')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a narrow Usages view stacks both lists', (tester) async {
      xref = indexedCore();
      await pumpPage(tester, stack: const [classRoute], size: const Size(700, 700));
      await tap(tester, find.byKey(const Key('classView.sub.usages')));
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));
      expect(find.byKey(const Key('usages.usedBy')), findsOneWidget);
      expect(find.byKey(const Key('usages.uses')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('archive Dependencies list: both directions, unresolved classes, open an archive', (tester) async {
      xref = indexedCore();
      await pumpPage(tester, stack: const [_core]);
      await tap(tester, find.byKey(const Key('archive.tab.dependencies')));
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));

      expect(find.byKey(const Key('archive.dependencies.dependsOn.util')), findsOneWidget);
      expect(find.byKey(const Key('archive.dependencies.usedBy.web')), findsOneWidget);
      expect(find.byKey(const Key('unresolved')), findsOneWidget);
      expect(find.byKey(const Key('unresolved.javax/servlet/Servlet')), findsOneWidget);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      await tap(tester, find.byKey(const Key('archive.dependencies.dependsOn.util')));
      expect(find.byWidgetPredicate((w) => w is ArchiveDetailView && w.route.sha256 == 'util'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('archive Dependencies list puts "used by" where the graph does (left / first)', (tester) async {
      xref = indexedCore();
      Offset topLeft(String id) => tester.getTopLeft(find.byKey(Key('archive.dependencies.$id')));

      await pumpPage(tester, stack: const [_core]);
      await tap(tester, find.byKey(const Key('archive.tab.dependencies')));
      final graphUser = tester.getCenter(find.byKey(const Key('archive.dependencies.graph.usedBy.web')));
      final graphFocus = tester.getCenter(find.byKey(const Key('archive.dependencies.graph.focus')));
      expect(graphUser.dx, lessThan(graphFocus.dx));

      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));
      expect(topLeft('usedBy').dx, lessThan(topLeft('dependsOn').dx));
      expect(topLeft('usedBy').dy, topLeft('dependsOn').dy);

      await pumpPage(tester, stack: const [_core], size: const Size(800, 900));
      await tap(tester, find.byKey(const Key('archive.tab.dependencies')));
      await tapDirect(tester, find.byKey(const Key('dependencyView.list')));
      expect(topLeft('usedBy').dy, lessThan(topLeft('dependsOn').dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('archive Dependencies tab shows a graph by default', (tester) async {
      xref = indexedCore();
      await pumpPage(tester, stack: const [_core]);
      await tap(tester, find.byKey(const Key('archive.tab.dependencies')));

      expect(find.byKey(const Key('archive.dependencies.graph')), findsOneWidget);
      expect(find.byKey(const Key('archive.dependencies.list')), findsNothing);
      expect(find.byKey(const Key('archive.dependencies.graph.focus')), findsOneWidget);
      expect(find.byKey(const Key('archive.dependencies.graph.usedBy.web')), findsOneWidget);
      expect(find.byKey(const Key('archive.dependencies.graph.dependsOn.util')), findsOneWidget);
      expect(find.byKey(const Key('archive.dependencies.graph.unresolved')), findsOneWidget);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      // The unresolved node switches to the lists, where the classes are listed.
      await tapDirect(tester, find.byKey(const Key('archive.dependencies.graph.unresolved')));
      expect(find.byKey(const Key('archive.dependencies.list')), findsOneWidget);
      expect(find.byKey(const Key('unresolved.javax/servlet/Servlet')), findsOneWidget);

      await tapDirect(tester, find.byKey(const Key('dependencyView.graph')));
      await tapDirect(tester, find.byKey(const Key('archive.dependencies.graph.dependsOn.util')));
      expect(find.byWidgetPredicate((w) => w is ArchiveDetailView && w.route.sha256 == 'util'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Usages shows a graph by default: users, used classes, JDK as one node', (tester) async {
      xref = indexedCore();
      await pumpPage(tester, stack: const [classRoute]);
      await tap(tester, find.byKey(const Key('classView.sub.usages')));

      expect(find.byKey(const Key('usages.graph')), findsOneWidget);
      expect(find.byKey(const Key('usages.graph.focus')), findsOneWidget);
      expect(find.byKey(const Key('usages.graph.usedBy.1')), findsOneWidget);
      // In archives (most referenced first), then unresolved; JDK classes as one node.
      expect(find.byKey(const Key('usages.graph.uses.2')), findsOneWidget);
      expect(find.byKey(const Key('usages.graph.uses.3')), findsNothing);
      expect(find.byKey(const Key('usages.graph.platform')), findsOneWidget);
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      // A member: only its users.
      await pickFinalizeUsages(tester);
      expect(find.byKey(const Key('usages.graph.usedBy.0')), findsOneWidget);
      expect(find.byKey(const Key('usages.graph.uses.0')), findsNothing);
      expect(find.textContaining('Plugin'), findsWidgets);

      await tap(tester, find.byKey(const Key('usages.graph.usedBy.0')));
      expect(tester.widget<ArchivesPage>(find.byType(ArchivesPage)).stack, hasLength(2));
      expect(find.byKey(const Key('classView.tab.3')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a user node of the Usages graph expands into its individual uses, like its list row', (tester) async {
      xref = indexedCore()
        ..memberUsageList = [
          const ClassUsageEntity(
            archiveSha256: FakeInspectionRepo.coreSha,
            archivePath: FakeInspectionRepo.corePath,
            entryName: 'com/acme/billing/Invoice.class',
            className: 'com/acme/billing/Invoice',
            useCount: 3,
          ),
          FakeXrefRepo.memberUsages.first,
        ];
      decompilation.source = DecompiledSourceEntity(
        entryName: 'com/acme/billing/Invoice.class',
        engine: DecompilerEngine.vineflower,
        source: [
          'package com.acme.billing;',
          'class Invoice {',
          '   void a(InvoiceService s) { s.finalize(1L); }',
          '   void b(InvoiceService s) {',
          '      s.finalize(2L);',
          '   }',
          '   void c(InvoiceService s) { s.finalize(3L); }',
          '}',
        ].join('\n'),
        decompiledAt: DateTime.utc(2026, 12, 16),
      );
      await pumpPage(tester, stack: const [classRoute]);
      await pickFinalizeUsages(tester);
      expect(find.byKey(const Key('usages.graph')), findsOneWidget);
      final secondTop = tester.getTopLeft(find.byKey(const Key('usages.graph.usedBy.1'))).dy;
      expect(find.byKey(const Key('usages.graph.usedBy.0.site')), findsNothing);

      await tapDirect(tester, find.byKey(const Key('usages.graph.usedBy.0.expand')));
      String siteText(int j) => tester
          .widgetList<Text>(
            find.descendant(of: find.byKey(Key('usages.graph.usedBy.0.site.$j')), matching: find.byType(Text)),
          )
          .map((t) => t.data)
          .join(' | ');
      expect(siteText(0), 'Line 3 | void a(InvoiceService s) { s.finalize(1L); }');
      expect(siteText(1), 'Line 5 | s.finalize(2L);');
      expect(siteText(2), 'Line 7 | void c(InvoiceService s) { s.finalize(3L); }');
      // The node below moves down to make room; the uses sit between the two.
      final secondTopExpanded = tester.getTopLeft(find.byKey(const Key('usages.graph.usedBy.1'))).dy;
      expect(secondTopExpanded, greaterThan(secondTop));
      expect(
        tester.getBottomLeft(find.byKey(const Key('usages.graph.usedBy.0.site'))).dy,
        lessThanOrEqualTo(secondTopExpanded),
      );
      await tester.expectOverlayPortalsOwnSemanticsNodes();

      // Collapsing hides them again.
      await tapDirect(tester, find.byKey(const Key('usages.graph.usedBy.0.expand')));
      expect(find.byKey(const Key('usages.graph.usedBy.0.site')), findsNothing);
      expect(tester.getTopLeft(find.byKey(const Key('usages.graph.usedBy.1'))).dy, secondTop);

      // A use opens the class on its Source tab at that use.
      await tapDirect(tester, find.byKey(const Key('usages.graph.usedBy.0.expand')));
      await tapDirect(tester, find.byKey(const Key('usages.graph.usedBy.0.site.1')));
      expect(find.byKey(const Key('classView.tab.4')), findsOneWidget);
      final reveal = tester.widget<SourceView>(find.byType(SourceView)).reveal!;
      expect(reveal.range!.start, decompilation.source.source!.indexOf('finalize(2L)'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a narrow Usages graph does not overflow', (tester) async {
      xref = indexedCore();
      await pumpPage(tester, stack: const [classRoute], size: const Size(700, 700));
      await tap(tester, find.byKey(const Key('classView.sub.usages')));
      expect(find.byKey(const Key('usages.graph')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('archive Dependencies tab without an index offers to build one', (tester) async {
      await pumpPage(tester, stack: const [_core]);
      await tap(tester, find.byKey(const Key('archive.tab.dependencies')));
      expect(find.byKey(const Key('archive.dependencies.notIndexed')), findsOneWidget);
      expect(find.byKey(const Key('xref.build')), findsOneWidget);
    });
  });
}
