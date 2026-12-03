import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_parser.dart';

import '../../helpers/class_file_builder.dart';

void main() {
  test('collects class constants, descriptor types, member references and annotation types', () {
    final bytes = buildClassFile(
      name: 'com/acme/Service',
      superName: 'com/acme/Base',
      interfaces: ['java/io/Serializable'],
      major: 61,
      access: 0x0021,
      fields: const [TestMember(0x0002, 'repo', 'Lcom/acme/Repo;')],
      methods: const [TestMember(0x0001, 'find', '([Lcom/acme/Id;I)Ljava/util/List;', code: true)],
      refs: const [
        TestRef(TestRefKind.method, 'com/acme/Repo', 'load', '(Lcom/acme/Key;)Lcom/acme/Entity;'),
        TestRef(TestRefKind.field, 'com/acme/Config', 'NAME', 'Ljava/lang/String;'),
        TestRef(TestRefKind.interfaceMethod, 'java/util/List', 'size', '()I'),
        // References to the class's own members are kept; array "members" are left out.
        TestRef(TestRefKind.method, 'com/acme/Service', 'helper', '()V'),
        TestRef(TestRefKind.method, '[I', 'clone', '()Ljava/lang/Object;'),
      ],
      annotations: const [
        TestAnnotation(
          'Lorg/springframework/stereotype/Service;',
          enumType: 'Lcom/acme/Mode;',
          classLiteral: 'Lcom/acme/Marker;',
          nested: TestAnnotation('Lcom/acme/Inner;'),
        ),
      ],
    );

    final refs = ClassFileParser.parseReferences(bytes);

    expect(refs.thisClass, 'com/acme/Service');
    expect(refs.major, 61);
    expect(refs.accessFlags, 0x0021);
    expect(
      refs.types,
      containsAll([
        'com/acme/Base',
        'java/io/Serializable',
        'com/acme/Repo',
        'com/acme/Id',
        'java/util/List',
        'com/acme/Key',
        'com/acme/Entity',
        'com/acme/Config',
        'java/lang/String',
        'java/lang/Runnable', // invokedynamic descriptor
        'org/springframework/stereotype/Service',
        'com/acme/Mode',
        'com/acme/Marker',
        'com/acme/Inner',
      ]),
    );
    expect(refs.types, isNot(contains('com/acme/Service')));
    expect(refs.types.where((t) => t.startsWith('[') || t.startsWith('L')), isEmpty);
    expect(refs.members, {
      const MemberRefIn(
        kind: MemberRefKindIn.method,
        owner: 'com/acme/Repo',
        name: 'load',
        descriptor: '(Lcom/acme/Key;)Lcom/acme/Entity;',
      ),
      const MemberRefIn(
        kind: MemberRefKindIn.field,
        owner: 'com/acme/Config',
        name: 'NAME',
        descriptor: 'Ljava/lang/String;',
      ),
      const MemberRefIn(kind: MemberRefKindIn.method, owner: 'java/util/List', name: 'size', descriptor: '()I'),
      const MemberRefIn(kind: MemberRefKindIn.method, owner: 'com/acme/Service', name: 'helper', descriptor: '()V'),
      // Every built class file references its own run() (a method handle in the pool).
      const MemberRefIn(kind: MemberRefKindIn.method, owner: 'com/acme/Service', name: 'run', descriptor: '()V'),
    });
    expect(
      refs.members.firstWhere((m) => m.owner == 'com/acme/Repo').toString(),
      'com/acme/Repo.load(Lcom/acme/Key;)Lcom/acme/Entity;',
    );
  });

  test('array class constants count as their element type', () {
    final bytes = buildClassFile(refs: const [TestRef(TestRefKind.method, '[Lcom/acme/Item;', 'clone', '()V')]);
    final refs = ClassFileParser.parseReferences(bytes);
    expect(refs.types, contains('com/acme/Item'));
    expect(refs.members.where((m) => m.owner.startsWith('[')), isEmpty); // only the builder's own run()
  });

  test('malformed annotations are skipped, the rest is kept', () {
    final bytes = buildClassFile(
      superName: 'com/acme/Base',
      annotations: const [TestAnnotation('Lcom/acme/Ann;', enumType: 'Lcom/acme/Mode;')],
    );
    // The annotation attribute ends the file: num_annotations, type, num_pairs, `e` pair (7 bytes), `v` pair (5).
    // Claim 255 pairs so that reading runs past the attribute body.
    final numPairs = bytes.length - 18 + 4;
    expect((bytes[numPairs], bytes[numPairs + 1]), (0, 2));
    bytes[numPairs + 1] = 0xFF;
    final refs = ClassFileParser.parseReferences(bytes);
    expect(refs.types, containsAll(['com/acme/Base', 'com/acme/Ann', 'com/acme/Mode']));
  });

  test('rejects bytes that are not a class file', () {
    expect(
      () => ClassFileParser.parseReferences(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<ClassFileFormatException>()),
    );
    expect(
      () => ClassFileParser.parseReferences(Uint8List.sublistView(buildClassFile(), 0, 30)),
      throwsA(isA<ClassFileFormatException>()),
    );
  });

  test('addDescriptorTypes finds every class type', () {
    final types = <String>{};
    ClassFileParser.addDescriptorTypes('(IJ[[Lcom/a/B;Lcom/L;)Lx/Y;', types);
    ClassFileParser.addDescriptorTypes('L;Lbroken', types);
    expect(types, {'com/a/B', 'com/L', 'x/Y'});
  });
}
