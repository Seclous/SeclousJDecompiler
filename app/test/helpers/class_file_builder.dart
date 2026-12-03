import 'dart:typed_data';

/// A field or method for [buildClassFile].
final class TestMember {
  final int access;
  final String name;
  final String descriptor;
  final String? signature;

  /// Methods only: adds a `Code` attribute (with `LineNumberTable` / `LocalVariableTable` if set).
  final bool code;
  final bool lineNumbers;
  final bool localVariables;
  final bool deprecated;

  /// Methods with [code]: the instructions, given the constant-pool indexes of `refs` in order (default: `return`).
  final List<int> Function(List<int> refIndexes)? bytecode;

  const TestMember(
    this.access,
    this.name,
    this.descriptor, {
    this.signature,
    this.code = false,
    this.lineNumbers = false,
    this.localVariables = false,
    this.deprecated = false,
    this.bytecode,
  });
}

enum TestRefKind { field, method, interfaceMethod }

/// A `Fieldref` / `Methodref` / `InterfaceMethodref` constant for [buildClassFile].
final class TestRef {
  final TestRefKind kind;
  final String owner;
  final String name;
  final String descriptor;

  const TestRef(this.kind, this.owner, this.name, this.descriptor);
}

/// A class-level annotation for [buildClassFile]: type descriptor plus optional element values
/// (enum constant, class literal, nested annotation, array of them).
final class TestAnnotation {
  final String type;
  final String? enumType;
  final String? classLiteral;
  final TestAnnotation? nested;

  const TestAnnotation(this.type, {this.enumType, this.classLiteral, this.nested});

  List<int> _encode(_Pool pool) {
    final pairs = <List<int>>[
      if (enumType != null) [..._u2(pool.utf8('e')), 0x65, ..._u2(pool.utf8(enumType!)), ..._u2(pool.utf8('A'))],
      if (classLiteral != null) [..._u2(pool.utf8('c')), 0x63, ..._u2(pool.utf8(classLiteral!))],
      if (nested != null) [..._u2(pool.utf8('n')), 0x5B, ..._u2(1), 0x40, ...nested!._encode(pool)],
      [..._u2(pool.utf8('v')), 0x73, ..._u2(pool.utf8('text'))],
    ];
    return [..._u2(pool.utf8(type)), ..._u2(pairs.length), for (final p in pairs) ...p];
  }
}

/// Writes a class file (JVMS §4) independently of the parser under test.
///
/// The constant pool also gets a `long`, a `double`, a string, a method ref, a method handle and an
/// invokedynamic constant, so that skipping every constant kind is exercised.
Uint8List buildClassFile({
  String name = 'com/acme/Foo',
  String? superName = 'java/lang/Object',
  List<String> interfaces = const [],
  int access = 0x0021,
  int major = 65,
  int minor = 0,
  List<TestMember> fields = const [],
  List<TestMember> methods = const [],
  String? sourceFile,
  String? signature,
  List<TestRef> refs = const [],
  List<TestAnnotation> annotations = const [],
  List<String> strings = const [],
}) {
  final pool = _Pool();
  final thisIndex = pool.classRef(name);
  final superIndex = superName == null ? 0 : pool.classRef(superName);
  final interfaceIndexes = [for (final i in interfaces) pool.classRef(i)];
  pool
    ..long(1 << 40)
    ..doubleValue()
    ..string('hello')
    ..methodHandle(pool.methodRef(name, 'run', '()V'))
    ..invokeDynamic(pool.nameAndType('apply', '()Ljava/lang/Runnable;'));
  for (final s in strings) {
    pool.string(s);
  }
  final refIndexes = [
    for (final r in refs)
      switch (r.kind) {
        TestRefKind.field => pool.fieldRef(r.owner, r.name, r.descriptor),
        TestRefKind.method => pool.methodRef(r.owner, r.name, r.descriptor),
        TestRefKind.interfaceMethod => pool.interfaceMethodRef(r.owner, r.name, r.descriptor),
      },
  ];

  List<int> member(TestMember m) {
    final attributes = <List<int>>[];
    if (m.signature case final sig?) attributes.add(_attribute(pool.utf8('Signature'), _u2(pool.utf8(sig))));
    if (m.deprecated) attributes.add(_attribute(pool.utf8('Deprecated'), const []));
    if (m.code) {
      final nested = <List<int>>[
        if (m.lineNumbers) _attribute(pool.utf8('LineNumberTable'), [..._u2(1), ..._u2(0), ..._u2(42)]),
        if (m.localVariables) _attribute(pool.utf8('LocalVariableTable'), _u2(0)),
      ];
      final bytecode = m.bytecode?.call(refIndexes) ?? const [0xB1]; // return
      attributes.add(
        _attribute(pool.utf8('Code'), [
          ..._u2(1), // max_stack
          ..._u2(1), // max_locals
          ..._u4(bytecode.length),
          ...bytecode,
          ..._u2(0), // exception table
          ..._u2(nested.length),
          for (final a in nested) ...a,
        ]),
      );
    }
    return [
      ..._u2(m.access),
      ..._u2(pool.utf8(m.name)),
      ..._u2(pool.utf8(m.descriptor)),
      ..._u2(attributes.length),
      for (final a in attributes) ...a,
    ];
  }

  final fieldBytes = [for (final f in fields) ...member(f)];
  final methodBytes = [for (final m in methods) ...member(m)];
  final classAttributes = <List<int>>[
    if (sourceFile != null) _attribute(pool.utf8('SourceFile'), _u2(pool.utf8(sourceFile))),
    if (signature != null) _attribute(pool.utf8('Signature'), _u2(pool.utf8(signature))),
    if (annotations.isNotEmpty)
      _attribute(pool.utf8('RuntimeVisibleAnnotations'), [
        ..._u2(annotations.length),
        for (final a in annotations) ...a._encode(pool),
      ]),
  ];

  return Uint8List.fromList([
    ..._u4(0xCAFEBABE),
    ..._u2(minor),
    ..._u2(major),
    ..._u2(pool.count),
    ...pool.bytes,
    ..._u2(access),
    ..._u2(thisIndex),
    ..._u2(superIndex),
    ..._u2(interfaceIndexes.length),
    for (final i in interfaceIndexes) ..._u2(i),
    ..._u2(fields.length),
    ...fieldBytes,
    ..._u2(methods.length),
    ...methodBytes,
    ..._u2(classAttributes.length),
    for (final a in classAttributes) ...a,
  ]);
}

