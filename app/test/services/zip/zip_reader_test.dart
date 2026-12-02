import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/zip/byte_source.dart';
import 'package:seclous_jdecompiler/services/zip/zip_format_exception.dart';
import 'package:seclous_jdecompiler/services/zip/zip_reader.dart';

import '../../helpers/zip_builder.dart';

void main() {
  ZipReader open(Uint8List bytes) => ZipReader.open(MemoryByteSource(bytes));

  final random = Random(42);
  final big = Uint8List.fromList(List.generate(300 * 1024, (i) => i % 251 ^ random.nextInt(4)));

  test('reads stored and deflated entries byte-identically', () {
    final reader = open(
      buildZip([
        ZipTestEntry.dir('META-INF/'),
        ZipTestEntry('META-INF/MANIFEST.MF', 'Manifest-Version: 1.0\n'.codeUnits),
        ZipTestEntry('big.bin', big),
        ZipTestEntry('stored.bin', big, deflate: false),
      ]),
    );

    expect(reader.entries.map((e) => e.name), ['META-INF/', 'META-INF/MANIFEST.MF', 'big.bin', 'stored.bin']);
    expect(reader.entries.first.isDirectory, isTrue);
    expect(reader.readAll(reader.entries[1]), 'Manifest-Version: 1.0\n'.codeUnits);
    expect(reader.readAll(reader.entries[2]), big);
    expect(reader.readAll(reader.entries[3]), big);
    expect(reader.entries[2].uncompressedSize, big.length);
    expect(reader.entries[2].crc32, crc32(big));
  });

  test('readPrefix stops early and returns at most the requested bytes', () {
    final reader = open(
      buildZip([
        ZipTestEntry('big.bin', big),
        ZipTestEntry('tiny', [1, 2]),
      ]),
    );

    expect(reader.readPrefix(reader.entries[0], 8), big.sublist(0, 8));
    expect(reader.readPrefix(reader.entries[1], 8), [1, 2]);
  });

  test('handles a prefix before the archive (jmod header)', () {
    final reader = open(buildZip([ZipTestEntry('classes/A.class', classBytes(61))], prefix: jmodHeader));
    expect(reader.readPrefix(reader.entries.single, 8), classBytes(61).sublist(0, 8));
  });

  test('reads ZIP64 end records', () {
    final reader = open(
      buildZip([ZipTestEntry('a.txt', 'a'.codeUnits), ZipTestEntry('b.txt', 'b'.codeUnits)], zip64: true),
    );
    expect(reader.entries.map((e) => e.name), ['a.txt', 'b.txt']);
    expect(reader.readAll(reader.entries[1]), 'b'.codeUnits);
  });

  test('finds the end record behind an archive comment', () {
    final reader = open(buildZip([ZipTestEntry('a.txt', 'a'.codeUnits)], comment: 'hello PK\x05\x06 world'));
    expect(reader.entries.single.name, 'a.txt');
  });

  test('decodes names as UTF-8 (flagged or valid) and CP437 otherwise', () {
    final reader = open(
      buildZip([
        ZipTestEntry('ä-flagged.txt', [1], utf8Flag: true),
        ZipTestEntry('ö-unflagged.txt', [1]),
        ZipTestEntry('', [1], rawName: [0x84, 0x2E, 0x74]), // CP437 "ä.t"
      ]),
    );
    expect(reader.entries.map((e) => e.name), ['ä-flagged.txt', 'ö-unflagged.txt', 'ä.t']);
  });

  test('rejects non-ZIP and truncated data', () {
    expect(() => open(Uint8List(10)), throwsA(isA<ZipFormatException>()));
    expect(() => open(Uint8List(100)), throwsA(isA<ZipFormatException>()));

    final zip = buildZip([ZipTestEntry('big.bin', big)]);
    final reader = open(zip);
    // Zero the compressed data in the middle but keep the central directory (the last ~80 bytes) readable.
    final cut = Uint8List.fromList(zip)..fillRange(1000, zip.length - 200, 0);
    final broken = open(cut);
    expect(reader.readAll(reader.entries.single), big);
    expect(() => broken.readAll(broken.entries.single), throwsA(isA<ZipFormatException>()));

    final truncated = zip.sublist(0, zip.length - 30);
    expect(() => open(truncated), throwsA(isA<ZipFormatException>()));
  });

  test('refuses encrypted entries and unsupported methods', () {
    final reader = open(
      buildZip([
        ZipTestEntry('secret', [1, 2, 3], encrypted: true, deflate: false),
        ZipTestEntry('bzip2', [1, 2, 3], method: 12, deflate: false),
      ]),
    );
    expect(reader.entries[0].isEncrypted, isTrue);
    expect(reader.entries[1].isSupportedMethod, isFalse);
    expect(() => reader.readAll(reader.entries[0]), throwsA(isA<ZipUnsupportedException>()));
    expect(() => reader.readAll(reader.entries[1]), throwsA(isA<ZipUnsupportedException>()));
  });

  test('FileByteSource reads ranges and rejects reads past the end', () async {
    final temp = await Directory.systemTemp.createTemp('byte_source_test_');
    addTearDown(() => temp.delete(recursive: true));
    final file = File(p.join(temp.path, 'a.zip'))..writeAsBytesSync(buildZip([ZipTestEntry('big.bin', big)]));

    final source = FileByteSource.open(file.path);
    addTearDown(source.close);
    expect(source.length, file.lengthSync());
    expect(ZipReader.open(source).readAll(ZipReader.open(source).entries.single), big);
    expect(() => source.read(source.length - 2, 4), throwsA(isA<ZipFormatException>()));
  });
}
