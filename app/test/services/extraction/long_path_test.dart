import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/services/extraction/long_path.dart';
import 'package:seclous_jdecompiler/services/zip/crc32.dart';

void main() {
  group('LongPath.of', () {
    test('prefixes Windows paths and normalizes separators', () {
      expect(LongPath.of(r'C:\ws\extracted', isWindows: true), r'\\?\C:\ws\extracted');
      expect(LongPath.of('C:/ws/extracted', isWindows: true), r'\\?\C:\ws\extracted');
    });

    test('uses the UNC form for network paths and keeps prefixed paths', () {
      expect(LongPath.of(r'\\server\share\ws', isWindows: true), r'\\?\UNC\server\share\ws');
      expect(LongPath.of(r'\\?\C:\ws', isWindows: true), r'\\?\C:\ws');
    });

    test('leaves paths unchanged on Linux', () {
      expect(LongPath.of('/home/u/ws', isWindows: false), '/home/u/ws');
    });
  });

  group('Crc32', () {
    test('matches the standard check value', () {
      expect(Crc32.of(ascii.encode('123456789')), 0xCBF43926);
      expect(Crc32.of(const []), 0);
    });

    test('is incremental', () {
      final crc = Crc32()
        ..add(ascii.encode('1234'))
        ..add(ascii.encode('56789'));
      expect(crc.value, 0xCBF43926);
    });
  });
}
