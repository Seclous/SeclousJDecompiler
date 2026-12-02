import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/services/extraction/disk_name_allocator.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_in.dart';
import 'package:seclous_jdecompiler/services/extraction/long_path.dart';
import 'package:seclous_jdecompiler/services/scan/archive_scanner.dart';
import 'package:seclous_jdecompiler/services/workspace/finding_kind_in.dart';
import 'package:seclous_jdecompiler/services/zip/byte_source.dart';
import 'package:seclous_jdecompiler/services/zip/crc32.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

/// Thrown out of [ArchiveExtractor.run] when the extraction was cancelled.
final class ExtractCancelledException implements Exception {
  const ExtractCancelledException();
}

/// Writes archives byte-identically into `<root>/<sha256>/…` (F2): one folder per unique archive,
/// portable escaped names ([DiskNameAllocator]), CRC32 + size verified for every entry.
///
/// Original bytes are never changed: an entry whose checksum doesn't match is kept as read and
/// reported. Zip-slip names, encrypted entries and unsupported methods are skipped (the scan has
/// already reported them). A full disk aborts the whole run; any other problem stays with its entry
/// or archive. Meant to run in a background isolate (all I/O is synchronous, yields regularly).
final class ArchiveExtractor {
  static const _hashChunk = 1024 * 1024;
  static const _yieldInterval = Duration(milliseconds: 30);
  static const _progressInterval = Duration(milliseconds: 100);

  /// `<workspace>/extracted` (absolute).
  final String root;
  final void Function(ExtractedArchiveIn archive) onArchive;
  final void Function(ExtractProgressIn progress) onProgress;
  final bool Function() isCancelled;

  ArchiveExtractor({required String root, required this.onArchive, required this.onProgress, required this.isCancelled})
    : root = LongPath.of(root);

  final _yieldWatch = Stopwatch();
  final _progressWatch = Stopwatch();

  /// Nested sources needed by later tasks (`ExtractTaskIn.sourceKey`) → their absolute path once written.
  final _sources = <String, String?>{};
  var _archivesDone = 0;
  var _archivesTotal = 0;
  var _filesWritten = 0;
  var _bytesWritten = 0;
  String? _currentPath;

  /// Deletes every folder below [root] that isn't in [keep] (left over from cancelled runs or from
  /// archives that are no longer in the inventory), then extracts [tasks] in order (parents first).
  /// Returns the number of archives extracted.
  Future<int> run(List<ExtractTaskIn> tasks, {required Set<String> keep}) async {
    _yieldWatch.start();
    _progressWatch.start();
    _archivesTotal = tasks.length;
    for (final task in tasks) {
      if (task case ExtractTaskIn(:final parentSha256?, :final entryName?)) {
        _sources[ExtractTaskIn.sourceKey(parentSha256, entryName)] = null;
      }
    }

    final rootDir = Directory(root)..createSync(recursive: true);
    for (final child in rootDir.listSync(followLinks: false)) {
      if (!keep.contains(p.basename(child.path))) await _delete(child);
    }

    var extracted = 0;
    for (final task in tasks) {
      _currentPath = task.displayPath;
      _report(force: true);
      final source = task.sourcePath ?? _sources[ExtractTaskIn.sourceKey(task.parentSha256!, task.entryName!)];
      // No source: the parent (or this entry of it) could not be extracted; its own finding says why.
      if (source != null) {
        final result = await _extract(task, source);
        if (result.extracted) extracted++;
        onArchive(result);
      }
      _archivesDone++;
    }
    _currentPath = null;
    _report(force: true);
    return extracted;
  }

