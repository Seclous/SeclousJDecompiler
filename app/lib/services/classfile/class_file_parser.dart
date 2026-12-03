import 'dart:typed_data';

import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';

export 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';

/// Parses class files (JVMS §4) in pure Dart: constant pool, header, fields, methods and the
/// attributes the inspection shows. Bytecode is not interpreted.
///
/// [parseReferences] reads the same constant pool for the cross-reference index (F6).
abstract final class ClassFileParser {
  static const _magic = 0xCAFEBABE;

  // Constant-pool tags (JVMS §4.4).
  static const _utf8 = 1;
  static const _integer = 3;
  static const _float = 4;
  static const _long = 5;
  static const _double = 6;
  static const _class = 7;
  static const _string = 8;
  static const _fieldRef = 9;
  static const _methodRef = 10;
  static const _interfaceMethodRef = 11;
  static const _nameAndType = 12;
  static const _methodHandle = 15;
  static const _methodType = 16;
  static const _dynamic = 17;
  static const _invokeDynamic = 18;
  static const _module = 19;
  static const _package = 20;

  /// Parses [bytes]. Throws [ClassFileFormatException] if they are not a well-formed class file.
  static ClassFileIn parse(Uint8List bytes) {
    final r = _Reader(bytes);
    try {
      if (r.u4() != _magic) throw const ClassFileFormatException('Not a class file (bad magic)');
      final minor = r.u2();
      final major = r.u2();
      final pool = _readConstantPool(r);

      final access = r.u2();
      final thisClass = pool.className(r.u2()) ?? (throw const ClassFileFormatException('Missing this_class'));
      final superIndex = r.u2();
      final superClass = superIndex == 0 ? null : pool.className(superIndex);
      final interfaces = [for (var i = r.u2(); i > 0; i--) pool.className(r.u2()) ?? '?'];
      final fields = _readMembers(r, pool);
      final methods = _readMembers(r, pool);

      String? sourceFile;
      String? signature;
      final attributes = <String>[];
      for (var i = r.u2(); i > 0; i--) {
        final name = pool.utf8(r.u2());
        final length = r.u4();
        final end = r.offset + length;
        attributes.add(name);
        if (name == 'SourceFile' && length >= 2) sourceFile = pool.utf8(r.u2());
        if (name == 'Signature' && length >= 2) signature = pool.utf8(r.u2());
        r.seek(end);
      }

      return ClassFileIn(
        minor: minor,
        major: major,
        accessFlags: access,
        thisClass: thisClass,
        superClass: superClass,
        interfaces: List.unmodifiable(interfaces),
        fields: fields,
        methods: methods,
        sourceFile: sourceFile,
        signature: signature,
        attributes: List.unmodifiable(attributes),
        constantPoolCount: pool.count,
      );
    } on RangeError {
      throw const ClassFileFormatException('Truncated class file');
    }
  }

