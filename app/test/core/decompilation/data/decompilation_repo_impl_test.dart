import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/decompilation/data/decompilation_repo_impl.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompilation_usecases.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompile_progress_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompilation_service.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompiler_client.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

import '../../../helpers/fake_decompiler_client.dart';

void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late FakeDecompilerClient client;
  late DecompilationRepoImpl repo;
  late String javaHome;
  late String appSha;

  /// `java -version` output per fake executable.
  final versions = <String, String>{};

  String exe(String name) => Platform.isWindows ? '$name.exe' : name;

  String fakeJava(String name, String version) {
    final bin = Directory(p.join(temp.path, name, 'bin'))..createSync(recursive: true);
    final java = File(p.join(bin.path, exe('java')))..writeAsStringSync('');
    versions[java.path] = version;
    return p.join(temp.path, name);
  }

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('decompilation_repo_test_');
    versions.clear();
    javaHome = fakeJava('jdk21', '21.0.5');
    final inputs = Directory(p.join(temp.path, 'inputs'))..createSync();
    final app = File(p.join('test', 'fixtures', 'decompile', 'acme-app.jar')).copySync(p.join(inputs.path, 'app.jar'));
    File(p.join('test', 'fixtures', 'decompile', 'acme-model.jar')).copySync(p.join(inputs.path, 'model.jar'));

    store = WorkspaceStoreService();
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [inputs.path]);
    await ScanService(store).scan(onProgress: (_) {});
    appSha = (await store.database!.select(store.database!.archives).get())
        .firstWhere((a) => a.size == app.lengthSync())
        .sha256;

    client = FakeDecompilerClient();
    final java = JavaRuntimeService(
      environment: const {'PATH': ''},
      run: (executable, arguments) async {
        final version = versions[executable];
        return ProcessResult(0, version == null ? 1 : 0, '', 'openjdk version "$version" 2026-01-01');
      },
    );
    repo = DecompilationRepoImpl(DecompilationService(store, InspectionService(store), client), java);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('decompiles a class with the configured Java and maps the result', () async {
    final source = await DecompileClassUseCase(repo)
        .call(appSha, r'com/acme/app/Invoice$Line.class', javaPath: javaHome);

    expect(
      (source.entryName, source.engine, source.failed),
      ('com/acme/app/Invoice.class', DecompilerEngine.vineflower, false),
    );
    expect(source.source, '// vineflower com/acme/app/Invoice');

    await DecompileClassUseCase(repo).call(appSha, 'com/acme/app/Invoice.class', javaPath: javaHome, force: true);
    expect(client.requests, hasLength(2));
  });

  test('maps the CFR fallback and a failure of both engines', () async {
    client.respond = (r, _) async {
      if (r.engine == DecompilerEngineIn.vineflower) throw const BridgeRequestException('vf');
      return '// cfr';
    };
    final cfr = await repo.decompileClass(appSha, 'com/acme/app/Invoice.class', javaPath: javaHome);
    expect((cfr.engine, cfr.source, cfr.error), (DecompilerEngine.cfr, '// cfr', 'Vineflower: vf'));

    client.respond = (r, _) async => throw BridgeRequestException('${r.engine.name} failed');
    final none = await repo.decompileClass(appSha, 'com/acme/app/Invoice.class', javaPath: javaHome, force: true);
    expect((none.engine, none.source, none.failed), (DecompilerEngine.none, null, true));
  });

  test('Java is detected first: none or too old → AppException, the bridge is not asked', () async {
    await expectLater(
      repo.decompileClass(appSha, 'com/acme/app/Invoice.class', javaPath: p.join(temp.path, 'missing')),
      throwsA(isA<JavaNotFound>()),
    );
    final old = fakeJava('jdk11', '11.0.21');
    await expectLater(
      repo.decompileArchives(onProgress: (_) {}, javaPath: old),
      throwsA(isA<JavaTooOld>().having((e) => e.foundVersion, 'found', 11)),
    );
    expect(client.requests, isEmpty);
  });

  test('a bridge that cannot start is DecompilerUnavailable', () async {
    client.respond = (_, _) async => throw const BridgeStartException('no jar');
    await expectLater(
      repo.decompileClass(appSha, 'com/acme/app/Invoice.class', javaPath: javaHome),
      throwsA(isA<DecompilerUnavailable>()),
    );
    await expectLater(
      repo.decompileArchives(onProgress: (_) {}, javaPath: javaHome),
      throwsA(isA<DecompilerUnavailable>()),
    );
  });

  test('a batch run maps progress; the summary reflects it', () async {
    expect((await LoadDecompilationSummaryUseCase(repo).call()).hasPending, isTrue);

    final progress = <DecompileProgressEntity>[];
    expect(await DecompileArchivesUseCase(repo).call(onProgress: progress.add, javaPath: javaHome), isTrue);
    expect(progress.last.fraction, 1);
    expect(progress.last.archivesTotal, 2);

    final summary = await repo.loadSummary();
    expect((summary.archiveCount, summary.decompiledArchiveCount, summary.hasPending), (2, 2, false));
    expect((summary.classCount, summary.fallbackCount, summary.failedCount), (2, 0, 0));
  });
}
