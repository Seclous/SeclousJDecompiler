import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/bytecode/data/bytecode_repo_impl.dart';
import 'package:seclous_jdecompiler/core/bytecode/domain/bytecode_usecases.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_service.dart';
import 'package:seclous_jdecompiler/services/java/javap_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late InspectionService inspection;
  late String appSha;
  late int invoiceIndex;
  final started = <(String, List<String>)>[];

  String exe(String name) => Platform.isWindows ? '$name.exe' : name;

  /// A fake Java home with `java` (and `javap` for a JDK); detection only runs `java -version` (faked).
  String fakeJava(String name, {required bool jdk}) {
    final bin = Directory(p.join(temp.path, name, 'bin'))..createSync(recursive: true);
    File(p.join(bin.path, exe('java'))).writeAsStringSync('');
    if (jdk) File(p.join(bin.path, exe('javap'))).writeAsStringSync('');
    return p.join(temp.path, name);
  }

  BytecodeRepoImpl repo() => BytecodeRepoImpl(
    JavapService(
      store,
      inspection,
      start: (executable, arguments) async {
        started.add((executable, arguments));
        // Stand-in for javap: prints a fixed line.
        return Process.start(Platform.isWindows ? 'cmd' : 'sh', [
          if (Platform.isWindows) ...['/c', 'echo javap-output'] else ...['-c', 'echo javap-output'],
        ]);
      },
    ),
    JavaRuntimeService(
      environment: const {'PATH': ''},
      run: (executable, arguments) async => ProcessResult(0, 0, '', 'openjdk version "21.0.5" 2026-01-01'),
    ),
  );

  setUp(() async {
    started.clear();
    temp = await Directory.systemTemp.createTemp('bytecode_repo_test_');
    final inputs = Directory(p.join(temp.path, 'inputs'))..createSync();
    File(p.join('test', 'fixtures', 'decompile', 'acme-app.jar')).copySync(p.join(inputs.path, 'app.jar'));
    store = WorkspaceStoreService();
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [inputs.path]);
    await ScanService(store).scan(onProgress: (_) {});
    inspection = InspectionService(store);
    appSha = (await store.database!.select(store.database!.archives).getSingle()).sha256;
    invoiceIndex = (await inspection.loadContent(appSha)).entries
        .firstWhere((e) => e.name == 'com/acme/app/Invoice.class')
        .index;
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('runs the javap next to the configured java', () async {
    final home = fakeJava('jdk', jdk: true);
    final output = await DisassembleClassUseCase(repo())
        .call(appSha, invoiceIndex, 'com/acme/app/Invoice.class', javaPath: home);
    expect(output.trim(), 'javap-output');
    expect(started.single.$1, p.join(home, 'bin', exe('javap')));
    expect(started.single.$2, containsAllInOrder(['-c', '-p']));
    expect(started.single.$2.last, endsWith('Class.class'));
  });

  test('a JRE (no javap) is DisassemblerUnavailable', () async {
    final home = fakeJava('jre', jdk: false);
    await expectLater(
      repo().disassemble(appSha, invoiceIndex, 'com/acme/app/Invoice.class', javaPath: home),
      throwsA(isA<DisassemblerUnavailable>()),
    );
    expect(started, isEmpty);
  });

  test('a missing Java is JavaNotFound', () async {
    await expectLater(
      repo().disassemble(appSha, invoiceIndex, 'com/acme/app/Invoice.class', javaPath: p.join(temp.path, 'none')),
      throwsA(isA<JavaNotFound>()),
    );
  });
}
