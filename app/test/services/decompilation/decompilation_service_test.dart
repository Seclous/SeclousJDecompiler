import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/decompilation/bridge_locator.dart';
import 'package:seclous_jdecompiler/services/decompilation/bridge_process_client.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompilation_in.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompilation_service.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompiler_client.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../helpers/class_file_builder.dart';
import '../../helpers/fake_decompiler_client.dart';
import '../../helpers/test_java.dart';
import '../../helpers/zip_builder.dart';

void main() {
  final fixtures = p.join('test', 'fixtures', 'decompile');
  late Directory temp;
  late WorkspaceStoreService store;
  late FakeDecompilerClient client;
  late DecompilationService service;
  late String appSha;
  late String modelSha;
  late String bundleSha;
  late String nestedSha;

  String sha(List<int> bytes) => crypto.sha256.convert(bytes).toString();
  WorkspaceDatabase db() => store.database!;
  String inputs() => p.join(temp.path, 'inputs');

  final nestedJar = buildZip([
    ZipTestEntry('org/other/Helper.class', buildClassFile(name: 'org/other/Helper')),
    ZipTestEntry(r'org/other/Helper$1.class', buildClassFile(name: r'org/other/Helper$1')),
  ]);

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('decompilation_service_test_');
    await Directory(inputs()).create();
    final app = await File(p.join(fixtures, 'acme-app.jar')).copy(p.join(inputs(), 'acme-app.jar'));
    final model = await File(p.join(fixtures, 'acme-model.jar')).copy(p.join(inputs(), 'acme-model.jar'));
    final bundle = buildZip([ZipTestEntry('lib/other.jar', nestedJar)]);
    await File(p.join(inputs(), 'bundle.zip')).writeAsBytes(bundle);
    appSha = sha(await app.readAsBytes());
    modelSha = sha(await model.readAsBytes());
    bundleSha = sha(bundle);
    nestedSha = sha(nestedJar);

    store = WorkspaceStoreService();
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [inputs()]);
    expect(await ScanService(store).scan(onProgress: (_) {}), isTrue);
    client = FakeDecompilerClient();
    service = DecompilationService(store, InspectionService(store), client, timeout: const Duration(seconds: 5));
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  Future<List<FindingRow>> decompileFindings() =>
      (db().select(db().findings)..where((t) => t.source.equals(DecompilationService.findingSource))).get();

  group('lazy (F4.2)', () {
    test('a nested class decompiles its top-level class with all nested classes, then comes from the cache', () async {
      final result = await service.decompileClass(appSha, r'com/acme/app/Invoice$Line.class', javaExecutable: 'java');

      expect(result.entryName, 'com/acme/app/Invoice.class');
      expect((result.engine, result.source), (DecompiledByIn.vineflower, '// vineflower com/acme/app/Invoice'));
      expect(client.requests.single.classes, {
        'com/acme/app/Invoice',
        r'com/acme/app/Invoice$1',
        r'com/acme/app/Invoice$Line',
      });
      expect(client.requests.single.priority, RequestPriorityIn.interactive);

      final again = await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');
      expect(again.source, result.source);
      expect(client.requests, hasLength(1));
      final row = await db().select(db().decompiledClasses).getSingle();
      expect((row.archiveSha256, row.entryName, row.engine), (appSha, 'com/acme/app/Invoice.class', 'vineflower'));
    });

    test('library context: archives on disk, plus nested ones once their parent is extracted', () async {
      await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');
      final first = client.librarySets.single.paths;
      // bundle.zip has no classes of its own; other.jar inside it isn't a file yet.
      expect(first.map(p.basename), unorderedEquals(['acme-app.jar', 'acme-model.jar']));

      expect(await ExtractionService(store).extract(onProgress: (_) {}), isTrue);
      await service.decompileClass(modelSha, 'com/acme/model/Money.class', javaExecutable: 'java');
      final second = client.librarySets.last;
      expect(second.key, isNot(client.librarySets.first.key));
      expect(second.paths, contains(p.join(store.currentPath!, 'extracted', bundleSha, 'lib', 'other.jar')));
    });

    test('Vineflower fails → CFR is used and the reason kept; no finding', () async {
      client.respond = (r, _) async {
        if (r.engine == DecompilerEngineIn.vineflower) throw const BridgeRequestException('NPE in Vineflower');
        return '// cfr';
      };
      final result = await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');

      expect(
        (result.engine, result.source, result.error),
        (DecompiledByIn.cfr, '// cfr', 'Vineflower: NPE in Vineflower'),
      );
      expect(await decompileFindings(), isEmpty);
    });

    test('Vineflower times out → CFR', () async {
      client.respond = (r, _) async {
        if (r.engine == DecompilerEngineIn.vineflower) throw TimeoutException('slow');
        return '// cfr';
      };
      final result = await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');
      expect(result.engine, DecompiledByIn.cfr);
      expect(result.error, contains('Timed out after 5 s'));
    });

    test('both fail → cached placeholder + finding; a forced retry that works removes the finding', () async {
      client.respond = (r, _) async => throw BridgeRequestException('${r.engine.name} broke');
      final result = await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');

      expect((result.engine, result.source), (DecompiledByIn.none, null));
      expect(result.error, 'Vineflower: vineflower broke\nCFR: cfr broke');
      final finding = (await decompileFindings()).single;
      expect((finding.kind, finding.archiveSha256), ('decompilerFailed', appSha));
      expect(finding.path, endsWith('acme-app.jar!/com/acme/app/Invoice.class'));
      expect(finding.detail, result.error);

      // Cached: no endless retries.
      await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');
      expect(client.requests, hasLength(2));
      expect((await service.loadSummary()).failedCount, 1);

      client.respond = (r, _) async => '// fixed';
      final retried = await service.decompileClass(
        appSha,
        'com/acme/app/Invoice.class',
        javaExecutable: 'java',
        force: true,
      );
      expect(retried.source, '// fixed');
      expect(await decompileFindings(), isEmpty);
    });

    test('both time out → decompilerTimeout finding', () async {
      client.respond = (r, _) async => throw TimeoutException('slow');
      await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');
      expect((await decompileFindings()).single.kind, 'decompilerTimeout');
    });

    test('an entry that is not in the archive means the archive changed', () async {
      await expectLater(
        service.decompileClass(appSha, 'com/acme/Missing.class', javaExecutable: 'java'),
        throwsA(isA<ArchiveChanged>()),
      );
    });

    test('bridge start failures and Java problems propagate', () async {
      client.respond = (r, _) async => throw const BridgeStartException('no jar');
      await expectLater(
        service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java'),
        throwsA(isA<BridgeStartException>()),
      );
      client.respond = (r, _) async => throw const JavaTooOld(foundVersion: 11, requiredVersion: 17);
      await expectLater(
        service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java'),
        throwsA(isA<JavaTooOld>()),
      );
      expect(await db().select(db().decompiledClasses).get(), isEmpty);
    });
  });

  group('batch (F4.3)', () {
    test('decompiles every archive with classes, marks them done and skips them next time', () async {
      final progress = <DecompileProgressIn>[];
      expect(await service.decompileArchives(javaExecutable: 'java', onProgress: progress.add), isTrue);

      // acme-app: Invoice (+2 nested); acme-model: Money; bundle.zip has no classes itself; other.jar: Helper (+1).
      expect(
        client.requests.map((r) => r.className),
        unorderedEquals(['com/acme/app/Invoice', 'com/acme/model/Money', 'org/other/Helper']),
      );
      expect(client.requests.every((r) => r.priority == RequestPriorityIn.batch), isTrue);
      final last = progress.last;
      expect(
        (last.archivesDone, last.archivesTotal, last.classesDone, last.classesTotal, last.failed),
        (3, 3, 6, 6, 0),
      );

      final done = await db().select(db().decompiledArchives).get();
      expect(done.map((d) => d.sha256), unorderedEquals([appSha, modelSha, nestedSha]));
      final summary = await service.loadSummary();
      expect((summary.archiveCount, summary.decompiledArchiveCount, summary.classCount), (3, 3, 3));

      client.requests.clear();
      expect(await service.decompileArchives(javaExecutable: 'java', onProgress: (_) {}), isTrue);
      expect(client.requests, isEmpty);
    });

    test('one archive; classes decompiled lazily before are skipped; failures are counted', () async {
      await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');
      client.requests.clear();
      expect(await service.decompileArchives(javaExecutable: 'java', sha256: appSha, onProgress: (_) {}), isTrue);
      expect(client.requests, isEmpty);
      expect((await db().select(db().decompiledArchives).getSingle()).sha256, appSha);

      client.respond = (r, _) async => throw const BridgeRequestException('bad');
      final progress = <DecompileProgressIn>[];
      expect(
        await service.decompileArchives(javaExecutable: 'java', sha256: modelSha, onProgress: progress.add),
        isTrue,
      );
      expect(progress.last.failed, 1);
      final model = await (db().select(db().decompiledArchives)..where((t) => t.sha256.equals(modelSha))).getSingle();
      expect(model.failedCount, 1);
    });

    test('an unknown archive is reported as changed', () async {
      await expectLater(
        service.decompileArchives(javaExecutable: 'java', sha256: 'f' * 64, onProgress: (_) {}),
        throwsA(isA<ArchiveChanged>()),
      );
    });

    test('cancel stops the run; finished classes stay, the archive is not marked done', () async {
      final cancel = Completer<void>();
      client.respond = (r, c) async {
        if (r.className == 'com/acme/model/Money') {
          cancel.complete();
          await c;
          throw const BridgeCancelledException();
        }
        return '// ok';
      };
      final result = await service.decompileArchives(javaExecutable: 'java', onProgress: (_) {}, cancel: cancel.future);

      expect(result, isFalse);
      final done = await db().select(db().decompiledArchives).get();
      expect(done.map((d) => d.sha256), [appSha]);
    });

    test('cached results of archives no longer in the inventory are removed', () async {
      await db()
          .into(db().decompiledClasses)
          .insert(
            DecompiledClassesCompanion.insert(
              archiveSha256: 'gone',
              entryName: 'A.class',
              engine: 'vineflower',
              source: const Value('x'),
              decompiledAt: DateTime.utc(2026),
            ),
          );
      await service.decompileArchives(javaExecutable: 'java', onProgress: (_) {});
      final rows = await db().select(db().decompiledClasses).get();
      expect(rows.map((r) => r.archiveSha256), isNot(contains('gone')));
    });
  });

  group('speed', () {
    late String manySha;

    /// An extra input with 12 top-level classes (+ one nested), scanned into the workspace.
    Future<void> addManyJar() async {
      final jar = buildZip([
        for (var i = 0; i < 12; i++) ZipTestEntry('com/many/C$i.class', buildClassFile(name: 'com/many/C$i')),
        ZipTestEntry(r'com/many/C0$Inner.class', buildClassFile(name: r'com/many/C0$Inner')),
      ]);
      await File(p.join(inputs(), 'many.jar')).writeAsBytes(jar);
      manySha = sha(jar);
      expect(await ScanService(store).scan(onProgress: (_) {}), isTrue);
    }

    Future<List<String>> doneArchives() async => [
      for (final d in await db().select(db().decompiledArchives).get()) d.sha256,
    ];

    test('a batch keeps `parallelism` requests in flight and still decompiles everything once', () async {
      await addManyJar();
      client.parallelism = 3;
      var inFlight = 0;
      var maxInFlight = 0;
      client.respond = (r, _) async {
        maxInFlight = max(maxInFlight, ++inFlight);
        await Future<void>.delayed(const Duration(milliseconds: 5));
        inFlight--;
        return '// ${r.className}';
      };
      final progress = <DecompileProgressIn>[];
      expect(
        await service.decompileArchives(javaExecutable: 'java', sha256: manySha, onProgress: progress.add),
        isTrue,
      );

      expect(maxInFlight, 3);
      expect(client.requests.map((r) => r.className).toSet(), hasLength(12));
      expect(client.requests, hasLength(12));
      expect(client.requests.every((r) => r.priority == RequestPriorityIn.batch), isTrue);
      expect((progress.last.classesDone, progress.last.classesTotal), (13, 13));
      expect(await doneArchives(), [manySha]);
    });

    test('a failing request stops the other workers and propagates', () async {
      await addManyJar();
      client.parallelism = 3;
      client.respond = (r, _) async => throw const BridgeStartException('no java');
      await expectLater(
        service.decompileArchives(javaExecutable: 'java', sha256: manySha, onProgress: (_) {}),
        throwsA(isA<BridgeStartException>()),
      );
      expect(client.requests.length, lessThanOrEqualTo(3));
      expect(await doneArchives(), isEmpty);
    });

    test('opening a class prefetches the rest of its archive in the background', () async {
      await addManyJar();
      await service.decompileClass(manySha, r'com/many/C0$Inner.class', javaExecutable: 'java');
      expect(client.requests.first.priority, RequestPriorityIn.interactive);
      await service.prefetching;

      expect(client.requests, hasLength(12));
      expect(client.requests.skip(1).every((r) => r.priority == RequestPriorityIn.background), isTrue);
      expect(await doneArchives(), [manySha]);

      // Done archives are not prefetched again; cached classes still trigger nothing.
      await service.decompileClass(manySha, 'com/many/C5.class', javaExecutable: 'java');
      await service.prefetching;
      expect(client.requests, hasLength(12));
    });

    test('opening a class in another archive moves the prefetch there', () async {
      await addManyJar();
      final gate = Completer<void>();
      client.respond = (r, cancel) async {
        if (r.priority == RequestPriorityIn.background && r.className.startsWith('com/many/')) {
          await Future.any([gate.future, ?cancel]);
          if (!gate.isCompleted) throw const BridgeCancelledException();
        }
        return '// ${r.className}';
      };
      await service.decompileClass(manySha, 'com/many/C3.class', javaExecutable: 'java');
      await Future<void>.delayed(Duration.zero);
      await service.decompileClass(appSha, 'com/acme/app/Invoice.class', javaExecutable: 'java');
      await service.prefetching;

      expect(await doneArchives(), [appSha]);
      final cached = await (db().select(db().decompiledClasses)..where((t) => t.archiveSha256.equals(manySha))).get();
      expect(cached.map((c) => c.entryName), ['com/many/C3.class']);
    });

    test('a batch stops the prefetch; no prefetch while a batch runs or when disabled', () async {
      await addManyJar();
      final gate = Completer<void>();
      client.respond = (r, cancel) async {
        if (r.priority == RequestPriorityIn.background) {
          await Future.any([gate.future, ?cancel]);
          throw const BridgeCancelledException();
        }
        return '// ${r.className}';
      };
      await service.decompileClass(manySha, 'com/many/C3.class', javaExecutable: 'java');
      final prefetch = service.prefetching!;
      expect(await service.decompileArchives(javaExecutable: 'java', onProgress: (_) {}), isTrue);
      await prefetch;
      expect(service.prefetching, isNull);

      final quiet = DecompilationService(store, InspectionService(store), client, prefetch: false);
      await (db().delete(db().decompiledArchives)).go();
      await (db().delete(db().decompiledClasses)).go();
      await quiet.decompileClass(manySha, 'com/many/C3.class', javaExecutable: 'java');
      expect(quiet.prefetching, isNull);
    });
  });

  test('a v4 workspace gets the decompilation tables on open', () async {
    final dir = store.currentPath!;
    await store.close();
    sqlite.sqlite3.open(p.join(dir, WorkspaceStoreService.databaseFileName))
      ..execute('DROP TABLE decompiled_classes')
      ..execute('DROP TABLE decompiled_archives')
      ..execute('PRAGMA user_version = 4')
      ..close();

    await store.open(dir);
    expect(await service.decompileArchives(javaExecutable: 'java', onProgress: (_) {}), isTrue);
    expect((await service.loadSummary()).decompiledArchiveCount, 3);
  });

  test('close stops the client', () async {
    await service.close();
    expect(client.closed, isTrue);
  });

  test(
    'end to end with the real bridge',
    () async {
      final real = BridgeProcessClient(jarPath: BridgeLocator.defaultJarPath());
      addTearDown(real.close);
      final e2e = DecompilationService(store, InspectionService(store), real);
      final result = await e2e.decompileClass(
        appSha,
        r'com/acme/app/Invoice$1.class',
        javaExecutable: TestJava.modernExecutable!,
      );

      expect(result.engine, DecompiledByIn.vineflower);
      expect(result.source, contains('import com.acme.model.Money;'));
      expect(result.source, contains('record Line('));
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );
}
