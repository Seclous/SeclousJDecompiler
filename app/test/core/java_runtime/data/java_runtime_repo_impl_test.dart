import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/java_runtime/data/java_runtime_repo_impl.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_usecases.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_service.dart';

void main() {
  late Directory temp;
  final versions = <String, String>{};
  var runs = 0;

  String exe(String name) => Platform.isWindows ? '$name.exe' : name;

  String home(String name, String version, {bool javap = true}) {
    final bin = Directory(p.join(temp.path, name, 'bin'))..createSync(recursive: true);
    final java = File(p.join(bin.path, exe('java')))..writeAsStringSync('');
    if (javap) File(p.join(bin.path, exe('javap'))).writeAsStringSync('');
    versions[java.path] = version;
    return p.join(temp.path, name);
  }

  JavaRuntimeRepoImpl repo({String? javaHome, List<String> path = const []}) => JavaRuntimeRepoImpl(
    JavaRuntimeService(
      environment: {'JAVA_HOME': ?javaHome, 'PATH': path.join(Platform.isWindows ? ';' : ':')},
      run: (executable, arguments) async {
        runs++;
        final version = versions[executable];
        return ProcessResult(0, version == null ? 1 : 0, '', 'openjdk version "$version" 2026-01-01');
      },
    ),
  );

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('java_runtime_repo_test_');
    versions.clear();
    runs = 0;
  });

  tearDown(() => temp.delete(recursive: true));

  test('maps the detected runtime and its source', () async {
    final jdk = home('jdk21', '21.0.5');
    final jre = home('jre17', '17.0.9', javap: false);

    final fromHome = await repo(javaHome: jdk).detect();
    expect(
      (fromHome.home, fromHome.version, fromHome.feature, fromHome.hasJavap, fromHome.source),
      (jdk, '21.0.5', 21, true, JavaRuntimeSource.javaHome),
    );
    expect(fromHome.executable, p.join(jdk, 'bin', exe('java')));

    final fromPath = await repo(path: [p.join(jre, 'bin')]).detect();
    expect((fromPath.hasJavap, fromPath.source), (false, JavaRuntimeSource.path));

    final configured = await repo().detect(configuredPath: jdk);
    expect(configured.source, JavaRuntimeSource.configured);
  });

  test('Java older than 17 and missing Java are AppExceptions', () async {
    final old = home('jdk11', '11.0.21');
    await expectLater(repo(javaHome: old).detect(), throwsA(isA<JavaTooOld>()));
    await expectLater(repo().detect(), throwsA(isA<JavaNotFound>()));
  });

  test('refresh invalidates the cached detection', () async {
    final jdk = home('jdk21', '21.0.5');
    final r = repo(javaHome: jdk);
    final detect = DetectJavaRuntimeUseCase(r);
    await detect();
    await detect();
    expect(runs, 1);
    await detect(refresh: true);
    expect(runs, 2);
  });
}