  Future<ExtractedArchiveIn> _extract(ExtractTaskIn task, String sourcePath) async {
    ExtractedArchiveIn notExtracted(FindingKindIn kind, String detail) => ExtractedArchiveIn(
      sha256: task.sha256,
      extracted: false,
      findings: [ExtractFindingIn(kind: kind, path: task.displayPath, detail: detail)],
    );

    final FileByteSource source;
    try {
      source = FileByteSource.open(LongPath.of(sourcePath));
    } on PathNotFoundException catch (e) {
      return notExtracted(FindingKindIn.archiveChanged, e.toString());
    } on FileSystemException catch (e) {
      return notExtracted(FindingKindIn.permissionDenied, e.toString());
    }

    try {
      final actual = await _hash(source);
      if (actual != task.sha256) {
        return notExtracted(FindingKindIn.archiveChanged, 'SHA-256 $actual, expected ${task.sha256}');
      }

      final target = p.join(root, task.sha256);
      await _delete(Directory(target));
      Directory(target).createSync(recursive: true);

      final ZipReader reader;
      try {
        reader = ZipReader.open(source);
      } on ZipFormatException {
        // Reported by the scan; nothing to extract.
        return ExtractedArchiveIn(sha256: task.sha256, extracted: true, problemCount: 1);
      } on ZipUnsupportedException {
        return ExtractedArchiveIn(sha256: task.sha256, extracted: true, problemCount: 1);
      }
      return await _extractEntries(task, reader, target);
    } on FileSystemException catch (e) {
      if (ExceptionMapper.isDiskFull(e)) rethrow;
      return notExtracted(FindingKindIn.permissionDenied, e.toString());
    } finally {
      source.close();
    }
  }

  Future<ExtractedArchiveIn> _extractEntries(ExtractTaskIn task, ZipReader reader, String target) async {
    final allocator = DiskNameAllocator();
    final createdDirectories = <String>{target};
    final entries = <ExtractedEntryIn>[];
    final problems = _ProblemCollector(task.displayPath);

    void ensureDirectory(String path) {
      if (createdDirectories.add(path)) Directory(path).createSync(recursive: true);
    }

    for (final entry in reader.entries) {
      await _checkpoint();
      if (ArchiveScanner.isUnsafeEntryName(entry.name)) {
        problems.skipped++;
        continue;
      }
      final diskPath = allocator.allocate(entry.name, isDirectory: entry.isDirectory);
      final absolute = p.joinAll([target, ...diskPath.split('/')]);
      final storedDiskPath = diskPath == _trimSlash(entry.name) ? null : diskPath;

      if (entry.isDirectory) {
        ensureDirectory(absolute);
        entries.add(
          ExtractedEntryIn(
            name: entry.name,
            diskPath: storedDiskPath,
            isDirectory: true,
            size: 0,
            crc32: 0,
            verified: true,
          ),
        );
        continue;
      }
      if (entry.isEncrypted || !entry.isSupportedMethod) {
        problems.skipped++;
        continue;
      }

      ensureDirectory(p.dirname(absolute));
      final int crc;
      final int size;
      try {
        (crc, size) = _write(reader, entry, absolute);
      } on ZipFormatException catch (e) {
        _deleteFile(absolute);
        problems.add(FindingKindIn.archiveCorrupt, '${entry.name}: ${e.message}', entryPath: null);
        continue;
      } on FileSystemException catch (e) {
        if (ExceptionMapper.isDiskFull(e)) rethrow;
        _deleteFile(absolute);
        problems.add(FindingKindIn.writeFailed, e.toString(), entryPath: entry.name);
        continue;
      }

      final verified = crc == entry.crc32 && size == entry.uncompressedSize;
      if (!verified) {
        problems.add(
          FindingKindIn.checksumMismatch,
          'CRC32 ${_hex(crc)} / $size bytes, declared ${_hex(entry.crc32)} / ${entry.uncompressedSize} bytes',
          entryPath: entry.name,
        );
      }
      entries.add(
        ExtractedEntryIn(
          name: entry.name,
          diskPath: storedDiskPath,
          isDirectory: false,
          size: size,
          crc32: crc,
          verified: verified,
        ),
      );
      _filesWritten++;
      _bytesWritten += size;
      final key = ExtractTaskIn.sourceKey(task.sha256, entry.name);
      if (_sources.containsKey(key)) _sources[key] ??= absolute;
      _report();
    }

    return ExtractedArchiveIn(
      sha256: task.sha256,
      extracted: true,
      entries: entries,
      findings: problems.findings(),
      problemCount: problems.count,
    );
  }

