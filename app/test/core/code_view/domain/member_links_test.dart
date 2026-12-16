import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/member_links.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';

MemberReferenceEntity member(String owner, String name, String descriptor, {bool method = true, String sha = 'a'}) =>
    MemberReferenceEntity(
      ownerClass: owner,
      kind: method ? XrefMemberKind.method : XrefMemberKind.field,
      name: name,
      descriptor: descriptor,
      archiveSha256: sha,
      archivePath: '/data/$sha.jar',
      entryName: '$owner.class',
    );

/// `linked text → target labels` in source order.
List<String> links(
  String source, {
  List<MemberReferenceEntity> declared = const [],
  List<MemberReferenceEntity> referenced = const [],
}) => [
  for (final l in MemberLinks.resolve(
    source,
    JavaTokenizer.tokenize(source),
    declared: declared,
    referenced: referenced,
  ))
    '${source.substring(l.start, l.end)} → ${[for (final t in l.targets) t.label].join(' | ')}',
];

void main() {
  const invoice = '''
package com.acme.app;

import com.acme.model.Money;
import java.util.ArrayList;
import java.util.List;

public class Invoice {
   private final List<Invoice.Line> lines = new ArrayList<>();

   public void add(String text, Money price) {
      this.lines.add(new Invoice.Line(text, price));
   }

   public Money total() {
      return this.lines.stream().map(Invoice.Line::price).reduce(Money::plus).orElseThrow();
   }

   public Runnable printer() {
      return new Runnable() {
         public void run() {
            Invoice.this.lines.forEach(l -> System.out.println(l.text()));
         }
      };
   }

   static record Line(String text, Money price) {
   }
}
''';
  final declared = [
    member('com/acme/app/Invoice', 'lines', 'Ljava/util/List;', method: false),
    member('com/acme/app/Invoice', 'add', '(Ljava/lang/String;Lcom/acme/model/Money;)V'),
    member('com/acme/app/Invoice', 'total', '()Lcom/acme/model/Money;'),
    member('com/acme/app/Invoice', 'printer', '()Ljava/lang/Runnable;'),
  ];
  final referenced = [
    member('com/acme/model/Money', 'plus', '(Lcom/acme/model/Money;)Lcom/acme/model/Money;', sha: 'model'),
    member(r'com/acme/app/Invoice$Line', 'price', '()Lcom/acme/model/Money;'),
    member(r'com/acme/app/Invoice$Line', 'text', '()Ljava/lang/String;'),
    member('com/acme/app/Invoice', 'lines', 'Ljava/util/List;', method: false), // from Invoice$1
  ];

  test('declarations, this-qualified fields, method references and calls into other classes', () {
    expect(links(invoice, declared: declared, referenced: referenced), [
      'lines → Invoice.lines', // field declaration
      'add → Invoice.add(String, Money)', // method declaration; List.add (JDK) is not referenced
      'lines → Invoice.lines', // this.lines
      'total → Invoice.total()',
      'lines → Invoice.lines',
      'price → Invoice.Line.price()', // Invoice.Line::price
      'plus → Money.plus(Money)', // Money::plus
      'printer → Invoice.printer()',
      'lines → Invoice.lines', // Invoice.this.lines (referenced by the anonymous class)
      'text → Invoice.Line.text()', // l.text()
    ]);
  });

  test('own members via this:: / Own. / Own:: are linked (no self references in the index); declarations flagged', () {
    const source = '''
package com.acme.app;

public class Invoice {
   private static int helper(int x) { return x; }

   void run(List<Integer> l, Other o) {
      helper(1);
      Invoice.helper(2);
      l.forEach(Invoice::helper);
      l.forEach(this::helper);
      o.helper(3);
   }
}
''';
    final own = [member('com/acme/app/Invoice', 'helper', '(I)I')];
    final resolved = MemberLinks.resolve(source, JavaTokenizer.tokenize(source), declared: own, referenced: const []);
    expect(
      [for (final l in resolved) (source.substring(l.start, l.end), l.declaration)],
      [
        ('helper', true),
        ('helper', false), // helper(1)
        ('helper', false), // Invoice.helper(2)
        ('helper', false), // Invoice::helper
        ('helper', false), // this::helper
        // o.helper(3): another class's method, not indexed → not linked
      ],
    );
    expect(resolved.every((l) => l.targets.single == own.single), isTrue);
  });

  test('parameters, locals and JDK calls are not linked; neither is anything without candidates', () {
    expect(links('class A { void m(int lines) { int total = lines; } }', declared: declared), isEmpty);
    expect(links(invoice), isEmpty);
  });

  test('overloads: declarations by parameter types, uses offer every candidate', () {
    const source = '''
class A {
   void put(String key) { }
   void put(java.util.List<String> keys, int n) { }
   <T> void put(T value, final int... more) { }
   void go(B b) { b.put(1); put("x"); }
}
''';
    final overloads = [
      member('A', 'put', '(Ljava/lang/String;)V'),
      member('A', 'put', '(Ljava/util/List;I)V'),
      member('A', 'put', '(Ljava/lang/Object;[I)V'),
      member('A', 'go', '(LB;)V'),
    ];
    final otherPut = member('B', 'put', '(I)V', sha: 'b');
    expect(links(source, declared: overloads, referenced: [otherPut]), [
      'put → A.put(String)',
      'put → A.put(List, int)',
      // Type variable T erases to Object: no exact match, so by count (2): both two-parameter overloads.
      'put → A.put(List, int) | A.put(Object, int[])',
      'go → A.go(B)',
      'put → B.put(int)', // b.put: only referenced members
      'put → A.put(String) | A.put(List, int) | A.put(Object, int[]) | B.put(int)', // unqualified
    ]);
  });

  test('annotation arguments and nested-class bodies are not declarations of the shown class', () {
    const source = '''
class A {
   @Named(value = "x") String value;
   static class B { String value; }
}
''';
    expect(links(source, declared: [member('A', 'value', 'Ljava/lang/String;', method: false)]), ['value → A.value']);
  });

  test('labels and equality of member references', () {
    final a = member('a/B', 'x', 'I', method: false);
    expect(a, member('a/B', 'x', 'I', method: false));
    expect(a.hashCode, member('a/B', 'x', 'I', method: false).hashCode);
    expect(a, isNot(member('a/B', 'x', 'J', method: false)));
    expect(a.label, 'B.x');
    expect(member('B', 'm', '([[Ljava/lang/String;J)V').label, 'B.m(String[][], long)');
  });

  group('declarations without a member link', () {
    const source = '''
package a;

public class Order {
   static final String NAME;
   private Order() {
      this(0);
   }
   public Order(int count) {
      new Order();
   }
   Order(String name, java.util.List<String> tags) {
      this.helper(new Order(1));
   }
   static {
      NAME = "static {";
   }
   void helper(Order o) {
      Runnable r = () -> { static_ok(); };
   }
}
''';
    final tokens = JavaTokenizer.tokenize(source);
    String? at(CodeRange? range) => range == null ? null : '${source.substring(range.start, range.end)}@$range';
    CodeRange range(String text, {int from = 0}) {
      final start = source.indexOf(text, from);
      return (start: start, end: start + text.length);
    }

    test('constructors by erased parameter types, then by count, else the first one', () {
      CodeRange? ctor(String descriptor) => MemberLinks.constructorDeclaration(source, tokens, 'Order', descriptor);
      expect(at(ctor('()V')), at(range('Order', from: source.indexOf('private Order'))));
      expect(at(ctor('(I)V')), at(range('Order', from: source.indexOf('public Order'))));
      expect(at(ctor('(Ljava/lang/String;Ljava/util/List;)V')), at(range('Order', from: source.indexOf('   Order(S'))));
      // Synthetic parameters (enum constructors): no exact and no count match → the first one.
      expect(at(ctor('(Ljava/lang/String;IJZ)V')), at(range('Order', from: source.indexOf('private Order'))));
      // `new Order(` and `this(` are no declarations; another class name finds nothing.
      expect(MemberLinks.constructorDeclaration(source, tokens, 'Line', '()V'), isNull);
    });

    test('the static initializer: `static {` in the class body, not in a string', () {
      expect(
        at(MemberLinks.staticInitializer(source, tokens)),
        at(range('static', from: source.indexOf('   static {'))),
      );
      const none = 'class A {\n   static int x;\n   void m() { String s = "static {"; }\n}\n';
      expect(MemberLinks.staticInitializer(none, JavaTokenizer.tokenize(none)), isNull);
    });
  });
}
