import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/decompilation/bridge_locator.dart';
import 'package:seclous_jdecompiler/services/decompilation/bridge_process_client.dart';
import 'package:seclous_jdecompiler/services/decompilation/decompiler_client.dart';
import 'package:seclous_jdecompiler/services/zip/byte_source.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

import '../../helpers/test_java.dart';

/// The real bridge jar with real JVMs (tagged `java`).
void main() {
  final jar = BridgeLocator.defaultJarPath();
  final appJar = p.join('test', 'fixtures', 'decompile', 'acme-app.jar');
  final modelJar = p.join('test', 'fixtures', 'decompile', 'acme-model.jar');

  Map<String, Uint8List> classesOf(String path, String prefix) {
    final source = FileByteSource.open(path);
    try {
      final reader = ZipReader.open(source);
      return {
        for (final e in reader.entries)
          if (e.name.startsWith(prefix) && e.name.endsWith('.class'))
            e.name.substring(0, e.name.length - 6): reader.readAll(e),
      };
    } finally {
      source.close();
    }
  }

  late BridgeProcessClient client;
  // One batch JVM (plus the interactive one) keeps ordering tests deterministic.
  setUp(() => client = BridgeProcessClient(jarPath: jar, batchWorkers: 1));
  tearDown(() => client.close());

  final invoice = classesOf(appJar, 'com/acme/app/Invoice');
  final libraries = LibrarySetIn(key: 'fixtures', paths: [p.absolute(modelJar)]);

  Future<String> decompile(
    DecompilerEngineIn engine, {
    Map<String, Uint8List>? classes,
    Duration timeout = const Duration(seconds: 60),
    RequestPriorityIn priority = RequestPriorityIn.interactive,
    Future<void>? cancel,
  }) => client.decompile(
    javaExecutable: TestJava.modernExecutable!,
    engine: engine,
    className: 'com/acme/app/Invoice',
    classes: classes ?? invoice,
    libraries: libraries,
    timeout: timeout,
    priority: priority,
    cancel: cancel,
  );

  test('the bundled bridge jar and its libraries exist', () {
    expect(File(jar).existsSync(), isTrue, reason: 'run tool/build_bridge.dart');
    for (final lib in ['vineflower-1.12.0.jar', 'cfr-0.152.jar', 'asm-9.11.1.jar']) {
      expect(File(p.join(p.dirname(jar), 'lib', lib)).existsSync(), isTrue);
    }
  });

  test(
    'Vineflower decompiles a class with its nested classes and library context',
    () async {
      final source = await decompile(DecompilerEngineIn.vineflower);
      expect(source, contains('package com.acme.app;'));
      expect(source, contains('public class Invoice'));
      expect(source, contains('import com.acme.model.Money;'));
      // Nested classes are part of the top-level class.
      expect(source, contains('record Line('));
      expect(source, contains('new Runnable()'));
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );

  test(
    'CFR decompiles the same class; one JVM serves both',
    () async {
      final source = await decompile(DecompilerEngineIn.cfr);
      expect(source, contains('Decompiled with CFR'));
      expect(source, contains('class Invoice'));
      expect(await decompile(DecompilerEngineIn.vineflower), contains('public class Invoice'));
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );

  test(
    'a broken class fails the request, not the bridge',
    () async {
      final broken = {
        'com/acme/app/Invoice': Uint8List.fromList([0xCA, 0xFE, 0xBA, 0xBE, 0, 0, 0, 61, 0, 1]),
      };
      await expectLater(
        decompile(DecompilerEngineIn.vineflower, classes: broken),
        throwsA(isA<BridgeRequestException>()),
      );
      await expectLater(decompile(DecompilerEngineIn.cfr, classes: broken), throwsA(isA<BridgeRequestException>()));
      expect(await decompile(DecompilerEngineIn.vineflower), contains('class Invoice'));
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );

  test(
    'a timeout kills the JVM; the next request starts a new one',
    () async {
      await expectLater(
        decompile(DecompilerEngineIn.vineflower, timeout: const Duration(milliseconds: 1)),
        throwsA(isA<TimeoutException>()),
      );
      expect(await decompile(DecompilerEngineIn.vineflower), contains('class Invoice'));
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );

  test(
    'one slot for batch work (batchWorkers: 1): FIFO by priority, cancel removes queued requests; '
    'interactive requests use their own slot',
    () async {
      final order = <String>[];
      final cancel = Completer<void>();
      Future<void> track(String name, Future<String> request) =>
          request.then((_) => order.add(name), onError: (Object e) => order.add('$name:${e.runtimeType}'));
      final b1 = track('b1', decompile(DecompilerEngineIn.vineflower, priority: RequestPriorityIn.batch));
      final b2 = track(
        'b2',
        decompile(DecompilerEngineIn.vineflower, priority: RequestPriorityIn.batch, cancel: cancel.future),
      );
      final bg = track('bg', decompile(DecompilerEngineIn.cfr, priority: RequestPriorityIn.background));
      final b3 = track('b3', decompile(DecompilerEngineIn.cfr, priority: RequestPriorityIn.batch));
      cancel.complete();
      final interactive = await decompile(DecompilerEngineIn.vineflower);
      expect(interactive, contains('class Invoice'));
      await Future.wait([b1, b2, bg, b3]);
      // b1 was already running; b3 (batch) overtakes the background request queued before it.
      expect(order, ['b2:BridgeCancelledException', 'b1', 'b3', 'bg']);
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );

  test(
    'batch requests run in parallel JVMs: a timeout kills only its own JVM',
    () async {
      final pool = BridgeProcessClient(jarPath: jar, batchWorkers: 2);
      addTearDown(pool.close);
      expect(pool.parallelism, 2);
      Future<String> run(Duration timeout) => pool.decompile(
        javaExecutable: TestJava.modernExecutable!,
        engine: DecompilerEngineIn.vineflower,
        className: 'com/acme/app/Invoice',
        classes: invoice,
        libraries: libraries,
        priority: RequestPriorityIn.batch,
        timeout: timeout,
      );
      // Warm both JVMs, then time one out while the other works.
      await Future.wait([run(const Duration(seconds: 60)), run(const Duration(seconds: 60))]);
      final results = await Future.wait([
        run(const Duration(milliseconds: 1)).then((_) => 'ok', onError: (Object e) => e.runtimeType.toString()),
        run(const Duration(seconds: 60)).then((_) => 'ok'),
      ]);
      expect(results, ['TimeoutException', 'ok']);
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );

  test('the default pool uses half the processors, 1–4', () {
    expect(BridgeProcessClient.defaultBatchWorkers, inInclusiveRange(1, 4));
    expect(BridgeProcessClient(jarPath: jar).parallelism, BridgeProcessClient.defaultBatchWorkers);
  });

  test(
    'Java older than 17 is refused by the bridge launcher (JavaTooOld)',
    () async {
      await expectLater(
        client.decompile(
          javaExecutable: TestJava.oldExecutable!,
          engine: DecompilerEngineIn.vineflower,
          className: 'com/acme/app/Invoice',
          classes: invoice,
          libraries: LibrarySetIn.empty,
        ),
        throwsA(
          isA<JavaTooOld>()
              .having((e) => e.foundVersion, 'found', lessThan(17))
              .having((e) => e.requiredVersion, 'required', 17),
        ),
      );
    },
    skip: TestJava.skipWithoutOld,
    tags: ['java'],
  );

  test('a missing jar or java executable cannot start the bridge', () async {
    await expectLater(
      BridgeProcessClient(jarPath: p.join('missing', 'bridge.jar')).decompile(
        javaExecutable: 'java',
        engine: DecompilerEngineIn.vineflower,
        className: 'A',
        classes: {'A': Uint8List(0)},
        libraries: LibrarySetIn.empty,
      ),
      throwsA(isA<BridgeStartException>()),
    );
    await expectLater(
      client.decompile(
        javaExecutable: p.join('missing', 'java'),
        engine: DecompilerEngineIn.vineflower,
        className: 'A',
        classes: {'A': Uint8List(0)},
        libraries: LibrarySetIn.empty,
      ),
      throwsA(isA<BridgeStartException>()),
    );
  });

  test(
    'close cancels queued requests',
    () async {
      final pending = decompile(DecompilerEngineIn.vineflower, priority: RequestPriorityIn.batch);
      final queued = expectLater(
        decompile(DecompilerEngineIn.cfr, priority: RequestPriorityIn.batch),
        throwsA(isA<BridgeCancelledException>()),
      );
      await client.close();
      await queued;
      await pending.then((_) {}, onError: (Object _) {});
    },
    skip: TestJava.skipWithoutModern,
    tags: ['java'],
  );
}
