// Builds the decompiler bridge jar (F4.6) from `../bridge/src` into `assets/bridge/sjd-bridge.jar`.
//
// Usage (from `app/`): `fvm dart run tool/build_bridge.dart [--jdk <JDK home>]`
// The JDK is taken from `--jdk`, else `JAVA_HOME`, else `PATH`; it needs JDK 17+ (javac + jar).
// The libraries in `assets/bridge/lib/` are vendored (see THIRD_PARTY_NOTICES.txt) and referenced from
// the jar's manifest `Class-Path`, so the app runs `java -jar sjd-bridge.jar`.
import 'dart:io';

import 'package:path/path.dart' as p;

/// Fixed timestamp for jar entries, so rebuilding unchanged sources gives an identical jar.
const _entryDate = '2026-01-01T00:00:00Z';

Future<void> main(List<String> args) async {
  final appDir = p.normalize(p.join(p.dirname(Platform.script.toFilePath()), '..'));
  final sourceDir = p.normalize(p.join(appDir, '..', 'bridge', 'src'));
  final assetDir = p.join(appDir, 'assets', 'bridge');
  final libDir = p.join(assetDir, 'lib');

  final jdk = _jdkHome(args);
  String tool(String name) {
    final exe = Platform.isWindows ? '$name.exe' : name;
    return jdk == null ? exe : p.join(jdk, 'bin', exe);
  }

  final libs = Directory(libDir).listSync().whereType<File>().where((f) => f.path.endsWith('.jar')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final sources = Directory(sourceDir)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.java'));
  final launcher = sources.firstWhere((f) => p.basename(f.path) == 'Launcher.java');

  final work = await Directory.systemTemp.createTemp('sjd-bridge-');
  try {
    final classes = p.join(work.path, 'classes');
    final classpath = libs.map((f) => f.path).join(Platform.isWindows ? ';' : ':');
    await _run(tool('javac'), [
      '--release',
      '17',
      '-encoding',
      'UTF-8',
      '-nowarn',
      '-cp',
      classpath,
      '-d',
      classes,
      ...sources.map((f) => f.path),
    ]);
    // The launcher must load on old JVMs to report "Java too old" instead of crashing.
    await _run(tool('javac'), [
      '--release',
      '8',
      '-encoding',
      'UTF-8',
      '-nowarn',
      '-Xlint:-options',
      '-d',
      classes,
      launcher.path,
    ]);

    final manifest = File(p.join(work.path, 'MANIFEST.MF'))
      ..writeAsStringSync(
        'Main-Class: com.seclous.jdecompiler.bridge.Launcher\n'
        'Class-Path: ${libs.map((f) => 'lib/${p.basename(f.path)}').join(' ')}\n',
      );
    final jar = p.join(assetDir, 'sjd-bridge.jar');
    await _run(tool('jar'), [
      '--create',
      '--file',
      jar,
      '--manifest',
      manifest.path,
      '--date=$_entryDate',
      '-C',
      classes,
      '.',
    ]);
    stdout.writeln('Built $jar');
  } finally {
    await work.delete(recursive: true);
  }
}

String? _jdkHome(List<String> args) {
  final index = args.indexOf('--jdk');
  if (index >= 0 && index + 1 < args.length) return args[index + 1];
  final javaHome = Platform.environment['JAVA_HOME'];
  return javaHome == null || javaHome.isEmpty ? null : javaHome;
}

Future<void> _run(String executable, List<String> args) async {
  final result = await Process.run(executable, args);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) {
    stderr.writeln('$executable failed with exit code ${result.exitCode}');
    exit(result.exitCode);
  }
}
