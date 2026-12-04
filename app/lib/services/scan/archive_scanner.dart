import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/inspection/archive_metadata.dart';
import 'package:seclous_jdecompiler/services/scan/scan_in.dart';
import 'package:seclous_jdecompiler/services/zip/byte_source.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

/// Thrown out of [ArchiveScanner.scan] when the scan was cancelled.
final class ScanCancelledException implements Exception {
  const ScanCancelledException();
}

/// Walks the inputs and inventories every archive (F1): detection by magic bytes, recursion into
/// nested archives up to [maxDepth], SHA-256 dedup, class versions, zip-slip/corruption findings.
///
/// Nothing is written except temporary copies of large nested archives in [tempDirectory] (removed
/// again right away). Meant to run in a background isolate: all I/O is synchronous, and the scanner
/// yields to the event loop regularly so that cancellation messages get through.
final class ArchiveScanner {
  static const defaultMaxDepth = 10;

  /// Nested archives up to this size are scanned in memory, larger ones via a temporary file.
  static const defaultMemoryLimit = 64 * 1024 * 1024;

  static const _zipMagic = [0x50, 0x4b, 0x03, 0x04];
  static const _jmodMagic = [0x4a, 0x4d, 0x01, 0x00];
  static const _classMagic = [0xca, 0xfe, 0xba, 0xbe];
  static const _minZipSize = 22;
  static const _hashChunk = 1024 * 1024;
  static const _yieldInterval = Duration(milliseconds: 30);
  static const _progressInterval = Duration(milliseconds: 100);

  static const _knownKinds = {
    'jar', 'war', 'ear', 'zip', 'jmod', 'aar', 'sar', 'rar', 'har', 'par', 'kar', 'nar', 'hpi', 'jpi', 'apk', //
  };

  final int maxDepth;
  final int memoryLimit;
  final String tempDirectory;
  final void Function(ScanProgressIn progress) onProgress;
  final bool Function() isCancelled;

  ArchiveScanner({
    required this.tempDirectory,
    required this.onProgress,
    required this.isCancelled,
    this.maxDepth = defaultMaxDepth,
    this.memoryLimit = defaultMemoryLimit,
  });

  final _archives = <_ArchiveBuilder>[];
  final _bySha = <String, int>{};
  final _locations = <ArchiveLocationIn>[];
  final _looseClasses = <LooseClassIn>[];
  final _findings = <ScanFindingIn>[];
  final _yieldWatch = Stopwatch();
  final _progressWatch = Stopwatch();
  var _filesTotal = 0;
  var _filesDone = 0;
  var _discovering = true;
  var _tempCounter = 0;
  String? _currentPath;

  /// Scans [inputs]. Throws [ScanCancelledException] when [isCancelled] turns `true`.
  Future<ScanResultIn> scan(List<ScanInputIn> inputs) async {
    _yieldWatch.start();
    _progressWatch.start();

    final files = <(int, String)>[];
    for (final input in inputs) {
      await _discover(input, files);
    }
    _discovering = false;
    _report(force: true);

    for (final (inputId, path) in files) {
      _currentPath = path;
      await _scanFile(inputId, path);
      _filesDone++;
      _report();
      await _checkpoint();
    }
    _currentPath = null;
    _report(force: true);

    return ScanResultIn(
      archives: [for (final a in _archives) a.build()],
      locations: List.unmodifiable(_locations),
      looseClasses: List.unmodifiable(_looseClasses),
      findings: List.unmodifiable(_findings),
      filesScanned: _filesDone,
    );
  }

