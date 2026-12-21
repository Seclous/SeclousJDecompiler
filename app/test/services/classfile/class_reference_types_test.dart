import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_parser.dart';

import '../../helpers/class_file_builder.dart';

/// How `parseReferences` tells the ways a class names another apart (connection types, F12.2).
void main() {
  test('supertypes, annotation types, type uses and generic-only types are told apart', () {
    final refs = ClassFileParser.parseReferences(
      buildClassFile(
        name: 'com/acme/Foo',
        superName: 'com/b/Base',
        interfaces: ['com/b/Iface'],
        signature: '<T:Lcom/g/Bound;>Lcom/b/Base;Lcom/b/Iface;',
        annotations: [const TestAnnotation('Lcom/ann/Ann;')],
        fields: [const TestMember(0x0002, 'items', 'Ljava/util/List;', signature: 'Ljava/util/List<Lcom/g/Item;>;')],
        methods: [
          const TestMember(
            0x0001,
            'map',
            '(Ljava/util/Map;)Lcom/g/Outer\$Inner;',
            signature: '(Ljava/util/Map<Ljava/lang/String;+Lcom/g/Value;>;)Lcom/g/Outer<TT;>.Inner;',
          ),
        ],
        refs: const [TestRef(TestRefKind.method, 'com/m/Svc', 'call', '()V')],
      ),
    );
    expect(refs.supertypes, {'com/b/Base', 'com/b/Iface'});
    expect(refs.annotationTypes, {'com/ann/Ann'});
    expect(refs.typeUses, containsAll(['java/util/List', 'java/util/Map', r'com/g/Outer$Inner']));
    // Named only as supertype / owner of a member reference: no type use.
    expect(refs.typeUses, isNot(contains('com/b/Base')));
    expect(refs.typeUses, isNot(contains('com/m/Svc')));
    expect(refs.types, containsAll(['com/b/Base', 'com/b/Iface', 'com/ann/Ann', 'com/m/Svc', 'java/util/List']));
    expect(refs.signatureTypes, {'com/g/Bound', 'com/g/Item', 'java/lang/String', 'com/g/Value', 'com/g/Outer'});
  });

  test('operands of new / checkcast / ldc make a supertype a type use too', () {
    final refs = ClassFileParser.parseReferences(
      buildClassFile(
        superName: 'com/b/Base',
        methods: [
          TestMember(
            0x0001,
            'make',
            '()V',
            code: true,
            // new #4; checkcast #4; return — #4 = the super class constant (after this class's UTF-8 + class, its UTF-8).
            bytecode: (_) => const [0xBB, 0x00, 0x04, 0xC0, 0x00, 0x04, 0xB1],
          ),
        ],
      ),
    );
    expect(refs.supertypes, {'com/b/Base'});
    expect(refs.typeUses, contains('com/b/Base'));
  });

  group('addSignatureTypes', () {
    Set<String> types(String signature) {
      final result = <String>{};
      ClassFileParser.addSignatureTypes(signature, result);
      return result;
    }

    test('class types with arguments, wildcards, arrays and inner classes', () {
      expect(types('Ljava/util/Map<*Lcom/a/K;-[Lcom/a/V;>;'), {'java/util/Map', 'com/a/K', 'com/a/V'});
      expect(types('Lcom/a/O<Lcom/a/X;>.I<Lcom/a/Y;>.J;'), {
        'com/a/O',
        'com/a/X',
        r'com/a/O$I',
        'com/a/Y',
        r'com/a/O$I$J',
      });
      expect(types('<E:Ljava/lang/Object;K::Lcom/a/Cmp<TK;>;>(TE;[I)TK;^Lcom/a/Ex;'), {
        'java/lang/Object',
        'com/a/Cmp',
        'com/a/Ex',
      });
      expect(types('TT;'), isEmpty);
    });

    test('malformed input keeps what was read', () {
      expect(types('Lcom/a/A<Lcom/a/B;'), {'com/a/A', 'com/a/B'});
      expect(types('<T'), isEmpty);
      expect(types(''), isEmpty);
    });
  });

  test('classNameInString accepts qualified class names only', () {
    expect(ClassFileParser.classNameInString('com.acme.Foo'), 'com/acme/Foo');
    expect(ClassFileParser.classNameInString(r'com/acme/Foo$Bar'), r'com/acme/Foo$Bar');
    for (final value in ['Foo', 'server.port', 'com.acme.', 'com..Foo', 'a b.C', 'com.acme.Foo()', 'x' * 600]) {
      expect(ClassFileParser.classNameInString(value), isNull, reason: value);
    }
  });
}