  /// What the class in [bytes] references (F6.1): classes from `CONSTANT_Class` entries, the types in
  /// field/method descriptors (declared members, member references, method types, invokedynamic), the
  /// owners and members of `Fieldref` / `Methodref` / `InterfaceMethodref` entries and the types of
  /// annotations (class, field, method and parameter level, including nested annotations, enum and
  /// class values). The class itself is left out of [ClassReferencesIn.types], but references to its own
  /// members are kept (uses of a private method inside its class, F6.2); array types count as their element type.
  ///
  /// Throws [ClassFileFormatException] if [bytes] are not a well-formed class file. Malformed annotation
  /// attributes are skipped.
  static ClassReferencesIn parseReferences(Uint8List bytes) {
    final r = _Reader(bytes);
    try {
      if (r.u4() != _magic) throw const ClassFileFormatException('Not a class file (bad magic)');
      r.skip(2);
      final major = r.u2();
      final pool = _readConstantPool(r);
      final access = r.u2();
      final thisClass = pool.className(r.u2()) ?? (throw const ClassFileFormatException('Missing this_class'));
      final types = <String>{};
      final members = <MemberRefIn>{};

      void addType(String internalName) {
        if (internalName.startsWith('[')) {
          addDescriptorTypes(internalName, types);
        } else if (internalName.isNotEmpty) {
          types.add(internalName);
        }
      }

      for (var i = 1; i <= pool.count; i++) {
        switch (pool.tag(i)) {
          case _class:
            if (pool.className(i) case final name?) addType(name);
          case _fieldRef || _methodRef || _interfaceMethodRef:
            final value = pool.value(i);
            final owner = pool.className(value >> 16);
            final nameAndType = pool.value(value & 0xFFFF);
            final name = pool.utf8OrNull(nameAndType >> 16);
            final descriptor = pool.utf8OrNull(nameAndType & 0xFFFF);
            if (owner == null || name == null || descriptor == null) continue;
            addDescriptorTypes(descriptor, types);
            if (owner.startsWith('[')) continue; // e.g. `[I.clone()`: no class member.
            members.add(
              MemberRefIn(
                kind: pool.tag(i) == _fieldRef ? MemberRefKindIn.field : MemberRefKindIn.method,
                owner: owner,
                name: name,
                descriptor: descriptor,
              ),
            );
          case _methodType:
            if (pool.utf8OrNull(pool.value(i)) case final descriptor?) addDescriptorTypes(descriptor, types);
          case _dynamic || _invokeDynamic:
            final nameAndType = pool.value(pool.value(i) & 0xFFFF);
            if (pool.utf8OrNull(nameAndType & 0xFFFF) case final descriptor?) addDescriptorTypes(descriptor, types);
        }
      }

      r.skip(2); // super_class: a CONSTANT_Class entry, collected above.
      r.skip(r.u2() * 2); // Interfaces: CONSTANT_Class entries, collected above.

      void readAttributes() {
        for (var a = r.u2(); a > 0; a--) {
          final name = pool.utf8(r.u2());
          final length = r.u4();
          final end = r.offset + length;
          if (_annotationAttributes.contains(name)) {
            _readAnnotationTypes(r.bytes(length), name, pool, types);
          }
          r.seek(end);
        }
      }

      for (var kind = 0; kind < 2; kind++) {
        for (var i = r.u2(); i > 0; i--) {
          r.skip(2);
          r.u2(); // name
          addDescriptorTypes(pool.utf8(r.u2()), types);
          readAttributes();
        }
      }
      readAttributes();

      types.remove(thisClass);
      return ClassReferencesIn(major: major, accessFlags: access, thisClass: thisClass, types: types, members: members);
    } on RangeError {
      throw const ClassFileFormatException('Truncated class file');
    }
  }

  static const _annotationAttributes = {
    'RuntimeVisibleAnnotations',
    'RuntimeInvisibleAnnotations',
    'RuntimeVisibleParameterAnnotations',
    'RuntimeInvisibleParameterAnnotations',
    'AnnotationDefault',
  };

  /// Adds the class types of an annotation attribute's body to [types]; ignores malformed data.
  static void _readAnnotationTypes(Uint8List body, String attribute, _ConstantPool pool, Set<String> types) {
    final r = _Reader(body);
    try {
      switch (attribute) {
        case 'AnnotationDefault':
          _elementValue(r, pool, types);
        case 'RuntimeVisibleParameterAnnotations' || 'RuntimeInvisibleParameterAnnotations':
          for (var p = r.u1(); p > 0; p--) {
            _annotations(r, pool, types);
          }
        default:
          _annotations(r, pool, types);
      }
    } on RangeError {
      // Malformed attribute: keep what was read.
    } on ClassFileFormatException {
      // An index pointing at the wrong kind of constant: same.
    }
  }

  static void _annotations(_Reader r, _ConstantPool pool, Set<String> types) {
    for (var i = r.u2(); i > 0; i--) {
      _annotation(r, pool, types);
    }
  }

