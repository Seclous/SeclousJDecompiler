import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/services/extraction/disk_name_allocator.dart';

void main() {
  group('escapeSegment', () {
    String esc(String s) => DiskNameAllocator.escapeSegment(s);

    test('keeps ordinary names, including non-ASCII ones', () {
      expect(esc('Foo.class'), 'Foo.class');
      expect(esc('Größe ä.txt'), 'Größe ä.txt');
      expect(esc('.hidden'), '.hidden');
      expect(esc(' leading'), ' leading');
    });

    test('percent-encodes characters that are illegal somewhere, and % itself', () {
      expect(esc('a:b'), 'a%3Ab');
      expect(esc(r'a\b'), 'a%5Cb');
      expect(esc('<>"|?*'), '%3C%3E%22%7C%3F%2A');
      expect(esc('100%'), '100%25');
      expect(esc('tab\there'), 'tab%09here');
      expect(esc('del\x7F'), 'del%7F');
    });

    test('encodes trailing dots and spaces, dot segments and empty segments', () {
      expect(esc('name.'), 'name%2E');
      expect(esc('name '), 'name%20');
      expect(esc('.'), '%2E');
      expect(esc('..'), '%2E%2E');
      expect(esc(''), '%_');
    });

    test('encodes the first letter of Windows device names in any case and with any extension', () {
      expect(esc('CON'), '%43ON');
      expect(esc('con.class'), '%63on.class');
      expect(esc('Aux.tar.gz'), '%41ux.tar.gz');
      expect(esc('COM1.txt'), '%43OM1.txt');
      expect(esc('lpt²'), '%6Cpt²');
      expect(esc('CONSOLE.class'), 'CONSOLE.class');
      expect(esc('COM10'), 'COM10');
    });

    test('shortens overlong segments, keeping the extension and adding a hash', () {
      final long = '${'ä' * 200}.class';
      final escaped = esc(long);
      expect(utf8.encode(escaped).length, lessThanOrEqualTo(DiskNameAllocator.maxSegmentBytes));
      expect(escaped, matches(RegExp(r'^ä+%#[0-9a-f]{8}\.class$')));
      expect(esc('${'ä' * 200}x.class'), isNot(escaped), reason: 'different originals get different hashes');
    });

    test('never cuts a percent-encoding in half when shortening', () {
      for (var pad = 0; pad < 3; pad++) {
        final escaped = esc('${'a' * (220 + pad)}${':' * 30}');
        expect(escaped, matches(RegExp(r'^a+(%3A)*%#[0-9a-f]{8}$')));
      }
    });
  });

  group('allocate', () {
    test('returns the name itself when nothing needs escaping', () {
      final allocator = DiskNameAllocator();
      expect(allocator.allocate('com/acme/A.class'), 'com/acme/A.class');
      expect(allocator.allocate('com/acme/', isDirectory: true), 'com/acme');
    });

    test('names that differ only in case get a counter before the extension', () {
      final allocator = DiskNameAllocator();
      expect(allocator.allocate('a/A.class'), 'a/A.class');
      expect(allocator.allocate('a/a.class'), 'a/a%~1.class');
      expect(allocator.allocate('a/A.CLASS'), 'a/A%~2.CLASS');
      expect(allocator.allocate('a/README'), 'a/README');
      expect(allocator.allocate('a/readme'), 'a/readme%~1');
    });

    test('duplicate entry names are both kept', () {
      final allocator = DiskNameAllocator();
      expect(allocator.allocate('x.txt'), 'x.txt');
      expect(allocator.allocate('x.txt'), 'x%~1.txt');
    });

    test('directories that differ only in case share the first spelling', () {
      final allocator = DiskNameAllocator();
      expect(allocator.allocate('Com/X.class'), 'Com/X.class');
      expect(allocator.allocate('com/Y.class'), 'Com/Y.class');
      expect(allocator.allocate('COM/x.class'), 'Com/x%~1.class');
    });

    test('a file and a directory with the same name both get a place', () {
      final allocator = DiskNameAllocator();
      expect(allocator.allocate('a'), 'a');
      expect(allocator.allocate('a/b'), 'a%~1/b');
      expect(allocator.allocate('a/c'), 'a%~1/c');
      expect(allocator.allocate('d/e'), 'd/e');
      expect(allocator.allocate('D'), 'D%~1');
    });

    test('escapes every segment', () {
      final allocator = DiskNameAllocator();
      expect(allocator.allocate('aux/con:x/./y.'), '%61ux/con%3Ax/%2E/y%2E');
      expect(allocator.allocate('a//b'), 'a/%_/b');
      expect(allocator.allocate(r'win\path\A.class'), r'win%5Cpath%5CA.class');
    });
  });
}
