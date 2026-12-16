import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/source_links.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';

ClassInfoEntity info({required List<MemberEntity> fields, required List<MemberEntity> methods}) =>
    ClassInfoEntity(major: 65, minor: 0, accessFlags: 0, internalName: 'a/Order', fields: fields, methods: methods);

void main() {
  const source = '''
package a;

public class Order {
   private int count;
   static {
      System.out.println();
   }
   public Order(int count) {
      this.count = count;
   }
   int count() {
      return this.count;
   }
   int count(int add) {
      return this.count + add;
   }
}
''';
  final links = SourceLinks.resolve(
    text: source,
    sha256: 'a',
    topLevelClass: 'a/Order',
    typeTargets: const [],
    classInfo: info(
      fields: const [MemberEntity(accessFlags: 0, name: 'count', descriptor: 'I')],
      methods: const [
        MemberEntity(accessFlags: 0, name: '<clinit>', descriptor: '()V'),
        MemberEntity(accessFlags: 0, name: '<init>', descriptor: '(I)V'),
        MemberEntity(accessFlags: 0, name: 'count', descriptor: '()I'),
        MemberEntity(accessFlags: 0, name: 'count', descriptor: '(I)I'),
      ],
    ),
    memberTargets: const [],
  );
  int? lineOf(String name, String descriptor) {
    final at = links.declarationOf(name, descriptor);
    return at == null ? null : '\n'.allMatches(source.substring(0, at.start)).length + 1;
  }

  test('declarationOf finds fields, overloaded methods, the constructor and the static initializer', () {
    expect(lineOf('count', 'I'), 4);
    expect(lineOf('<clinit>', '()V'), 5);
    expect(lineOf('<init>', '(I)V'), 8);
    expect(lineOf('count', '()I'), 11);
    expect(lineOf('count', '(I)I'), 14);
  });

  test('declarationOf is null for what the source does not declare', () {
    expect(lineOf('missing', '()V'), isNull);
    expect(lineOf('<init>', '(Ljava/lang/String;)V'), 8); // only one constructor: the first one
    final bare = SourceLinks.resolve(
      text: 'class Order {\n}\n',
      sha256: 'a',
      topLevelClass: 'a/Order',
      typeTargets: const [],
      classInfo: null,
      memberTargets: const [],
    );
    expect(bare.declarationOf('<init>', '()V'), isNull); // implicit constructor
    expect(bare.declarationOf('<clinit>', '()V'), isNull);
    expect(bare.declarationOf('count', 'I'), isNull); // class file not known yet
  });
}
