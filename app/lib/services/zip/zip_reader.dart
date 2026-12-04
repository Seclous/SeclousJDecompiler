import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:seclous_jdecompiler/services/zip/byte_source.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';

/// One entry of a ZIP central directory.
final class ZipEntryIn {
  /// Original name as stored (decoded as UTF-8 if flagged, CP437 otherwise; `/` separators as stored).
  final String name;
  final int method;
  final int flags;
  final int crc32;
  final int compressedSize;
  final int uncompressedSize;

  /// Offset of the local header as declared in the central directory (not yet corrected by the prefix).
  final int localHeaderOffset;

  const ZipEntryIn({
    required this.name,
    required this.method,
    required this.flags,
    required this.crc32,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localHeaderOffset,
  });

  static const methodStored = 0;
  static const methodDeflated = 8;

  bool get isDirectory => name.endsWith('/') || name.endsWith(r'\');
  bool get isEncrypted => flags & 0x1 != 0;
  bool get isSupportedMethod => method == methodStored || method == methodDeflated;
}

/// Streaming reader of a ZIP central directory (decision log: own reader, not `package:archive`).
///
/// Only the central directory is held in memory; entry data is read on demand. Handles ZIP64, data
/// prefixed to the archive (`.jmod` header, self-extracting stubs: offsets are corrected by the
/// difference between the declared and the actual central-directory position), stored and deflated
/// entries.
final class ZipReader {
  static const _eocdSignature = 0x06054b50;
  static const _eocdSize = 22;
  static const _zip64LocatorSignature = 0x07064b50;
  static const _zip64LocatorSize = 20;
  static const _zip64EocdSignature = 0x06064b50;
  static const _zip64EocdSize = 56;
  static const _centralSignature = 0x02014b50;
  static const _centralHeaderSize = 46;
  static const _localSignature = 0x04034b50;
  static const _localHeaderSize = 30;
  static const _maxCommentLength = 0xFFFF;
  static const _chunkSize = 64 * 1024;

  final ByteSource _source;

  /// All entries in central-directory order.
  final List<ZipEntryIn> entries;

  /// Added to declared offsets to get positions in [_source].
  final int _offsetDelta;

  ZipReader._(this._source, this.entries, this._offsetDelta);

  /// Reads the central directory of [source]. Throws [ZipFormatException] if it isn't a readable ZIP.
  /// The caller keeps ownership of [source].
  factory ZipReader.open(ByteSource source) {
    final eocdPos = _findEocd(source);
    final eocd = _Bytes(source.read(eocdPos, _eocdSize));
    if (eocd.u16(4) != 0 || eocd.u16(6) != 0) throw const ZipUnsupportedException('Multi-disk archives');

    var entryCount = eocd.u16(10);
    var cdSize = eocd.u32(12);
    var cdOffset = eocd.u32(16);
    var cdEnd = eocdPos;

    if (entryCount == 0xFFFF || cdSize == 0xFFFFFFFF || cdOffset == 0xFFFFFFFF) {
      final zip64Pos = _findZip64Eocd(source, eocdPos);
      if (zip64Pos != null) {
        final zip64 = _Bytes(source.read(zip64Pos, _zip64EocdSize));
        entryCount = zip64.u64(32);
        cdSize = zip64.u64(40);
        cdOffset = zip64.u64(48);
        cdEnd = zip64Pos;
      }
    }

    final cdStart = cdEnd - cdSize;
    if (cdStart < 0) throw const ZipFormatException('Central directory exceeds the data');
    final delta = cdStart - cdOffset;
    final cd = _Bytes(source.read(cdStart, cdSize));

    final entries = <ZipEntryIn>[];
    var pos = 0;
    for (var i = 0; i < entryCount; i++) {
      if (pos + _centralHeaderSize > cd.length || cd.u32(pos) != _centralSignature) {
        throw ZipFormatException('Bad central directory header #$i');
      }
      final flags = cd.u16(pos + 8);
      final nameLength = cd.u16(pos + 28);
      final extraLength = cd.u16(pos + 30);
      final commentLength = cd.u16(pos + 32);
      final next = pos + _centralHeaderSize + nameLength + extraLength + commentLength;
      if (next > cd.length) throw ZipFormatException('Central directory header #$i is truncated');

      var compressedSize = cd.u32(pos + 20);
      var uncompressedSize = cd.u32(pos + 24);
      var localOffset = cd.u32(pos + 42);
      final nameBytes = cd.view(pos + _centralHeaderSize, nameLength);

      // ZIP64 extended information (header id 0x0001): only the fields that overflowed, in this order.
      var extra = pos + _centralHeaderSize + nameLength;
      final extraEnd = extra + extraLength;
      while (extra + 4 <= extraEnd) {
        final id = cd.u16(extra);
        final size = cd.u16(extra + 2);
        if (id == 0x0001) {
          var field = extra + 4;
          final fieldEnd = (field + size).clamp(field, extraEnd);
          if (uncompressedSize == 0xFFFFFFFF && field + 8 <= fieldEnd) {
            uncompressedSize = cd.u64(field);
            field += 8;
          }
          if (compressedSize == 0xFFFFFFFF && field + 8 <= fieldEnd) {
            compressedSize = cd.u64(field);
            field += 8;
          }
          if (localOffset == 0xFFFFFFFF && field + 8 <= fieldEnd) localOffset = cd.u64(field);
          break;
        }
        extra += 4 + size;
      }

      entries.add(
        ZipEntryIn(
          name: decodeName(nameBytes, utf8Flag: flags & 0x800 != 0),
          method: cd.u16(pos + 10),
          flags: flags,
          crc32: cd.u32(pos + 16),
          compressedSize: compressedSize,
          uncompressedSize: uncompressedSize,
          localHeaderOffset: localOffset,
        ),
      );
      pos = next;
    }
    return ZipReader._(source, List.unmodifiable(entries), delta);
  }

