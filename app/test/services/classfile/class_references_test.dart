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

  test('use counts: instructions per member, past switches and wide; bridge methods and unused refs', () {
    List<int> u2(int v) => [v >> 8, v & 0xFF];
    const call = TestRef(TestRefKind.method, 'com/acme/Repo', 'load', '()V');
    const field = TestRef(TestRefKind.field, 'com/acme/Foo', 'count', 'I');
    const unused = TestRef(TestRefKind.method, 'com/acme/Repo', 'save', '()V');
    final bytes = buildClassFile(
      refs: const [call, field, unused],
      methods: [
        TestMember(
          0x0001,
          'm',
          '()V',
          code: true,
          bytecode: (refs) => [
            0x2A, // pc 0: aload_0
            0xB6, ...u2(refs[0]), // pc 1: invokevirtual load
            0xC4, 0x84, 0, 1, 0, 2, // pc 4: wide iinc
            // pc 10: tableswitch, 1 padding byte, default, low 0, high 1, two offsets that look like getfield.
            0xAA, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0xB4, ...u2(refs[1]), 0, 0xB4, ...u2(refs[1]), 0,
            // pc 32: lookupswitch, 3 padding bytes, default, 1 pair whose bytes look like invokevirtual.
            0xAB, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0xB6, ...u2(refs[0]), 0, 0xB6, ...u2(refs[0]), 0,
            0xB4, ...u2(refs[1]), // pc 52: getfield count
            0xB4, ...u2(refs[1]), // pc 55: getfield count
            0xC4, 0x15, 0, 1, // pc 58: wide iload
            0xB1, // pc 62: return
          ],
        ),
        // A bridge method (the compiler's, not the source's): its call doesn't count.
        TestMember(0x1041, 'm', '()Ljava/lang/Object;', code: true, bytecode: (refs) => [0xB6, ...u2(refs[0]), 0xB1]),
      ],
    );

    final counts = {
      for (final MapEntry(:key, :value) in ClassFileParser.parseReferences(bytes).useCounts.entries)
        '${key.owner}.${key.name}': value,
    };
    expect(counts['com/acme/Repo.load'], 1);
    expect(counts['com/acme/Foo.count'], 2);
    expect(counts['com/acme/Repo.save'], 1); // in the pool but never used: still once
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

  test('collects string constants and declared members (search)', () {
    final refs = ClassFileParser.parseReferences(
      buildClassFile(
        fields: const [TestMember(0x0002, 'name', 'Ljava/lang/String;'), TestMember(0x1002, r'this$0', 'I')],
        methods: const [
          TestMember(0x0001, '<init>', '()V', code: true),
          TestMember(0x0008, '<clinit>', '()V', code: true),
          TestMember(0x0001, 'run', '(I)V', code: true),
          TestMember(0x100A, r'lambda$run$0', '()V', code: true),
        ],
        strings: const ['Hello World', 'jdbc:mysql://db'],
      ),
    );

    expect(refs.strings, containsAllInOrder(['Hello World', 'jdbc:mysql://db']));
    expect(
      [for (final m in refs.declared) '${m.kind.name} ${m.name}${m.descriptor}'],
      ['field nameLjava/lang/String;', 'method <init>()V', 'method run(I)V'],
    );
  });
}
