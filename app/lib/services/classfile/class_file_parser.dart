import 'dart:typed_data';

import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';

export 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';

/// Parses class files (JVMS §4) in pure Dart: constant pool, header, fields, methods and the
/// attributes the inspection shows. Bytecode is not interpreted.
///
/// Reused later by the cross-reference index (F6), which reads the same constant pool.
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
          r.skip(4);
        case _methodHandle:
          r.skip(3);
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
  String? className(int index) => _valid(index, ClassFileParser._class) ? utf8(_values[index]! as int) : null;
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
