import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/services/classfile/class_file_parser.dart';

import '../../helpers/class_file_builder.dart';

void main() {
  test('parses header, names, members and attributes', () {
    final bytes = buildClassFile(
      name: 'com/acme/billing/InvoiceService',
      interfaces: ['com/acme/billing/BillingService', 'java/io/Serializable'],
      major: 65,
      minor: 3,
      access: 0x0031, // public final super
      sourceFile: 'InvoiceService.java',
      signature: 'Ljava/lang/Object;Lcom/acme/billing/BillingService;',
      fields: const [
        TestMember(0x0012, 'repository', 'Lcom/acme/billing/InvoiceRepository;'),
        TestMember(0x0019, 'MAX', 'I', deprecated: true),
      ],
      methods: const [
        TestMember(0x0001, '<init>', '()V', code: true, lineNumbers: true, localVariables: true),
        TestMember(
          0x0001,
          'all',
          '()Ljava/util/List;',
          signature: '()Ljava/util/List<Ljava/lang/String;>;',
          code: true,
        ),
        TestMember(0x0401, 'abstractOne', '(J[Ljava/lang/String;)Z'),
      ],
    );

    final c = ClassFileParser.parse(bytes);

    expect((c.major, c.minor, c.accessFlags), (65, 3, 0x0031));
    expect(c.thisClass, 'com/acme/billing/InvoiceService');
    expect(c.superClass, 'java/lang/Object');
    expect(c.interfaces, ['com/acme/billing/BillingService', 'java/io/Serializable']);
    expect(c.sourceFile, 'InvoiceService.java');
    expect(c.signature, 'Ljava/lang/Object;Lcom/acme/billing/BillingService;');
    expect(c.attributes, ['SourceFile', 'Signature']);
    expect(c.constantPoolCount, greaterThan(10));

    expect(c.fields.map((f) => f.name), ['repository', 'MAX']);
    expect(c.fields[0].descriptor, 'Lcom/acme/billing/InvoiceRepository;');
    expect(c.fields[1].attributes, ['Deprecated']);

    expect(c.methods.map((m) => m.name), ['<init>', 'all', 'abstractOne']);
    expect(c.methods[0].codeAttributes, ['LineNumberTable', 'LocalVariableTable']);
    expect(c.methods[1].signature, '()Ljava/util/List<Ljava/lang/String;>;');
    expect(c.methods[1].attributes, ['Signature', 'Code']);
    expect(c.methods[2].attributes, isEmpty);
    expect(c.methods[2].accessFlags, 0x0401);
  });

  test('java/lang/Object and module-info have no super class', () {
    expect(ClassFileParser.parse(buildClassFile(name: 'java/lang/Object', superName: null)).superClass, isNull);
    final module = ClassFileParser.parse(buildClassFile(name: 'module-info', superName: null, access: 0x8000));
    expect((module.thisClass, module.accessFlags), ('module-info', 0x8000));
  });

  test('decodes modified UTF-8 (NUL, non-ASCII, supplementary characters)', () {
    const name = 'com/acme/Ünïcødé\u0000😀';
    expect(ClassFileParser.parse(buildClassFile(name: name)).thisClass, name);
    expect(ClassFileParser.decodeModifiedUtf8(Uint8List.fromList([0x41, 0xFF, 0x42])), 'A�B');
  });

  test('rejects bad magic, truncated data and unknown constant tags', () {
    final valid = buildClassFile();
    expect(
      () => ClassFileParser.parse(Uint8List.fromList([0xCA, 0xFE, 0xBA, 0xBF, ...valid.skip(4)])),
      throwsA(isA<ClassFileFormatException>().having((e) => e.message, 'message', contains('magic'))),
    );
    for (final length in [0, 6, 12, valid.length ~/ 2, valid.length - 1]) {
      expect(
        () => ClassFileParser.parse(Uint8List.sublistView(valid, 0, length)),
        throwsA(isA<ClassFileFormatException>()),
        reason: 'length $length',
      );
    }
    final badTag = Uint8List.fromList(valid)..[10] = 99; // first constant's tag
    expect(
      () => ClassFileParser.parse(badTag),
      throwsA(isA<ClassFileFormatException>().having((e) => e.message, 'message', contains('tag 99'))),
    );
    expect(const ClassFileFormatException('x').toString(), contains('x'));
  });

  test('rejects a this_class index that is not a class constant', () {
    final bytes = Uint8List.fromList(buildClassFile());
    // this_class sits right after access_flags, after the constant pool; point it at constant #1 (UTF-8).
    final c = ClassFileParser.parse(bytes);
    expect(c.thisClass, 'com/acme/Foo');
    final thisClassOffset = _thisClassOffset(bytes);
    bytes
      ..[thisClassOffset] = 0
      ..[thisClassOffset + 1] = 1;
    expect(() => ClassFileParser.parse(bytes), throwsA(isA<ClassFileFormatException>()));
  });
}

/// Offset of `this_class`: walks the constant pool the same way the JVMS describes it.
int _thisClassOffset(Uint8List b) {
  var i = 8;
  final count = b[i] << 8 | b[i + 1];
  i += 2;
  for (var n = 1; n < count; n++) {
    final tag = b[i++];
    switch (tag) {
      case 1:
        i += 2 + (b[i] << 8 | b[i + 1]);
      case 5 || 6:
        i += 8;
        n++;
      case 7 || 8 || 16 || 19 || 20:
        i += 2;
      case 15:
        i += 3;
      default:
        i += 4;
    }
  }
  return i + 2;
}
