import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/java/javap_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

import '../../helpers/test_java.dart';
import '../../helpers/zip_builder.dart';

/// A process that never exits (for the timeout).
final class _HangingProcess implements Process {
  var killed = false;
  final _exit = Completer<int>();

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) => killed = true;

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  int get pid => 0;
}

void main() {
  final javap = TestJava.modernHome == null
      ? null
      : p.join(TestJava.modernHome!, 'bin', Platform.isWindows ? 'javap.exe' : 'javap');
  final skip = javap == null || !File(javap).existsSync() ? 'No JDK with javap installed' : false;

  late Directory temp;
  late WorkspaceStoreService store;
  late InspectionService inspection;
  late String appSha;
  late String brokenSha;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('javap_service_test_');
    final inputs = await Directory(p.join(temp.path, 'inputs')).create();
    final app = await File(p.join('test', 'fixtures', 'decompile', 'acme-app.jar'))
        .copy(p.join(inputs.path, 'acme-app.jar'));
    appSha = crypto.sha256.convert(await app.readAsBytes()).toString();
    final broken = buildZip([
      ZipTestEntry('Broken.class', [0xCA, 0xFE, 0xBA, 0xBE, 0, 0, 0, 61, 0xFF]),
    ]);
    await File(p.join(inputs.path, 'broken.jar')).writeAsBytes(broken);
    brokenSha = crypto.sha256.convert(broken).toString();

    store = WorkspaceStoreService();
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [inputs.path]);
    expect(await ScanService(store).scan(onProgress: (_) {}), isTrue);
    inspection = InspectionService(store);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  Future<int> indexOf(String sha256, String name) async =>
      (await inspection.loadContent(sha256)).entries.firstWhere((e) => e.name == name).index;

  Directory tempRoot() => Directory(p.join(temp.path, 'ws', 'tmp', JavapService.tempDirectory));

  test(
    'disassembles a class with javap -c -p and removes its temp file',
    () async {
      final service = JavapService(store, inspection);
      final output = await service.disassemble(
        appSha,
        await indexOf(appSha, 'com/acme/app/Invoice.class'),
        'com/acme/app/Invoice.class',
        javap: javap!,
      );
      expect(output, contains('class com.acme.app.Invoice'));
      expect(output, contains('Code:'));
      // -p: private members too.
      expect(output, matches(RegExp(r'private .*;')));
      expect(tempRoot().listSync(), isEmpty);
    },
    skip: skip,
    tags: 'java',
  );

  test(
    'results are cached; a nested class is disassembled on its own',
    () async {
      var starts = 0;
      final service = JavapService(
        store,
        inspection,
        start: (executable, arguments) {
          starts++;
          return Process.start(executable, arguments);
        },
      );
      final index = await indexOf(appSha, r'com/acme/app/Invoice$Line.class');
      final first = await service.disassemble(appSha, index, r'com/acme/app/Invoice$Line.class', javap: javap!);
      final second = await service.disassemble(appSha, index, r'com/acme/app/Invoice$Line.class', javap: javap);
      expect(first, contains(r'com.acme.app.Invoice$Line'));
      expect(second, first);
      expect(starts, 1);
    },
    skip: skip,
    tags: 'java',
  );

  test(
    'a class javap cannot read is DisassemblerFailed with its output',
    () async {
      final service = JavapService(store, inspection);
      await expectLater(
        service.disassemble(brokenSha, await indexOf(brokenSha, 'Broken.class'), 'Broken.class', javap: javap!),
        throwsA(isA<DisassemblerFailed>().having((e) => e.className, 'className', 'Broken.class')),
      );
      expect(tempRoot().listSync(), isEmpty);
    },
    skip: skip,
    tags: 'java',
  );

  test('a missing javap executable is DisassemblerFailed', () async {
    final service = JavapService(store, inspection);
    await expectLater(
      service.disassemble(
        appSha,
        await indexOf(appSha, 'com/acme/app/Invoice.class'),
        'com/acme/app/Invoice.class',
        javap: p.join(temp.path, 'no-such-javap'),
      ),
      throwsA(isA<DisassemblerFailed>()),
    );
  });

  test('javap is killed after the timeout', () async {
    final process = _HangingProcess();
    final service = JavapService(
      store,
      inspection,
      start: (_, _) async => process,
      timeout: const Duration(milliseconds: 50),
    );
    await expectLater(
      service.disassemble(
        appSha,
        await indexOf(appSha, 'com/acme/app/Invoice.class'),
        'com/acme/app/Invoice.class',
        javap: 'javap',
      ),
      throwsA(isA<DisassemblerFailed>().having((e) => e.cause, 'cause', isA<TimeoutException>())),
    );
    expect(process.killed, isTrue);
    expect(tempRoot().listSync(), isEmpty);
  });
}
