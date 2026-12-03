import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';

/// `(text, kind)` of every token.
List<(String, CodeTokenKind)> tokens(String text) => [
  for (final t in JavaTokenizer.tokenize(text).tokens) (text.substring(t.start, t.end), t.kind),
];

List<String> identifiers(String text) => [
  for (final id in JavaTokenizer.tokenize(text).identifiers) text.substring(id.start, id.end),
];

void main() {
  test('keywords, literals, types and plain identifiers', () {
    expect(tokens('public final class Foo extends Bar<T> { int x = null; boolean b = true; }'), [
      ('public', CodeTokenKind.keyword),
      ('final', CodeTokenKind.keyword),
      ('class', CodeTokenKind.keyword),
      ('Foo', CodeTokenKind.type),
      ('extends', CodeTokenKind.keyword),
      ('Bar', CodeTokenKind.type),
      ('T', CodeTokenKind.type),
      ('int', CodeTokenKind.keyword),
      ('null', CodeTokenKind.literal),
      ('boolean', CodeTokenKind.keyword),
      ('true', CodeTokenKind.literal),
    ]);
    expect(identifiers('Foo x = MAX_VALUE;'), ['Foo', 'x', 'MAX_VALUE']);
  });

  test('constants are not types', () {
    expect(JavaTokenizer.isTypeName('Foo'), isTrue);
    expect(JavaTokenizer.isTypeName('T'), isTrue);
    expect(JavaTokenizer.isTypeName('URLConnection'), isTrue);
    expect(JavaTokenizer.isTypeName('MAX_VALUE'), isFalse);
    expect(JavaTokenizer.isTypeName('foo'), isFalse);
    expect(JavaTokenizer.isTypeName(r'$Proxy'), isFalse);
  });

  test('comments, including unterminated ones, hide keywords and identifiers', () {
    const text = '// class A\nint a; /* class B */ int b; /** doc */\n/* open';
    expect(tokens(text), [
      ('// class A', CodeTokenKind.comment),
      ('int', CodeTokenKind.keyword),
      ('/* class B */', CodeTokenKind.comment),
      ('int', CodeTokenKind.keyword),
      ('/** doc */', CodeTokenKind.comment),
      ('/* open', CodeTokenKind.comment),
    ]);
    expect(identifiers(text), ['a', 'b']);
  });

  test('strings, escapes, chars, text blocks; an unterminated string ends at the line end', () {
    const text = 's = "a \\"class\\" b"; c = \'\\\'\'; t = """\n  "quoted" class\n"""; u = "open\nint';
    expect(tokens(text), [
      ('"a \\"class\\" b"', CodeTokenKind.string),
      ("'\\''", CodeTokenKind.string),
      ('"""\n  "quoted" class\n"""', CodeTokenKind.string),
      ('"open', CodeTokenKind.string),
      ('int', CodeTokenKind.keyword),
    ]);
  });

  test('numbers in every notation; digits inside identifiers are not numbers', () {
    expect(tokens('a1 = 0x1F_FFL + 0b1010 + 1_000 + 3.14f + .5 + 1e-10d + 2E+3 + 07;').map((t) => t.$1), [
      '0x1F_FFL',
      '0b1010',
      '1_000',
      '3.14f',
      '.5',
      '1e-10d',
      '2E+3',
      '07',
    ]);
    expect(tokens('a1b2 _3'), isEmpty);
  });

  test('annotations, qualified annotations and @interface', () {
    const text = '@Override @javax.annotation.Nullable public @interface Marker {}';
    expect(tokens(text), [
      ('@Override', CodeTokenKind.annotation),
      ('@javax.annotation.Nullable', CodeTokenKind.annotation),
      ('public', CodeTokenKind.keyword),
      ('@interface', CodeTokenKind.keyword),
      ('Marker', CodeTokenKind.type),
    ]);
    expect(identifiers(text), ['Override', 'javax', 'annotation', 'Nullable', 'Marker']);
  });

  test('contextual keywords, non-sealed, unicode identifiers', () {
    expect(tokens('sealed interface S permits A {} non-sealed class Ä {} var x = nonsense;'), [
      ('sealed', CodeTokenKind.keyword),
      ('interface', CodeTokenKind.keyword),
      ('S', CodeTokenKind.type),
      ('permits', CodeTokenKind.keyword),
      ('A', CodeTokenKind.type),
      ('non-sealed', CodeTokenKind.keyword),
      ('class', CodeTokenKind.keyword),
      ('var', CodeTokenKind.keyword),
    ]);
    expect(identifiers('class Ä { int größe; }'), ['Ä', 'größe']);
  });

  test('tokens are sorted and never overlap', () {
    const text = '@A("x") class B { /* c */ int d = 1; String e = "f"; }';
    final list = JavaTokenizer.tokenize(text).tokens;
    for (var i = 1; i < list.length; i++) {
      expect(list[i].start, greaterThanOrEqualTo(list[i - 1].end));
    }
    expect(JavaTokenizer.tokenize('').tokens, isEmpty);
  });

  test('CodeToken equality', () {
    expect(const CodeToken(1, 2, CodeTokenKind.number), const CodeToken(1, 2, CodeTokenKind.number));
    expect(const CodeToken(1, 2, CodeTokenKind.number).hashCode, const CodeToken(1, 2, CodeTokenKind.number).hashCode);
    expect(const CodeToken(1, 2, CodeTokenKind.number).toString(), 'CodeToken(1, 2, number)');
  });
}
