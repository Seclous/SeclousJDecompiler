import 'dart:io';
import 'dart:typed_data';

import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';

/// Random-access, read-only bytes: a file on disk or a buffer in memory (a decompressed nested archive).
///
/// Reads are synchronous; the scanner runs in a background isolate.
abstract interface class ByteSource {
  int get length;

  /// Reads exactly [count] bytes at [offset]; throws [ZipFormatException] past the end (truncated data).
  Uint8List read(int offset, int count);

  void close();
}

/// A file opened read-only.
final class FileByteSource implements ByteSource {
  final RandomAccessFile _file;

  @override
  final int length;

  FileByteSource._(this._file, this.length);

  /// Opens [path] read-only (inputs are never modified).
  factory FileByteSource.open(String path) {
    final file = File(path).openSync();
    try {
      return FileByteSource._(file, file.lengthSync());
    } catch (_) {
      file.closeSync();
      rethrow;
    }
  }

  @override
  Uint8List read(int offset, int count) {
    _checkRange(offset, count, length);
    _file.setPositionSync(offset);
    final buffer = Uint8List(count);
    var read = 0;
    while (read < count) {
      final n = _file.readIntoSync(buffer, read);
      if (n == 0) throw const ZipFormatException('Unexpected end of file');
      read += n;
    }
    return buffer;
  }

  @override
  void close() => _file.closeSync();
}

/// Bytes in memory.
final class MemoryByteSource implements ByteSource {
  final Uint8List _bytes;

  MemoryByteSource(this._bytes);

  @override
  int get length => _bytes.length;

  @override
  Uint8List read(int offset, int count) {
    _checkRange(offset, count, length);
    return Uint8List.sublistView(_bytes, offset, offset + count);
  }

  @override
  void close() {}
}

void _checkRange(int offset, int count, int length) {
  if (offset < 0 || count < 0 || offset + count > length) {
    throw ZipFormatException('Read of $count bytes at $offset exceeds the data ($length bytes)');
  }
}