  /// `annotation` (JVMS §4.7.16): type descriptor, then name/value pairs.
  static void _annotation(_Reader r, _ConstantPool pool, Set<String> types) {
    addDescriptorTypes(pool.utf8(r.u2()), types);
    for (var i = r.u2(); i > 0; i--) {
      r.skip(2); // element name
      _elementValue(r, pool, types);
    }
  }

  /// `element_value` (JVMS §4.7.16.1).
  static void _elementValue(_Reader r, _ConstantPool pool, Set<String> types) {
    switch (r.u1()) {
      case 0x65: // 'e': enum type + constant name
        addDescriptorTypes(pool.utf8(r.u2()), types);
        r.skip(2);
      case 0x63: // 'c': class literal (return descriptor)
        addDescriptorTypes(pool.utf8(r.u2()), types);
      case 0x40: // '@'
        _annotation(r, pool, types);
      case 0x5B: // '['
        for (var i = r.u2(); i > 0; i--) {
          _elementValue(r, pool, types);
        }
      default: // Constants: B C D F I J S Z s
        r.skip(2);
    }
  }

  /// Adds every class type (`Lcom/acme/Foo;`) of a field or method descriptor to [types].
  static void addDescriptorTypes(String descriptor, Set<String> types) {
    var i = 0;
    while (i < descriptor.length) {
      if (descriptor.codeUnitAt(i) == 0x4C) {
        // 'L'
        final end = descriptor.indexOf(';', i);
        if (end < 0) return;
        if (end > i + 1) types.add(descriptor.substring(i + 1, end));
        i = end + 1;
      } else {
        i++;
      }
    }
  }

  static _ConstantPool _readConstantPool(_Reader r) {
    final count = r.u2();
    final tags = Uint8List(count);
    final values = List<Object?>.filled(count, null);
    for (var i = 1; i < count; i++) {
      final tag = r.u1();
      tags[i] = tag;
      switch (tag) {
        case _utf8:
          values[i] = decodeModifiedUtf8(r.bytes(r.u2()));
        case _integer || _float:
          r.skip(4);
        case _long || _double:
          r.skip(8);
          i++; // Takes two slots (JVMS §4.4.5).
        case _class || _string || _methodType || _module || _package:
          values[i] = r.u2();
        case _fieldRef || _methodRef || _interfaceMethodRef || _nameAndType || _dynamic || _invokeDynamic:
          // Two indexes: class + name-and-type, name + descriptor, or bootstrap method + name-and-type.
          values[i] = r.u2() << 16 | r.u2();
        case _methodHandle:
          r.skip(1); // reference_kind
          values[i] = r.u2();
        default:
          throw ClassFileFormatException('Unknown constant-pool tag $tag at index $i');
      }
    }
    return _ConstantPool(count - 1, tags, values);
  }

  static List<MemberIn> _readMembers(_Reader r, _ConstantPool pool) {
    final members = <MemberIn>[];
    for (var i = r.u2(); i > 0; i--) {
      final access = r.u2();
      final name = pool.utf8(r.u2());
      final descriptor = pool.utf8(r.u2());
      String? signature;
      final attributes = <String>[];
      final codeAttributes = <String>[];
      for (var a = r.u2(); a > 0; a--) {
        final attrName = pool.utf8(r.u2());
        final length = r.u4();
        final end = r.offset + length;
        attributes.add(attrName);
        if (attrName == 'Signature' && length >= 2) signature = pool.utf8(r.u2());
        if (attrName == 'Code') {
          // max_stack, max_locals, code, exception table, then the nested attributes.
          r.skip(4);
          r.skip(r.u4());
          r.skip(r.u2() * 8);
          for (var c = r.u2(); c > 0; c--) {
            codeAttributes.add(pool.utf8(r.u2()));
            r.skip(r.u4());
          }
        }
        r.seek(end);
      }
      members.add(
        MemberIn(
          accessFlags: access,
          name: name,
          descriptor: descriptor,
          signature: signature,
          attributes: List.unmodifiable(attributes),
          codeAttributes: List.unmodifiable(codeAttributes),
        ),
      );
    }
    return List.unmodifiable(members);
  }

