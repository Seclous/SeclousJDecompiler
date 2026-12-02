import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every message in the EN template must exist in every other ARB file and vice versa.
void main() {
  Map<String, dynamic> readArb(String name) =>
      jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map<String, dynamic>;

  Set<String> messageKeys(Map<String, dynamic> arb) => arb.keys.where((k) => !k.startsWith('@')).toSet();

  final template = messageKeys(readArb('app_en.arb'));
  final others = Directory('lib/l10n')
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => n.endsWith('.arb') && n != 'app_en.arb');

  test('there is at least one translation besides English', () {
    expect(others, isNotEmpty);
  });

  for (final file in others) {
    test('$file has exactly the keys of app_en.arb', () {
      final keys = messageKeys(readArb(file));
      expect(template.difference(keys), isEmpty, reason: 'missing in $file');
      expect(keys.difference(template), isEmpty, reason: 'unknown keys in $file');
    });

    test('$file has no empty messages', () {
      final arb = readArb(file);
      final empty = messageKeys(arb).where((k) => (arb[k] as String).trim().isEmpty);
      expect(empty, isEmpty);
    });
  }
}