  /// `true` if [name] would escape the extraction directory (zip slip): `..` segments, absolute paths,
  /// drive letters (both `/` and `\` count as separators).
  static bool isUnsafeEntryName(String name) {
    final normalized = name.replaceAll(r'\', '/');
    if (normalized.startsWith('/')) return true;
    if (RegExp(r'^[A-Za-z]:').hasMatch(normalized)) return true;
    return normalized.split('/').contains('..');
  }

  /// Archive kind for display: `jmod` by header, otherwise the file extension if it's a known one.
  static String kindOf(String name, {bool jmodHeader = false}) {
    if (jmodHeader) return 'jmod';
    final ext = p.posix.extension(name.replaceAll(r'\', '/')).toLowerCase();
    final kind = ext.isEmpty ? '' : ext.substring(1);
    return _knownKinds.contains(kind) ? kind : 'zip';
  }

  /// `true` if [name]'s extension is a known archive kind (`a/b/lib.zip`).
  static bool hasArchiveExtension(String name) {
    final ext = p.posix.extension(name.replaceAll(r'\', '/')).toLowerCase();
    return ext.length > 1 && _knownKinds.contains(ext.substring(1));
  }

  // ----- discovery -----

  Future<void> _discover(ScanInputIn input, List<(int, String)> files) async {
    final type = FileSystemEntity.typeSync(input.path, followLinks: true);
    switch (type) {
      case FileSystemEntityType.file:
        files.add((input.id, input.path));
        _filesTotal++;
      case FileSystemEntityType.directory:
        final pending = [input.path];
        while (pending.isNotEmpty) {
          final dir = pending.removeLast();
          final List<FileSystemEntity> children;
          try {
            children = Directory(dir).listSync(followLinks: false)..sort((a, b) => a.path.compareTo(b.path));
          } on FileSystemException catch (e) {
            _addFinding(FindingKindIn.permissionDenied, dir, e.toString());
            continue;
          }
          // Depth-first in name order (reverse push so that the first name is processed first).
          final subdirs = <String>[];
          for (final child in children) {
            if (child is File) {
              files.add((input.id, child.path));
              _filesTotal++;
            } else if (child is Directory) {
              subdirs.add(child.path);
            }
            // Links are skipped: they could point outside the inputs or form cycles.
          }
          pending.addAll(subdirs.reversed);
          _currentPath = dir;
          _report();
          await _checkpoint();
        }
      default:
        _addFinding(FindingKindIn.inputNotFound, input.path, null);
    }
  }

  // ----- files on disk -----

  Future<void> _scanFile(int inputId, String path) async {
    final FileByteSource source;
    try {
      source = FileByteSource.open(path);
    } on FileSystemException catch (e) {
      _addFinding(FindingKindIn.permissionDenied, path, e.toString());
      return;
    }
    try {
      if (source.length < 4) return;
      final magic = source.read(0, 4);
      if (_startsWith(magic, _zipMagic) ||
          _startsWith(magic, _jmodMagic) ||
          (!_startsWith(magic, _classMagic) && ZipReader.hasCentralDirectory(source))) {
        await _scanArchive(
          source,
          inputId: inputId,
          path: path,
          kind: kindOf(path, jmodHeader: _startsWith(magic, _jmodMagic)),
          depth: 0,
          parentIndex: null,
        );
      } else if (_startsWith(magic, _classMagic) && source.length >= 8) {
        final header = source.read(0, 8);
        _looseClasses.add(
          LooseClassIn(
            inputId: inputId,
            path: path,
            size: source.length,
            minor: header[4] << 8 | header[5],
            major: header[6] << 8 | header[7],
          ),
        );
      }
    } on FileSystemException catch (e) {
      _addFinding(FindingKindIn.permissionDenied, path, e.toString());
    } on ZipFormatException catch (e) {
      _addFinding(FindingKindIn.archiveCorrupt, path, e.message);
    } finally {
      source.close();
    }
  }

  // ----- archives -----

  Future<void> _scanArchive(
    ByteSource source, {
    required int inputId,
    required String path,
    required String kind,
    required int depth,
    required int? parentIndex,
  }) async {
    final sha256 = await _hash(source);
    final existing = _bySha[sha256];
    final archiveIndex = existing ?? _archives.length;
    final locationIndex = _locations.length;
    _locations.add(
      ArchiveLocationIn(
        archiveIndex: archiveIndex,
        parentIndex: parentIndex,
        inputId: inputId,
        path: path,
        depth: depth,
      ),
    );
    // Duplicates are inventoried once; their content (and nested archives) is already known.
    if (existing != null) return;

    final archive = _ArchiveBuilder(
      sha256: sha256,
      size: source.length,
      kind: kind,
      fileName: ArchiveMetadata.fileNameOf(path),
    );
    _archives.add(archive);
    _bySha[sha256] = archiveIndex;

    final ZipReader reader;
    try {
      reader = ZipReader.open(source);
    } on ZipFormatException catch (e) {
      _addFinding(FindingKindIn.archiveCorrupt, path, e.message, sha256);
      return;
    } on ZipUnsupportedException catch (e) {
      _addFinding(FindingKindIn.unsupportedArchive, path, e.message, sha256);
      return;
    }
    archive.entryCount = reader.entries.length;

    String? unsupported;
    var unsupportedCount = 0;
    String? corrupt;
    var corruptCount = 0;

    for (final entry in reader.entries) {
      await _checkpoint();
      if (isUnsafeEntryName(entry.name)) {
        _addFinding(FindingKindIn.pathTraversal, '$path!/${entry.name}', null, sha256);
        continue;
      }
      if (entry.isDirectory) continue;
      if (ArchiveMetadata.isSignatureFile(entry.name)) archive.signed = true;
      final isManifest = ArchiveMetadata.isManifest(entry.name);
      final isPom = !isManifest && ArchiveMetadata.isPomProperties(entry.name);
      final isClass = entry.name.toLowerCase().endsWith('.class');
      if (!isClass && !isManifest && !isPom && entry.uncompressedSize < _minZipSize) continue;
      if (!entry.isSupportedMethod || entry.isEncrypted) {
        unsupported ??= entry.isEncrypted
            ? 'Encrypted entry ${entry.name}'
            : 'Compression method ${entry.method} (${entry.name})';
        unsupportedCount++;
        continue;
      }

      try {
        if (isManifest || isPom) {
          if (entry.uncompressedSize <= ArchiveMetadata.maxMetadataSize) {
            final text = ArchiveMetadata.decode(reader.readAll(entry));
            if (isManifest) {
              archive.multiRelease = ArchiveMetadata.isMultiRelease(ArchiveMetadata.parseManifest(text));
            } else if (ArchiveMetadata.coordinatesOf(entry.name, ArchiveMetadata.parseProperties(text))
                case final coordinates?) {
              archive.coordinates.add(coordinates);
            }
          }
          continue;
        }
        if (isClass) {
          final header = reader.readPrefix(entry, 8);
          if (header.length == 8 && _startsWith(header, _classMagic)) {
            final major = header[6] << 8 | header[7];
            archive.classVersions[major] = (archive.classVersions[major] ?? 0) + 1;
          }
          continue;
        }
        final magic = reader.readPrefix(entry, 4);
        final isJmod = _startsWith(magic, _jmodMagic);
        // Without a ZIP/jmod header only entries named like archives are probed for an end-of-central-
        // directory record: probing means decompressing the whole entry.
        final probe = !_startsWith(magic, _zipMagic) && !isJmod;
        if (probe && !hasArchiveExtension(entry.name)) continue;

        final nestedPath = '$path!/${entry.name}';
        if (depth + 1 > maxDepth) {
          if (probe) continue; // Unknown whether it's an archive at all: no finding.
          _addFinding(FindingKindIn.nestingTooDeep, nestedPath, 'Limit $maxDepth', sha256);
          continue;
        }
        await _scanNested(
          reader,
          entry,
          inputId: inputId,
          path: nestedPath,
          kind: kindOf(entry.name, jmodHeader: isJmod),
          depth: depth + 1,
          parentIndex: locationIndex,
          probe: probe,
        );
      } on ZipFormatException catch (e) {
        corrupt ??= '${entry.name}: ${e.message}';
        corruptCount++;
      } on ZipUnsupportedException catch (e) {
        unsupported ??= e.message;
        unsupportedCount++;
      }
    }

    // One finding per archive and problem type, not one per entry (a truncated jar has thousands).
    if (unsupported != null) {
      _addFinding(FindingKindIn.unsupportedArchive, path, _countDetail(unsupported, unsupportedCount), sha256);
    }
    if (corrupt != null) {
      _addFinding(FindingKindIn.archiveCorrupt, path, _countDetail(corrupt, corruptCount), sha256);
    }
  }

  Future<void> _scanNested(
    ZipReader reader,
    ZipEntryIn entry, {
    required int inputId,
    required String path,
    required String kind,
    required int depth,
    required int parentIndex,
    bool probe = false,
  }) async {
    if (entry.uncompressedSize <= memoryLimit) {
      final source = MemoryByteSource(reader.readAll(entry));
      if (probe && !ZipReader.hasCentralDirectory(source)) return;
      return _scanArchive(source, inputId: inputId, path: path, kind: kind, depth: depth, parentIndex: parentIndex);
    }

    await Directory(tempDirectory).create(recursive: true);
    final temp = File(p.join(tempDirectory, 'nested-${_tempCounter++}.tmp'));
    final sink = temp.openSync(mode: FileMode.writeOnly);
    try {
      reader.readEntry(entry, (chunk) {
        sink.writeFromSync(chunk);
        return true;
      });
    } finally {
      sink.closeSync();
    }
    final source = FileByteSource.open(temp.path);
    try {
      if (probe && !ZipReader.hasCentralDirectory(source)) return;
      await _scanArchive(source, inputId: inputId, path: path, kind: kind, depth: depth, parentIndex: parentIndex);
    } finally {
      source.close();
      try {
        temp.deleteSync();
      } on FileSystemException {
        // Best effort; the scan service clears the temp directory afterwards.
      }
    }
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

  // ----- helpers -----

  static String _countDetail(String first, int count) => count == 1 ? first : '$first (+${count - 1} more)';

  static bool _startsWith(Uint8List bytes, List<int> magic) {
    if (bytes.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
  }

  void _addFinding(FindingKindIn kind, String path, String? detail, [String? archiveSha256]) {
    _findings.add(ScanFindingIn(kind: kind, path: path, detail: detail, archiveSha256: archiveSha256));
  }

  /// Lets the event loop run (cancel messages) and throws if the scan was cancelled.
  Future<void> _checkpoint() async {
    if (_yieldWatch.elapsed >= _yieldInterval) {
      await Future<void>.delayed(Duration.zero);
      _yieldWatch.reset();
    }
    if (isCancelled()) throw const ScanCancelledException();
  }

  void _report({bool force = false}) {
    if (!force && _progressWatch.elapsed < _progressInterval) return;
    _progressWatch.reset();
    onProgress(
      ScanProgressIn(
        filesDone: _filesDone,
        filesTotal: _filesTotal,
        discovering: _discovering,
        archivesFound: _locations.length,
        findings: _findings.length,
        currentPath: _currentPath,
      ),
    );
  }
}

final class _ArchiveBuilder {
  final String sha256;
  final int size;
  final String kind;

  /// File name of the first location (picks the archive's own `pom.properties` in fat jars).
  final String fileName;
  var entryCount = 0;
  final classVersions = <int, int>{};
  final coordinates = <MavenCoordinatesIn>[];
  var multiRelease = false;
  var signed = false;

  _ArchiveBuilder({required this.sha256, required this.size, required this.kind, required this.fileName});

  ScannedArchiveIn build() => ScannedArchiveIn(
    sha256: sha256,
    size: size,
    kind: kind,
    entryCount: entryCount,
    classVersions: Map.unmodifiable(classVersions),
    coordinates: ArchiveMetadata.pickCoordinates(fileName, coordinates),
    multiRelease: multiRelease,
    signed: signed,
  );
}

final class _DigestSink implements Sink<Digest> {
  Digest? _value;

  Digest get value => _value!;

  @override
  void add(Digest data) => _value = data;

  @override
  void close() {}
}
