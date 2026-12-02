import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_in.dart';

/// Runs a process and returns its result (replaceable in tests).
typedef ProcessRunner = Future<ProcessResult> Function(String executable, List<String> arguments);

/// Finds a Java runtime ≥ [requiredFeature] (F4.1): the configured path, else `JAVA_HOME`, else `PATH`.
///
/// A configured path may be a Java home, its `bin` directory or the `java` executable itself; when it is
/// set it is the only candidate (the user chose it, so a broken path is reported instead of silently
/// using another Java). Without one, the first automatic candidate with Java ≥ 17 wins; if every
/// candidate is too old, [JavaTooOld] names the first one's version. Results are cached per configured
/// path until [invalidate].
final class JavaRuntimeService {
  /// Vineflower needs Java 17.
  static const requiredFeature = 17;

  final ProcessRunner _run;
  final Map<String, String> _environment;
  final bool _isWindows;
  final Map<String?, Future<JavaRuntimeIn>> _cache = {};

  JavaRuntimeService({ProcessRunner? run, Map<String, String>? environment, bool? isWindows})
    : _run = run ?? _defaultRun,
      _environment = environment ?? Platform.environment,
      _isWindows = isWindows ?? Platform.isWindows;

  /// The runtime to use for [configuredPath] (`null`/empty: detect automatically).
  Future<JavaRuntimeIn> detect({String? configuredPath}) {
    final key = configuredPath == null || configuredPath.trim().isEmpty ? null : configuredPath.trim();
    final cached = _cache[key];
    if (cached != null) return cached;
    // Failures are not cached: the user may install Java and retry.
    return _cache[key] = _detect(key).catchError((Object error, StackTrace stackTrace) {
      _cache.remove(key);
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  /// Forgets cached results (e.g. after the user changed the Java path or installed Java).
  void invalidate() => _cache.clear();

  Future<JavaRuntimeIn> _detect(String? configuredPath) async {
    if (configuredPath != null) {
      final executable = await resolveExecutable(configuredPath);
      if (executable == null) throw JavaNotFound(cause: 'No java executable at $configuredPath');
      final runtime = await _probe(executable, JavaSourceIn.configured);
      if (runtime == null) throw JavaNotFound(cause: 'Cannot run $executable');
      return _requireSupported(runtime);
    }

    final candidates = <(String, JavaSourceIn)>[];
    final javaHome = _environment['JAVA_HOME'];
    if (javaHome != null && javaHome.trim().isNotEmpty) {
      final executable = await resolveExecutable(javaHome.trim());
      if (executable != null) candidates.add((executable, JavaSourceIn.javaHome));
    }
    for (final executable in await _onPath()) {
      candidates.add((executable, JavaSourceIn.path));
    }

    JavaRuntimeIn? firstTooOld;
    final seen = <String>{};
    for (final (executable, source) in candidates) {
      if (!seen.add(_isWindows ? executable.toLowerCase() : executable)) continue;
      final runtime = await _probe(executable, source);
      if (runtime == null) continue;
      if (runtime.feature >= requiredFeature) return runtime;
      firstTooOld ??= runtime;
    }
    if (firstTooOld != null) return _requireSupported(firstTooOld);
    throw const JavaNotFound();
  }

  static JavaRuntimeIn _requireSupported(JavaRuntimeIn runtime) {
    if (runtime.feature < requiredFeature) {
      throw JavaTooOld(foundVersion: runtime.feature, requiredVersion: requiredFeature, cause: runtime.executable);
    }
    return runtime;
  }

  /// The `java` executable for [path] (Java home, `bin` directory or the executable), or `null`.
  Future<String?> resolveExecutable(String path) async {
    final normalized = p.normalize(p.absolute(path));
    final name = _executableName('java');
    if (await File(normalized).exists()) {
      return p.basename(normalized).toLowerCase() == name.toLowerCase() ? normalized : null;
    }
    for (final candidate in [p.join(normalized, 'bin', name), p.join(normalized, name)]) {
      if (await File(candidate).exists()) return candidate;
    }
    return null;
  }

  Future<List<String>> _onPath() async {
    final path = _environment['PATH'] ?? _environment['Path'] ?? '';
    final result = <String>[];
    for (final dir in path.split(_isWindows ? ';' : ':')) {
      if (dir.trim().isEmpty) continue;
      final candidate = p.join(dir.trim(), _executableName('java'));
      if (await File(candidate).exists()) result.add(p.normalize(candidate));
    }
    return result;
  }

  /// Runs `java -version`; `null` if it can't be run or its output isn't understood.
  Future<JavaRuntimeIn?> _probe(String executable, JavaSourceIn source) async {
    final ProcessResult result;
    try {
      result = await _run(executable, const ['-version']);
    } on ProcessException {
      return null;
    }
    // `java -version` prints to stderr; some wrappers use stdout.
    final output = '${result.stderr}\n${result.stdout}';
    final version = parseVersion(output);
    if (result.exitCode != 0 || version == null) return null;

    final bin = p.dirname(executable);
    final javap = p.join(bin, _executableName('javap'));
    return JavaRuntimeIn(
      executable: executable,
      home: p.dirname(bin),
      version: version.$1,
      feature: version.$2,
      javap: await File(javap).exists() ? javap : null,
      source: source,
    );
  }

  /// Version string and feature release from `java -version` output:
  /// `openjdk version "21.0.1" …` → (`21.0.1`, 21), `java version "1.8.0_392"` → (`1.8.0_392`, 8).
  static (String, int)? parseVersion(String output) {
    final match = RegExp(r'version "([^"]+)"').firstMatch(output);
    if (match == null) return null;
    final version = match.group(1)!;
    final normalized = version.startsWith('1.') ? version.substring(2) : version;
    final feature = int.tryParse(RegExp(r'^\d+').stringMatch(normalized) ?? '');
    return feature == null ? null : (version, feature);
  }

  String _executableName(String tool) => _isWindows ? '$tool.exe' : tool;

  static Future<ProcessResult> _defaultRun(String executable, List<String> arguments) =>
      Process.run(executable, arguments, runInShell: false);
}

final javaRuntimeServiceProvider = Provider<JavaRuntimeService>((Ref ref) => JavaRuntimeService());
