import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/member_links.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/source_links.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/usage_locator.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';

import 'member_links_test.dart' show member;

void main() {
  const source = '''
package com.acme.app;

import com.acme.model.Money;

public class Invoice {
    private Money total;

    void add(Rate rate, Money other) {
        total = total.plus(other);
        total = rate.plus(1);
        Runnable r = this::reset;
        int c = other.cents;
    }
}
''';
  final tokens = JavaTokenizer.tokenize(source);

  const plusMoney = XrefTarget.ofMember(
    'com/acme/model/Money',
    kind: XrefMemberKind.method,
    name: 'plus',
    descriptor: '(Lcom/acme/model/Money;)Lcom/acme/model/Money;',
  );

  /// `line:text` of the found range (1-based line), or null.
  String? find(
    XrefTarget target, {
    List<MemberReferenceEntity> referenced = const [],
    List<TypeMatch> typeLinks = const [],
  }) {
    final range = UsageLocator.find(
      source,
      tokens,
      target,
      memberLinks: MemberLinks.resolve(source, tokens, declared: const [], referenced: referenced),
      typeLinks: typeLinks,
    );
    if (range == null) return null;
    final line = '\n'.allMatches(source.substring(0, range.start)).length + 1;
    return '$line:${source.substring(range.start, range.end)}';
  }

  test('the first member link whose candidates contain the target (owner, name, descriptor)', () {
    final referenced = [
      member('com/acme/model/Rate', 'plus', '(I)Lcom/acme/model/Money;'),
      member('com/acme/model/Money', 'plus', plusMoney.memberDescriptor!),
    ];
    expect(find(plusMoney, referenced: referenced), '9:plus');
    // Another descriptor is not the target: no link matches, the plain name is the fallback.
    const otherPlus = XrefTarget.ofMember(
      'com/acme/model/Money',
      kind: XrefMemberKind.method,
      name: 'plus',
      descriptor: '(J)Lcom/acme/model/Money;',
    );
    expect(find(otherPlus, referenced: referenced), '9:plus');
  });

  test('without links: method calls and method references by name, fields after a dot', () {
    expect(find(plusMoney), '9:plus');
    const reset = XrefTarget.ofMember(
      'com/acme/app/Base',
      kind: XrefMemberKind.method,
      name: 'reset',
      descriptor: '()V',
    );
    expect(find(reset), '11:reset');
    const cents = XrefTarget.ofMember(
      'com/acme/model/Money',
      kind: XrefMemberKind.field,
      name: 'cents',
      descriptor: 'J',
    );
    expect(find(cents), '12:cents');
    // `total` never follows a dot (an inherited field): its first use as a name.
    const total = XrefTarget.ofMember('com/acme/app/X', kind: XrefMemberKind.field, name: 'total', descriptor: 'I');
    expect(find(total), '6:total');
    const missing = XrefTarget.ofMember('a/B', kind: XrefMemberKind.method, name: 'nope', descriptor: '()V');
    expect(find(missing), isNull);
  });

  test('classes: a type link outside the imports first, then the import, then the simple name', () {
    const money = XrefTarget.ofClass('com/acme/model/Money');
    final importStart = source.indexOf('Money;');
    final fieldStart = source.indexOf('Money total');
    expect(
      find(
        money,
        typeLinks: [
          (start: importStart, end: importStart + 5, className: 'com/acme/model/Money'),
          (start: fieldStart, end: fieldStart + 5, className: 'com/acme/model/Money'),
        ],
      ),
      '6:Money',
    );
    expect(
      find(money, typeLinks: [(start: importStart, end: importStart + 5, className: 'com/acme/model/Money')]),
      '3:Money',
    );
    // No links: the first simple name outside package / import lines.
    expect(find(money), '6:Money');
    expect(find(const XrefTarget.ofClass(r'com/acme/app/Outer$Rate')), '8:Rate');
    expect(find(const XrefTarget.ofClass('com/acme/Unknown')), isNull);
  });

  test("a class's use of its own member is never its declaration", () {
    const own = '''
class Invoice {
    private int helper(int x) { return x; }
    private int count;

    void run() {
        count = helper(count);
    }
}
''';
    final ownTokens = JavaTokenizer.tokenize(own);
    final declared = [member('Invoice', 'helper', '(I)I'), member('Invoice', 'count', 'I', method: false)];
    String? findOwn(XrefTarget target, {required bool withLinks}) {
      final range = UsageLocator.find(
        own,
        ownTokens,
        target,
        memberLinks: withLinks
            ? MemberLinks.resolve(own, ownTokens, declared: declared, referenced: declared)
            : MemberLinks.resolve(
                own,
                ownTokens,
                declared: declared,
                referenced: const [],
              ).where((l) => l.declaration).toList(),
        typeLinks: const [],
      );
      if (range == null) return null;
      return '${'\n'.allMatches(own.substring(0, range.start)).length + 1}:${own.substring(range.start, range.end)}';
    }

    const helper = XrefTarget.ofMember('Invoice', kind: XrefMemberKind.method, name: 'helper', descriptor: '(I)I');
    const count = XrefTarget.ofMember('Invoice', kind: XrefMemberKind.field, name: 'count', descriptor: 'I');
    expect(findOwn(helper, withLinks: true), '6:helper');
    // Unlinked uses (the plain-name fallback) skip the declarations too.
    expect(findOwn(helper, withLinks: false), '6:helper');
    expect(findOwn(count, withLinks: false), '6:count');
  });

  test('findAll lists every use in source order; sites carry line number and line text', () {
    const multi = '''
package com.acme;

import com.acme.model.Money;

class Invoice {
    private int helper(int x) { return x; }

    void run(Money m) {
        helper(1);
        int y = helper(
            helper(2));
    }
}
''';
    final multiTokens = JavaTokenizer.tokenize(multi);
    const helper = XrefTarget.ofMember(
      'com/acme/Invoice',
      kind: XrefMemberKind.method,
      name: 'helper',
      descriptor: '(I)I',
    );
    final declared = [member('com/acme/Invoice', 'helper', '(I)I')];
    final links = MemberLinks.resolve(multi, multiTokens, declared: declared, referenced: declared);
    final uses = UsageLocator.findAll(multi, multiTokens, helper, memberLinks: links, typeLinks: const []);
    expect(uses, hasLength(3)); // the declaration is not a use
    expect(UsageLocator.find(multi, multiTokens, helper, memberLinks: links, typeLinks: const []), uses.first);

    final sites = UsageSite.all(multi, uses);
    expect(
      [for (final s in sites) '${s.line}:${s.lineText}'],
      ['9:helper(1);', '10:int y = helper(', '11:helper(2));'],
    );
    expect(multi.substring(sites[2].range.start, sites[2].range.end), 'helper');

    // A class: its uses outside the import lines (the import only counts when nothing else does).
    final money = UsageLocator.findAll(
      multi,
      multiTokens,
      const XrefTarget.ofClass('com/acme/model/Money'),
      memberLinks: const [],
      typeLinks: const [],
    );
    expect([for (final s in UsageSite.all(multi, money)) s.line], [8]);
  });
}