  /// Streams [entry] into [path]; returns the CRC32 and size of what was written.
  static (int, int) _write(ZipReader reader, ZipEntryIn entry, String path) {
    final crc = Crc32();
    var size = 0;
    final file = File(path).openSync(mode: FileMode.writeOnly);
    try {
      reader.readEntry(entry, (chunk) {
        file.writeFromSync(chunk);
        crc.add(chunk);
        size += chunk.length;
        return true;
      });
    } finally {
      file.closeSync();
    }
    return (crc.value, size);
  }

  static String _trimSlash(String name) => name.endsWith('/') ? name.substring(0, name.length - 1) : name;

  static String _hex(int value) => value.toRadixString(16).padLeft(8, '0');

  static void _deleteFile(String path) {
    try {
      File(path).deleteSync();
    } on FileSystemException {
      // Nothing was created, or it can't be removed; the next run starts this archive from scratch.
    }
  }

  Future<void> _delete(FileSystemEntity entity) async {
    if (!entity.existsSync()) return;
    entity.deleteSync(recursive: true);
    await _checkpoint();
  }

  Future<String> _hash(ByteSource source) async {
    final output = _DigestSink();
    final input = sha256.startChunkedConversion(output);
    for (var offset = 0; offset < source.length; offset += _hashChunk) {
      input.add(source.read(offset, (source.length - offset).clamp(0, _hashChunk)));
      await _checkpoint();
    }
    input.close();
    return output.value.toString();
  }

  /// Lets the event loop run (cancel messages) and throws if the extraction was cancelled.
  Future<void> _checkpoint() async {
    if (_yieldWatch.elapsed >= _yieldInterval) {
      await Future<void>.delayed(Duration.zero);
      _yieldWatch.reset();
    }
    if (isCancelled()) throw const ExtractCancelledException();
  }

  void _report({bool force = false}) {
    if (!force && _progressWatch.elapsed < _progressInterval) return;
    _progressWatch.reset();
    onProgress(
      ExtractProgressIn(
        archivesDone: _archivesDone,
        archivesTotal: _archivesTotal,
        filesWritten: _filesWritten,
        bytesWritten: _bytesWritten,
        currentPath: _currentPath,
      ),
    );
  }
}

/// Aggregates entry problems to one finding per archive and kind (decision log: aggregated findings).
final class _ProblemCollector {
  final String archivePath;
  final _first = <FindingKindIn, (String, String)>{};
  final _counts = <FindingKindIn, int>{};

  /// Entries skipped without a new finding (the scan reported them).
  var skipped = 0;

  _ProblemCollector(this.archivePath);

  int get count => skipped + _counts.values.fold(0, (a, b) => a + b);

  /// [entryPath] `null` → the finding points at the archive itself.
  void add(FindingKindIn kind, String detail, {required String? entryPath}) {
    _first.putIfAbsent(kind, () => (entryPath == null ? archivePath : '$archivePath!/$entryPath', detail));
    _counts[kind] = (_counts[kind] ?? 0) + 1;
  }

  List<ExtractFindingIn> findings() => [
    for (final MapEntry(key: kind, value: (path, detail)) in _first.entries)
      ExtractFindingIn(
        kind: kind,
        path: path,
        detail: _counts[kind] == 1 ? detail : '$detail (+${_counts[kind]! - 1} more)',
      ),
  ];
}

final class _DigestSink implements Sink<Digest> {
  Digest? _value;

  Digest get value => _value!;

  @override
  void add(Digest data) => _value = data;

  @override
  void close() {}
}
