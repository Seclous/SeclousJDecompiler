import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_in.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_service.dart';

import '../../helpers/test_java.dart';

/// `java -version` output of real JDKs/JREs.
String versionOutput(String version) => 'openjdk version "$version" 2026-01-01\nOpenJDK Runtime Environment';

void main() {
  group('parseVersion', () {
    test('modern versions', () {
      expect(JavaRuntimeService.parseVersion(versionOutput('21.0.5')), ('21.0.5', 21));
      expect(JavaRuntimeService.parseVersion(versionOutput('17')), ('17', 17));
      expect(JavaRuntimeService.parseVersion(versionOutput('25-ea')), ('25-ea', 25));
    });

    test('versions older than 17', () {
      expect(JavaRuntimeService.parseVersion('java version "1.8.0_392"\nJava(TM) SE Runtime'), ('1.8.0_392', 8));
      expect(JavaRuntimeService.parseVersion(versionOutput('11.0.21')), ('11.0.21', 11));
      expect(JavaRuntimeService.parseVersion(versionOutput('16.0.2')), ('16.0.2', 16));
    });

    test('unrecognized output', () {
      expect(JavaRuntimeService.parseVersion('command not found'), isNull);
      expect(JavaRuntimeService.parseVersion('version "abc"'), isNull);
    });
  });

  group('detect', () {
    late Directory temp;

    /// Fake Java homes: `java` files whose `-version` output the fake runner returns.
    final versions = <String, String>{};
    final runs = <String>[];

    String exe(String name) => Platform.isWindows ? '$name.exe' : name;

    Future<String> home(String name, String version, {bool javap = true}) async {
      final bin = Directory(p.join(temp.path, name, 'bin'))..createSync(recursive: true);
      final java = File(p.join(bin.path, exe('java')))..writeAsStringSync('');
      if (javap) File(p.join(bin.path, exe('javap'))).writeAsStringSync('');
      versions[java.path] = version;
      return p.join(temp.path, name);
    }

    JavaRuntimeService service({String? javaHome, List<String> path = const [], Set<String> broken = const {}}) =>
        JavaRuntimeService(
          environment: {'JAVA_HOME': ?javaHome, 'PATH': path.join(Platform.isWindows ? ';' : ':')},
          run: (executable, arguments) async {
            runs.add(executable);
            expect(arguments, ['-version']);
            if (broken.contains(executable)) throw ProcessException(executable, arguments, 'cannot run');
            final version = versions[executable];
            return ProcessResult(0, version == null ? 1 : 0, '', version == null ? 'error' : versionOutput(version));
          },
        );

    String bin(String home) => p.join(home, 'bin');

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('java_runtime_test_');
      versions.clear();
      runs.clear();
    });

    tearDown(() => temp.delete(recursive: true));

    test('uses JAVA_HOME when it is 17 or newer', () async {
      final jdk = await home('jdk21', '21.0.5');
      final runtime = await service(javaHome: jdk).detect();

      expect(runtime.executable, p.join(jdk, 'bin', exe('java')));
      expect((runtime.version, runtime.feature, runtime.source), ('21.0.5', 21, JavaSourceIn.javaHome));
      expect(runtime.home, jdk);
      expect(runtime.javap, p.join(jdk, 'bin', exe('javap')));
    });

    test('falls back to PATH and reports a JRE without javap', () async {
      final jre = await home('jre17', '17.0.9', javap: false);
      final runtime = await service(path: [p.join(temp.path, 'nothing'), bin(jre)]).detect();

      expect((runtime.feature, runtime.source, runtime.javap), (17, JavaSourceIn.path, null));
    });

    test('skips an old JAVA_HOME when PATH has Java 17+', () async {
      final old = await home('jdk11', '11.0.21');
      final jdk = await home('jdk21', '21.0.5');
      final runtime = await service(javaHome: old, path: [bin(old), bin(jdk)]).detect();

      expect((runtime.feature, runtime.source), (21, JavaSourceIn.path));
      // The same executable is probed only once.
      expect(runs.where((r) => r.contains('jdk11')).length, 1);
    });

    for (final (name, version, feature) in [
      ('jdk8', '1.8.0_392', 8),
      ('jdk11', '11.0.21', 11),
      ('jdk16', '16.0.2', 16),
    ]) {
      test('Java $feature alone is rejected as too old', () async {
        final old = await home(name, version);
        await expectLater(
          service(javaHome: old).detect(),
          throwsA(
            isA<JavaTooOld>()
                .having((e) => e.foundVersion, 'found', feature)
                .having((e) => e.requiredVersion, 'required', 17),
          ),
        );
      });
    }

    test('without any Java, JavaNotFound', () async {
      await expectLater(service(path: [temp.path]).detect(), throwsA(isA<JavaNotFound>()));
    });

    test('a Java that cannot be run or reports garbage is ignored', () async {
      final broken = await home('broken', 'x');
      versions.remove(p.join(broken, 'bin', exe('java')));
      final crashing = await home('crashing', '21');
      final jdk = await home('jdk21', '21.0.5');
      final runtime = await service(
        path: [bin(broken), bin(crashing), bin(jdk)],
        broken: {p.join(crashing, 'bin', exe('java'))},
      ).detect();

      expect(runtime.home, jdk);
    });

    group('configured path', () {
      test('accepts a Java home, its bin folder or the executable', () async {
        final jdk = await home('jdk21', '21.0.5');
        final java = p.join(jdk, 'bin', exe('java'));
        for (final configured in [jdk, bin(jdk), java]) {
          final runtime = await service().detect(configuredPath: configured);
          expect((runtime.executable, runtime.source), (java, JavaSourceIn.configured));
        }
      });

      test('is the only candidate: an old configured Java is rejected even if PATH has a newer one', () async {
        final old = await home('jdk11', '11.0.21');
        final jdk = await home('jdk21', '21.0.5');
        await expectLater(
          service(path: [bin(jdk)]).detect(configuredPath: old),
          throwsA(isA<JavaTooOld>().having((e) => e.foundVersion, 'found', 11)),
        );
      });

      test('a path without java is JavaNotFound', () async {
        final jdk = await home('jdk21', '21.0.5');
        await expectLater(
          service(path: [bin(jdk)]).detect(configuredPath: p.join(temp.path, 'missing')),
          throwsA(isA<JavaNotFound>()),
        );
        // Some other file is not a java executable.
        final other = File(p.join(temp.path, 'notes.txt'))..writeAsStringSync('');
        await expectLater(service().detect(configuredPath: other.path), throwsA(isA<JavaNotFound>()));
      });

      test('a java that cannot be run is JavaNotFound', () async {
        final jdk = await home('jdk21', '21.0.5');
        await expectLater(
          service(broken: {p.join(jdk, 'bin', exe('java'))}).detect(configuredPath: jdk),
          throwsA(isA<JavaNotFound>()),
        );
      });

      test('blank means automatic', () async {
        final jdk = await home('jdk21', '21.0.5');
        final runtime = await service(javaHome: jdk).detect(configuredPath: '  ');
        expect(runtime.source, JavaSourceIn.javaHome);
      });
    });

    test('results are cached until invalidated; failures are not cached', () async {
      final jdk = await home('jdk21', '21.0.5');
      final s = service(javaHome: jdk);
      await s.detect();
      await s.detect();
      expect(runs, hasLength(1));
      s.invalidate();
      await s.detect();
      expect(runs, hasLength(2));

      final missing = p.join(temp.path, 'later');
      await expectLater(s.detect(configuredPath: missing), throwsA(isA<JavaNotFound>()));
      await home('later', '17.0.1');
      expect((await s.detect(configuredPath: missing)).feature, 17);
    });
  });

  group('real Java', () {
    test(
      'detects an installed Java 17+ by its home',
      () async {
        final runtime = await JavaRuntimeService().detect(configuredPath: TestJava.modernHome);
        expect(runtime.feature, greaterThanOrEqualTo(17));
        expect(runtime.source, JavaSourceIn.configured);
      },
      skip: TestJava.skipWithoutModern,
      tags: ['java'],
    );

    test(
      'rejects an installed Java older than 17',
      () async {
        await expectLater(
          JavaRuntimeService().detect(configuredPath: TestJava.oldHome),
          throwsA(isA<JavaTooOld>().having((e) => e.foundVersion, 'found', lessThan(17))),
        );
      },
      skip: TestJava.skipWithoutOld,
      tags: ['java'],
    );
  });
}
