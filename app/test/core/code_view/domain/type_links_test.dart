import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/type_links.dart';

/// `(linked text, target)` for [source] with internal-name [targets].
List<(String, String)> links(String source, List<String> targets, {String? topLevelClass}) => [
  for (final link in TypeLinks.resolve(
    source,
    JavaTokenizer.tokenize(source).identifiers,
    targets,
    (t) => t,
    topLevelClass: topLevelClass,
  ))
    (source.substring(link.start, link.end), link.target),
];

void main() {
  test('imports and simple names through single-type imports', () {
    const source = '''
package com.acme.app;

import com.acme.model.Customer;
import java.util.List;

public class Invoice {
    private Customer customer;
    private List<Customer> all;
}
''';
    expect(links(source, ['com/acme/model/Customer', 'com/acme/model/Other']), [
      ('Customer', 'com/acme/model/Customer'),
      ('Customer', 'com/acme/model/Customer'),
      ('Customer', 'com/acme/model/Customer'),
    ]);
  });

  test('a single-type import shadows a same-package class of the same name', () {
    const source = 'package a;\nimport b.Foo;\nclass X { Foo f; }';
    expect(links(source, ['a/Foo', 'b/Foo']).map((l) => l.$2).toSet(), {'b/Foo'});
  });

  test('same package, wildcard imports, qualified names, nested classes through their outer class', () {
    const source = '''
package a;
import c.*;
import d.Outer;
class X {
  Same s; Wild w; e.Qualified q; Outer.Inner i; e.Qualified.Deep d;
}
''';
    expect(links(source, ['a/Same', 'c/Wild', 'e/Qualified', r'd/Outer$Inner', r'e/Qualified$Deep', 'd/Outer']), [
      ('Outer', 'd/Outer'),
      ('Same', 'a/Same'),
      ('Wild', 'c/Wild'),
      ('Qualified', 'e/Qualified'),
      ('Outer', 'd/Outer'),
      ('Inner', r'd/Outer$Inner'),
      ('Qualified', 'e/Qualified'),
      ('Deep', r'e/Qualified$Deep'),
    ]);
  });

  test('own nested classes resolve by their simple name', () {
    const source = 'package a;\npublic class Invoice {\n  Line line;\n  static class Line {}\n}';
    expect(links(source, [r'a/Invoice$Line'], topLevelClass: 'a/Invoice'), [
      ('Line', r'a/Invoice$Line'),
      ('Line', r'a/Invoice$Line'),
    ]);
  });

  test('fields, locals, member access and unknown names stay plain', () {
    const source = 'package a;\nclass X { void m(Foo foo) { foo.Bar(); Unknown u; java.util.List l; } }';
    expect(links(source, ['a/Foo', 'a/Bar']), [('Foo', 'a/Foo')]);
  });

  test('default package and no targets', () {
    expect(links('class X { Foo f; }', ['Foo']), [('Foo', 'Foo')]);
    expect(links('class X { Foo f; }', const []), isEmpty);
  });

  test('annotations and static imports', () {
    const source = 'package a;\nimport static b.Util.helper;\nimport b.Ann;\n@Ann class X {}';
    expect(links(source, ['b/Ann', 'b/Util']), [('Util', 'b/Util'), ('Ann', 'b/Ann'), ('Ann', 'b/Ann')]);
  });
}