  /// Decodes "modified UTF-8" (JVMS §4.4.7): `C0 80` for NUL and supplementary characters as two
  /// 3-byte surrogates. Each 1–3 byte sequence is one UTF-16 code unit. Malformed bytes become U+FFFD.
  static String decodeModifiedUtf8(Uint8List bytes) {
    final units = <int>[];
    var i = 0;
    while (i < bytes.length) {
      final b = bytes[i];
      if (b < 0x80) {
        units.add(b);
        i++;
      } else if (b & 0xE0 == 0xC0 && i + 1 < bytes.length && bytes[i + 1] & 0xC0 == 0x80) {
        units.add((b & 0x1F) << 6 | bytes[i + 1] & 0x3F);
        i += 2;
      } else if (b & 0xF0 == 0xE0 &&
          i + 2 < bytes.length &&
          bytes[i + 1] & 0xC0 == 0x80 &&
          bytes[i + 2] & 0xC0 == 0x80) {
        units.add((b & 0x0F) << 12 | (bytes[i + 1] & 0x3F) << 6 | bytes[i + 2] & 0x3F);
        i += 3;
      } else {
        units.add(0xFFFD);
        i++;
      }
    }
    return String.fromCharCodes(units);
  }
}

final class _ConstantPool {
  final int count;
  final Uint8List _tags;
  final List<Object?> _values;

  _ConstantPool(this.count, this._tags, this._values);

  bool _valid(int index, int tag) => index > 0 && index < _tags.length && _tags[index] == tag;

  String utf8(int index) {
    if (!_valid(index, ClassFileParser._utf8)) {
      throw ClassFileFormatException('Constant #$index is not a UTF-8 constant');
    }
    return _values[index]! as String;
  }

  /// Name of the `CONSTANT_Class` at [index], or `null` if [index] is not one.
  String? className(int index) => _valid(index, ClassFileParser._class) ? utf8OrNull(_values[index]! as int) : null;

  /// The UTF-8 constant at [index], or `null` if [index] is not one.
  String? utf8OrNull(int index) => _valid(index, ClassFileParser._utf8) ? _values[index]! as String : null;

  /// Tag of slot [index] (0 for the second slot of a long/double).
  int tag(int index) => _tags[index];

  /// The index (or packed pair of indexes) stored for slot [index]; 0 if there is none.
  int value(int index) {
    final value = index > 0 && index < _values.length ? _values[index] : null;
    return value is int ? value : 0;
  }
}

/// Big-endian reads with bounds checks (a [RangeError] means truncated data).
final class _Reader {
  final Uint8List _bytes;
  var offset = 0;

  _Reader(this._bytes);

  void _need(int count) {
    if (count < 0 || offset + count > _bytes.length) throw RangeError('Truncated');
  }

  int u1() {
    _need(1);
    return _bytes[offset++];
  }

  int u2() {
    _need(2);
    final v = _bytes[offset] << 8 | _bytes[offset + 1];
    offset += 2;
    return v;
  }

  int u4() {
    _need(4);
    final v = _bytes[offset] << 24 | _bytes[offset + 1] << 16 | _bytes[offset + 2] << 8 | _bytes[offset + 3];
    offset += 4;
    return v;
  }

  Uint8List bytes(int count) {
    _need(count);
    final view = Uint8List.sublistView(_bytes, offset, offset + count);
    offset += count;
    return view;
  }

  void skip(int count) {
    _need(count);
    offset += count;
  }

  void seek(int position) {
    if (position < offset || position > _bytes.length) throw RangeError('Truncated');
    offset = position;
  }
}
