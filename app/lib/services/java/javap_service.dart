import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

/// Starts a process (replaceable in tests).
typedef ProcessStarter = Future<Process> Function(String executable, List<String> arguments);

/// Disassembles one class file with the configured JDK's `javap -c -p` (F5.2).
///
/// The class bytes are read from the archive in place (like every other view) and written to a temporary
/// file below `<workspace>/tmp/javap/` for the duration of the call: `javap` only reads files. Output is
/// forced to UTF-8 so string constants survive on every platform. The last [cacheSize] results are kept
/// (switching tabs or classes back and forth doesn't start `javap` again).
final class JavapService {
  /// Below `<workspace>/tmp/`.
  static const tempDirectory = 'javap';

  final WorkspaceStoreService _workspaces;
  final InspectionService _inspection;
  final ProcessStarter _start;

  /// Results kept in memory (most recently used).
  static const cacheSize = 64;

  /// `javap` is a short-lived JVM; a class it takes longer for is reported as failed.
  final Duration timeout;

  JavapService(this._workspaces, this._inspection, {ProcessStarter? start, this.timeout = const Duration(seconds: 30)})
    : _start = start ?? _defaultStart;

  final _cache = <String, String>{};

  /// `javap -c -p` output of entry number [index] (named [entryName]) of archive [sha256], run with the
  /// [javap] executable. Throws [DisassemblerFailed] if `javap` fails or times out, [ClassFileCorrupt] for
  /// entries over [InspectionService.maxClassBytes], and the inspection errors for unreadable archives.
  Future<String> disassemble(String sha256, int index, String entryName, {required String javap}) async {
    final workspace = _workspaces.currentPath;
    if (workspace == null) throw StateError('No workspace is open');
    final cacheKey = [workspace, sha256, index, entryName, javap].join('\u0000');
    if (_cache.remove(cacheKey) case final cached?) return _cache[cacheKey] = cached;

    final entry = await _inspection.readEntry(sha256, index, entryName, maxBytes: InspectionService.maxClassBytes);
    if (entry.truncated) throw ClassFileCorrupt(entryPath: entryName, cause: 'Larger than 64 MiB');

    final root = Directory(p.join(workspace, 'tmp', tempDirectory));
    await root.create(recursive: true);
    // A fixed file name: class names may not be valid file names (obfuscation, Windows device names);
    // javap reads the class name from the file.
    final dir = await root.createTemp('c');
    try {
      final file = File(p.join(dir.path, 'Class.class'));
      await file.writeAsBytes(entry.bytes, flush: true);
      final output = await _run(javap, file.path, entryName);
      _cache[cacheKey] = output;
      if (_cache.length > cacheSize) _cache.remove(_cache.keys.first);
      return output;
    } finally {
      try {
        await dir.delete(recursive: true);
      } on FileSystemException {
        // A leftover temp folder (e.g. locked by a virus scanner) never hides the result.
      }
    }
  }

  Future<String> _run(String javap, String classFile, String entryName) async {
    final Process process;
    try {
      process = await _start(javap, [
        '-J-Dfile.encoding=UTF-8',
        '-J-Dstdout.encoding=UTF-8',
        '-J-Dsun.stdout.encoding=UTF-8',
        '-J-XX:TieredStopAtLevel=1',
        '-c',
        '-p',
        classFile,
      ]);
    } on ProcessException catch (e, s) {
      throw DisassemblerFailed(className: entryName, cause: e, stackTrace: s);
    }
    final stdout = process.stdout.fold<List<int>>([], (a, b) => a..addAll(b));
    final stderr = process.stderr.fold<List<int>>([], (a, b) => a..addAll(b));
    final int exitCode;
    try {
      exitCode = await process.exitCode.timeout(timeout);
    } on TimeoutException catch (e, s) {
      process.kill();
      throw DisassemblerFailed(className: entryName, cause: e, stackTrace: s);
    }
    final out = utf8.decode(await stdout, allowMalformed: true);
    final err = utf8.decode(await stderr, allowMalformed: true);
    if (exitCode != 0) {
      throw DisassemblerFailed(className: entryName, cause: 'javap exit $exitCode: ${'$out\n$err'.trim()}');
    }
    return out;
  }

  static Future<Process> _defaultStart(String executable, List<String> arguments) =>
      Process.start(executable, arguments, runInShell: false);
}

final javapServiceProvider = Provider<JavapService>(
  (Ref ref) => JavapService(ref.watch(workspaceStoreServiceProvider), ref.watch(inspectionServiceProvider)),
);