/// Encodes [value] as "modified UTF-8" (JVMS §4.4.7): NUL as `C0 80`, every UTF-16 unit separately.
List<int> modifiedUtf8(String value) {
  final out = <int>[];
  for (final unit in value.codeUnits) {
    if (unit != 0 && unit < 0x80) {
      out.add(unit);
    } else if (unit < 0x800) {
      out.addAll([0xC0 | unit >> 6, 0x80 | unit & 0x3F]);
    } else {
      out.addAll([0xE0 | unit >> 12, 0x80 | unit >> 6 & 0x3F, 0x80 | unit & 0x3F]);
    }
  }
  return out;
}

final class _Pool {
  final bytes = <int>[];
  var count = 1;
  final _utf8 = <String, int>{};

  int _add(List<int> entry, {int slots = 1}) {
    bytes.addAll(entry);
    final index = count;
    count += slots;
    return index;
  }

  int utf8(String value) => _utf8.putIfAbsent(value, () {
    final encoded = modifiedUtf8(value);
    return _add([1, ..._u2(encoded.length), ...encoded]);
  });

  int classRef(String name) => _add([7, ..._u2(utf8(name))]);

  int nameAndType(String name, String descriptor) => _add([12, ..._u2(utf8(name)), ..._u2(utf8(descriptor))]);

  int fieldRef(String owner, String name, String descriptor) =>
      _add([9, ..._u2(classRef(owner)), ..._u2(nameAndType(name, descriptor))]);

  int interfaceMethodRef(String owner, String name, String descriptor) =>
      _add([11, ..._u2(classRef(owner)), ..._u2(nameAndType(name, descriptor))]);

  int methodRef(String owner, String name, String descriptor) =>
      _add([10, ..._u2(classRef(owner)), ..._u2(nameAndType(name, descriptor))]);

  void long(int value) => _add([5, ..._u4(value >> 32), ..._u4(value & 0xFFFFFFFF)], slots: 2);

  void doubleValue() => _add([6, ...List.filled(8, 0)], slots: 2);

  void string(String value) => _add([8, ..._u2(utf8(value))]);

  void methodHandle(int reference) => _add([15, 5, ..._u2(reference)]);

  void invokeDynamic(int nameAndType) => _add([18, ..._u2(0), ..._u2(nameAndType)]);
}

List<int> _attribute(int nameIndex, List<int> data) => [..._u2(nameIndex), ..._u4(data.length), ...data];

List<int> _u2(int v) => [v >> 8 & 0xff, v & 0xff];

List<int> _u4(int v) => [v >> 24 & 0xff, v >> 16 & 0xff, v >> 8 & 0xff, v & 0xff];
