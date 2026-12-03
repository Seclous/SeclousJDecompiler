import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/bytecode_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';

List<(String, CodeTokenKind)> tokens(String text) => [
  for (final t in BytecodeTokenizer.tokenize(text)) (text.substring(t.start, t.end), t.kind),
];

void main() {
  test('instruction lines: offset, mnemonic, constant-pool index, operands, comment', () {
    expect(tokens('       1: invokespecial #1                  // Method java/lang/Object."<init>":()V'), [
      ('1:', CodeTokenKind.label),
      ('invokespecial', CodeTokenKind.opcode),
      ('#1', CodeTokenKind.label),
      ('// Method java/lang/Object."<init>":()V', CodeTokenKind.comment),
    ]);
    expect(tokens('      12: bipush        -10'), [
      ('12:', CodeTokenKind.label),
      ('bipush', CodeTokenKind.opcode),
      ('-10', CodeTokenKind.number),
    ]);
    expect(tokens('       8: invokedynamic #19,  0'), [
      ('8:', CodeTokenKind.label),
      ('invokedynamic', CodeTokenKind.opcode),
      ('#19', CodeTokenKind.label),
      ('0', CodeTokenKind.number),
    ]);
  });

  test('switch-table rows have an offset but no mnemonic', () {
    expect(tokens('                 0: 28'), [('0:', CodeTokenKind.label), ('28', CodeTokenKind.number)]);
  });

  test('other lines are highlighted as Java; offsets span several lines (CRLF too)', () {
    const text = 'Compiled from "A.java"\r\npublic class com.acme.A {\n    Code:\n       0: return\n}';
    expect(tokens(text), [
      ('Compiled', CodeTokenKind.type),
      ('"A.java"', CodeTokenKind.string),
      ('public', CodeTokenKind.keyword),
      ('class', CodeTokenKind.keyword),
      ('A', CodeTokenKind.type),
      ('Code', CodeTokenKind.type),
      ('0:', CodeTokenKind.label),
      ('return', CodeTokenKind.opcode),
    ]);
    expect(BytecodeTokenizer.tokenize(''), isEmpty);
  });
}
