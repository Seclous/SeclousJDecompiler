import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/workspace/data/workspace_repo_impl.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/workspace/create_workspace_dialog.dart';

import '../../helpers/fake_path_picker.dart';
import '../../helpers/fake_workspace_repo.dart';
import '../../helpers/overlay_semantics.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeWorkspaceRepo repo;
  late FakePathPicker picker;
  bool? result;

  setUp(() {
    repo = FakeWorkspaceRepo();
    picker = FakePathPicker();
    result = null;
  });

  /// Pumps a button that opens the dialog, and opens it.
  Future<void> openDialog(WidgetTester tester, {ThemeMode themeMode = ThemeMode.light, Locale? locale}) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpScreen(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await showCreateWorkspaceDialog(context),
            child: const Text('open dialog'),
          ),
        ),
      ),
      overrides: [
        ...await defaultTestOverrides(),
        workspaceRepoProvider.overrideWithValue(repo),
        pathPickerProvider.overrideWithValue(picker),
      ],
      themeMode: themeMode,
      locale: locale ?? const Locale('en'),
    );
    await tester.tap(find.text('open dialog'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Key key) async {
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
  }

  FilledButton createButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const Key('createWorkspace.create')));

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('renders in ${themeMode.name} / ${locale.languageCode}', (tester) async {
        await openDialog(tester, themeMode: themeMode, locale: locale);
        expect(find.text(locale.languageCode == 'de' ? 'Neuer Arbeitsbereich' : 'New workspace'), findsOneWidget);
        await tester.expectOverlayPortalsOwnSemanticsNodes();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Create is enabled once a directory is chosen; the name follows the directory', (tester) async {
    await openDialog(tester);
    expect(createButton(tester).onPressed, isNull);

    picker.directories.add('/analysis/acme');
    await tap(tester, const Key('createWorkspace.browse'));

    expect(find.text('/analysis/acme'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('createWorkspace.name'))).controller!.text, 'acme');
    expect(createButton(tester).onPressed, isNotNull);

    // Choosing another directory updates a name that wasn't edited …
    picker.directories.add('/analysis/beta');
    await tap(tester, const Key('createWorkspace.browse'));
    expect(tester.widget<TextField>(find.byKey(const Key('createWorkspace.name'))).controller!.text, 'beta');

    // … but keeps one the user typed.
    await tester.enterText(find.byKey(const Key('createWorkspace.name')), 'My analysis');
    picker.directories.add('/analysis/gamma');
    await tap(tester, const Key('createWorkspace.browse'));
    expect(tester.widget<TextField>(find.byKey(const Key('createWorkspace.name'))).controller!.text, 'My analysis');

    // A blank name disables Create.
    await tester.enterText(find.byKey(const Key('createWorkspace.name')), '  ');
    await tester.pump();
    expect(createButton(tester).onPressed, isNull);
  });

  testWidgets('creates the workspace with the chosen inputs and closes', (tester) async {
    await openDialog(tester);
    picker.directories.addAll(['/analysis/acme', '/data/inputs']);
    picker.files.add(['/data/app.ear', '/data/lib.jar']);

    await tap(tester, const Key('createWorkspace.browse'));
    await tap(tester, const Key('createWorkspace.addFolder'));
    await tap(tester, const Key('createWorkspace.addFiles'));
    expect(find.text('/data/inputs'), findsOneWidget);
    expect(find.text('/data/lib.jar'), findsOneWidget);

    // Remove one again.
    await tester.tap(find.byTooltip('Remove input').last);
    await tester.pumpAndSettle();
    expect(find.text('/data/lib.jar'), findsNothing);

    await tap(tester, const Key('createWorkspace.create'));

    expect(find.byType(AlertDialog), findsNothing);
    expect(result, isTrue);
    expect(repo.current?.name, 'acme');
    expect(repo.current?.inputs.map((i) => i.path), ['/data/inputs', '/data/app.ear']);
    final container = ProviderScope.containerOf(tester.element(find.text('open dialog')));
    expect(container.read(workspaceProvider).value?.path, '/analysis/acme');
  });

  testWidgets('an error is shown inside the dialog, which stays open', (tester) async {
    await openDialog(tester);
    picker.directories.add('/analysis/full');
    await tap(tester, const Key('createWorkspace.browse'));
    repo.failNext = const WorkspaceDirectoryNotEmpty(workspacePath: '/analysis/full');

    await tap(tester, const Key('createWorkspace.create'));

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('/analysis/full is not empty'), findsOneWidget);
    expect(createButton(tester).onPressed, isNotNull); // can retry

    // Choosing another directory clears the error.
    picker.directories.add('/analysis/empty');
    await tap(tester, const Key('createWorkspace.browse'));
    expect(find.textContaining('is not empty'), findsNothing);
  });

  testWidgets('Cancel closes without creating', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(result, isFalse);
    expect(repo.calls, isEmpty);
  });
}
