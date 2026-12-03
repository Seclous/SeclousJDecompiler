import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/inspection/inspection_in.dart';
import 'package:seclous_jdecompiler/services/zip/byte_source.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

/// Where the bytes of an archive come from.
sealed class ArchiveSourceIn {
  const ArchiveSourceIn();
}

/// The archive is this file: an input on disk, or the extracted copy of a nested archive.
final class FileArchiveSourceIn extends ArchiveSourceIn {
  final String path;

  /// Size the scan recorded; a different size means the file changed since.
  final int expectedSize;

  const FileArchiveSourceIn(this.path, this.expectedSize);
}

/// The archive is entry [entryName] of [parent] (not extracted yet).
final class NestedArchiveSourceIn extends ArchiveSourceIn {
  final ArchiveSourceIn parent;
  final String entryName;

  const NestedArchiveSourceIn(this.parent, this.entryName);
}

/// Opens archives for reading (synchronous; runs inside a background isolate).
///
/// Nested archives that aren't extracted are decompressed from their parent: in memory up to
/// [memoryLimit], larger ones into a temporary file in [tempDirectory] that is deleted on close.
/// Inputs are only ever opened read-only.
final class ArchiveOpener {
  /// Same limit as the scanner.
  static const defaultMemoryLimit = 64 * 1024 * 1024;

  final String tempDirectory;
  final int memoryLimit;

  const ArchiveOpener({required this.tempDirectory, this.memoryLimit = defaultMemoryLimit});

  /// Opens [source], runs [body] with its central directory and closes everything again.
  ///
  /// Throws [ZipFormatException] / [ZipUnsupportedException] for unreadable archives and
  /// [ArchiveSourceChangedException] if a file is gone or its size differs from the scan.
  T read<T>(ArchiveSourceIn source, T Function(ZipReader reader) body) {
    final bytes = open(source);
    try {
      return body(ZipReader.open(bytes));
    } finally {
      bytes.close();
    }
  }

  /// The bytes of the archive at [source]; the caller closes them.
  ByteSource open(ArchiveSourceIn source) {
    switch (source) {
      case FileArchiveSourceIn(:final path, :final expectedSize):
        final FileByteSource file;
        try {
          file = FileByteSource.open(path);
        } on PathNotFoundException {
          throw ArchiveSourceChangedException(path);
        }
        if (file.length != expectedSize) {
          file.close();
          throw ArchiveSourceChangedException(path);
        }
        return file;
      case NestedArchiveSourceIn(:final parent, :final entryName):
        return read(parent, (reader) => openEntry(reader, entryName));
    }
  }

  /// The bytes of the nested archive [entryName] (first entry of that name) of the open archive [reader];
  /// the caller closes them. Throws [ZipFormatException] if there is no such entry.
  ByteSource openEntry(ZipReader reader, String entryName) {
    final entry = reader.entries.where((e) => e.name == entryName).firstOrNull;
    if (entry == null) throw ZipFormatException('Entry $entryName not found');
    if (entry.uncompressedSize <= memoryLimit) return MemoryByteSource(reader.readAll(entry));
    return _toTempFile(reader, entry);
  }

  ByteSource _toTempFile(ZipReader reader, ZipEntryIn entry) {
    Directory(tempDirectory).createSync(recursive: true);
    final temp = File(p.join(tempDirectory, 'nested-${DateTime.now().microsecondsSinceEpoch}-${entry.crc32}.tmp'));
    final sink = temp.openSync(mode: FileMode.writeOnly);
    try {
      reader.readEntry(entry, (chunk) {
        sink.writeFromSync(chunk);
        return true;
      });
    } catch (_) {
      sink.closeSync();
      _deleteQuietly(temp);
      rethrow;
    }
    sink.closeSync();
    return _TempFileByteSource(temp, FileByteSource.open(temp.path));
  }

  static void _deleteQuietly(File file) {
    try {
      file.deleteSync();
    } on FileSystemException {
      // Best effort; a leftover only takes disk space inside the workspace's `tmp/`.
    }
  }
}

/// A temporary file that is deleted when closed.
final class _TempFileByteSource implements ByteSource {
  final File _file;
  final FileByteSource _source;

  _TempFileByteSource(this._file, this._source);

  @override
  int get length => _source.length;

  @override
  Uint8List read(int offset, int count) => _source.read(offset, count);

  @override
  void close() {
    _source.close();
    ArchiveOpener._deleteQuietly(_file);
  }
}