  /// Decodes an entry name: UTF-8 if flagged, otherwise CP437 (the ZIP default). Names that aren't
  /// flagged but are valid UTF-8 and non-ASCII are taken as UTF-8 too (many tools omit the flag).
  static String decodeName(List<int> bytes, {required bool utf8Flag}) {
    if (utf8Flag || bytes.every((b) => b < 0x80)) return utf8.decode(bytes, allowMalformed: true);
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return String.fromCharCodes(bytes.map((b) => b < 0x80 ? b : _cp437High.codeUnitAt(b - 0x80)));
    }
  }

  /// Position of the first byte of [entry]'s data.
  int _dataStart(ZipEntryIn entry) {
    final headerPos = entry.localHeaderOffset + _offsetDelta;
    final header = _Bytes(_source.read(headerPos, _localHeaderSize));
    if (header.u32(0) != _localSignature) throw ZipFormatException('Bad local header of ${entry.name}');
    return headerPos + _localHeaderSize + header.u16(26) + header.u16(28);
  }

  void _checkReadable(ZipEntryIn entry) {
    if (entry.isEncrypted) throw ZipUnsupportedException('Encrypted entry ${entry.name}');
    if (!entry.isSupportedMethod) throw ZipUnsupportedException('Compression method ${entry.method} of ${entry.name}');
  }

  /// Streams the uncompressed bytes of [entry] in chunks to [onChunk]. If [onChunk] returns `false`,
  /// reading stops early (e.g. after the first bytes of a header).
  void readEntry(ZipEntryIn entry, bool Function(Uint8List chunk) onChunk) {
    _checkReadable(entry);
    final start = _dataStart(entry);
    if (start + entry.compressedSize > _source.length) throw ZipFormatException('Data of ${entry.name} is truncated');

    if (entry.method == ZipEntryIn.methodStored) {
      for (var offset = 0; offset < entry.compressedSize; offset += _chunkSize) {
        final count = (entry.compressedSize - offset).clamp(0, _chunkSize);
        if (!onChunk(_source.read(start + offset, count))) return;
      }
      return;
    }

    final filter = RawZLibFilter.inflateFilter(raw: true);
    bool drain({bool end = false}) {
      List<int>? out;
      while ((out = _processed(filter, end: end)) != null) {
        if (out!.isNotEmpty && !onChunk(out is Uint8List ? out : Uint8List.fromList(out))) return false;
      }
      return true;
    }

    // Small first reads keep header peeks (class version, nested-archive magic) cheap.
    var chunk = 512;
    for (var offset = 0; offset < entry.compressedSize; offset += chunk) {
      chunk = offset == 0 ? 512 : _chunkSize;
      final count = (entry.compressedSize - offset).clamp(0, chunk);
      filter.process(_source.read(start + offset, count), 0, count);
      if (!drain()) return;
    }
    filter.process(const [], 0, 0);
    drain(end: true);
  }

  static List<int>? _processed(RawZLibFilter filter, {required bool end}) {
    try {
      return filter.processed(flush: false, end: end);
    } on FormatException catch (e) {
      throw ZipFormatException('Invalid deflate data: ${e.message}');
    } on ZipFormatException {
      rethrow;
    } catch (e) {
      // dart:io reports zlib errors as plain exceptions/strings depending on the platform.
      throw ZipFormatException('Invalid deflate data: $e');
    }
  }

