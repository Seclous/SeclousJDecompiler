import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// An entry for [buildZip].
final class ZipTestEntry {
  final String name;
  final List<int> data;
  final bool deflate;
  final bool encrypted;

  /// Overrides the compression method written into the headers (data stays as is).
  final int? method;

  /// Raw name bytes (e.g. CP437); [name] is ignored when set.
  final List<int>? rawName;
  final bool utf8Flag;

  /// Overrides the CRC-32 written into the headers (to simulate corrupt data).
  final int? crc;

  ZipTestEntry(
    this.name,
    this.data, {
    this.deflate = true,
    this.encrypted = false,
    this.method,
    this.rawName,
    this.utf8Flag = false,
    this.crc,
  });

  /// A directory entry.
  ZipTestEntry.dir(this.name)
    : data = const [],
      deflate = false,
      encrypted = false,
      method = null,
      rawName = null,
      utf8Flag = false,
      crc = null;
}

/// Minimal class-file header with the given [major] version (plus some filler bytes).
Uint8List classBytes(int major, {int minor = 0}) => Uint8List.fromList([
  0xCA,
  0xFE,
  0xBA,
  0xBE,
  minor >> 8,
  minor & 0xff,
  major >> 8,
  major & 0xff,
  ...List.filled(64, 7),
]);

/// Writes a ZIP archive in memory, independently of the reader under test.
///
/// [prefix] is prepended (e.g. the 4-byte `.jmod` header) without correcting offsets, like `jmod` does.
/// [zip64] writes ZIP64 end records and marks the classic fields as overflowed.
Uint8List buildZip(List<ZipTestEntry> entries, {List<int> prefix = const [], bool zip64 = false, String comment = ''}) {
  final out = BytesBuilder();
  final central = BytesBuilder();

  for (final e in entries) {
    final name = e.rawName ?? utf8.encode(e.name);
    final compressed = e.deflate ? ZLibEncoder(raw: true).convert(e.data) : e.data;
    final method = e.method ?? (e.deflate ? 8 : 0);
    final flags = (e.encrypted ? 0x1 : 0) | (e.utf8Flag ? 0x800 : 0);
    final crc = e.crc ?? crc32(e.data);
    final offset = out.length;

    out
      ..add(_u32(0x04034b50))
      ..add(_u16(20))
      ..add(_u16(flags))
      ..add(_u16(method))
      ..add(_u32(0)) // time + date
      ..add(_u32(crc))
      ..add(_u32(compressed.length))
      ..add(_u32(e.data.length))
      ..add(_u16(name.length))
      ..add(_u16(0))
      ..add(name)
      ..add(compressed);

    central
      ..add(_u32(0x02014b50))
      ..add(_u16(20))
      ..add(_u16(20))
      ..add(_u16(flags))
      ..add(_u16(method))
      ..add(_u32(0))
      ..add(_u32(crc))
      ..add(_u32(compressed.length))
      ..add(_u32(e.data.length))
      ..add(_u16(name.length))
      ..add(_u16(0))
      ..add(_u16(0))
      ..add(_u16(0))
      ..add(_u16(0))
      ..add(_u32(0))
      ..add(_u32(offset))
      ..add(name);
  }

  final cdOffset = out.length;
  final cd = central.takeBytes();
  out.add(cd);

  if (zip64) {
    final zip64Offset = out.length;
    out
      ..add(_u32(0x06064b50))
      ..add(_u64(44))
      ..add(_u16(45))
      ..add(_u16(45))
      ..add(_u32(0))
      ..add(_u32(0))
      ..add(_u64(entries.length))
      ..add(_u64(entries.length))
      ..add(_u64(cd.length))
      ..add(_u64(cdOffset))
      ..add(_u32(0x07064b50))
      ..add(_u32(0))
      ..add(_u64(zip64Offset))
      ..add(_u32(1));
  }

  final commentBytes = utf8.encode(comment);
  out
    ..add(_u32(0x06054b50))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(zip64 ? 0xFFFF : entries.length))
    ..add(_u16(zip64 ? 0xFFFF : entries.length))
    ..add(_u32(zip64 ? 0xFFFFFFFF : cd.length))
    ..add(_u32(zip64 ? 0xFFFFFFFF : cdOffset))
    ..add(_u16(commentBytes.length))
    ..add(commentBytes);

  return Uint8List.fromList([...prefix, ...out.takeBytes()]);
}

/// `.jmod` header ("JM", version 1.0).
const jmodHeader = [0x4A, 0x4D, 0x01, 0x00];

int crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = crc & 1 != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}

List<int> _u16(int v) => [v & 0xff, v >> 8 & 0xff];
List<int> _u32(int v) => [..._u16(v & 0xffff), ..._u16(v >> 16 & 0xffff)];
List<int> _u64(int v) => [..._u32(v & 0xFFFFFFFF), ..._u32(v ~/ 0x100000000)];