  /// The first [count] uncompressed bytes of [entry] (fewer if the entry is shorter).
  Uint8List readPrefix(ZipEntryIn entry, int count) {
    final builder = BytesBuilder(copy: false);
    readEntry(entry, (chunk) {
      builder.add(chunk);
      return builder.length < count;
    });
    final bytes = builder.takeBytes();
    return bytes.length <= count ? bytes : Uint8List.sublistView(bytes, 0, count);
  }

  /// All uncompressed bytes of [entry].
  Uint8List readAll(ZipEntryIn entry) {
    final builder = BytesBuilder(copy: false);
    readEntry(entry, (chunk) {
      builder.add(chunk);
      return true;
    });
    return builder.takeBytes();
  }

  /// Fallback detection for ZIPs that don't start with a local header (data prefixed to the archive,
  /// a split-archive marker `PK\7\8`, an empty archive): `true` if the last 64 KiB hold an end-of-central-
  /// directory record whose comment ends exactly at the end of [source] and the central directory it
  /// points to can be read. An empty central directory only counts when the record starts the data
  /// (a real empty ZIP), and multi-disk archives count (opening them reports them as unsupported).
  static bool hasCentralDirectory(ByteSource source) {
    if (source.length < _eocdSize) return false;
    final searchStart = (source.length - _eocdSize - _maxCommentLength).clamp(0, source.length);
    final tail = _Bytes(source.read(searchStart, source.length - searchStart));
    int? eocdPos;
    for (var i = tail.length - _eocdSize; i >= 0; i--) {
      if (tail.u32(i) == _eocdSignature && i + _eocdSize + tail.u16(i + 20) == tail.length) {
        eocdPos = searchStart + i;
        break;
      }
    }
    if (eocdPos == null) return false;
    try {
      final reader = ZipReader.open(source);
      return reader.entries.isNotEmpty || eocdPos == 0;
    } on ZipUnsupportedException {
      return true;
    } on ZipFormatException {
      return false;
    }
  }

  static int _findEocd(ByteSource source) {
    if (source.length < _eocdSize) throw const ZipFormatException('Too short for a ZIP archive');
    final searchStart = (source.length - _eocdSize - _maxCommentLength).clamp(0, source.length);
    final tail = _Bytes(source.read(searchStart, source.length - searchStart));
    for (var i = tail.length - _eocdSize; i >= 0; i--) {
      if (tail.u32(i) != _eocdSignature) continue;
      // The comment must end exactly at the end of the data (rules out the signature inside a comment);
      // tolerate trailing garbage only if no exact match exists (handled by continuing the search).
      if (i + _eocdSize + tail.u16(i + 20) == tail.length) return searchStart + i;
    }
    for (var i = tail.length - _eocdSize; i >= 0; i--) {
      if (tail.u32(i) == _eocdSignature) return searchStart + i;
    }
    throw const ZipFormatException('End of central directory not found');
  }

  static int? _findZip64Eocd(ByteSource source, int eocdPos) {
    final locatorPos = eocdPos - _zip64LocatorSize;
    if (locatorPos < 0) return null;
    final locator = _Bytes(source.read(locatorPos, _zip64LocatorSize));
    if (locator.u32(0) != _zip64LocatorSignature) return null;

    bool isZip64Eocd(int pos) =>
        pos >= 0 && pos + _zip64EocdSize <= source.length && _Bytes(source.read(pos, 4)).u32(0) == _zip64EocdSignature;

    // Usually directly before the locator; otherwise at the declared (possibly prefix-shifted) offset.
    final adjacent = locatorPos - _zip64EocdSize;
    if (isZip64Eocd(adjacent)) return adjacent;
    final declared = locator.u64(8);
    if (isZip64Eocd(declared)) return declared;
    throw const ZipFormatException('ZIP64 end of central directory not found');
  }

  /// Characters 0x80–0xFF of code page 437.
  static const _cp437High =
      'ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀'
      'αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■ ';
}

/// Little-endian reads on a byte list.
extension type _Bytes(Uint8List bytes) {
  int get length => bytes.length;
  int u16(int i) => bytes[i] | bytes[i + 1] << 8;
  int u32(int i) => u16(i) | u16(i + 2) << 16;
  int u64(int i) => u32(i) + u32(i + 4) * 0x100000000;
  Uint8List view(int start, int count) => Uint8List.sublistView(bytes, start, start + count);
}
