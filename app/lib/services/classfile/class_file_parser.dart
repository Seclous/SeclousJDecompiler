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
  /// [ClassReferencesIn.useCounts] says how often the bytecode uses each member: field and method instructions,
  /// plus `invokedynamic` sites whose bootstrap arguments are method handles to it (method references such as
  /// `this::m`); bridge methods don't count (the compiler wrote them, not the source).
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
      final typeUses = <String>{};
      final annotationTypes = <String>{};
      final signatureTypes = <String>{};
      final classConstants = <int, String>{}; // constant-pool index -> class name
      final ownerIndexes = <int>{}; // class constants used as owners of member refs
      final classOperands = <int>{}; // constant-pool indexes used by new / checkcast / instanceof / ldc / …
      final members = <MemberRefIn>{};
      // Member reference at each constant-pool index; instructions point at these.
      final refAt = <int, MemberRefIn>{};
      final uses = <int, int>{}; // constant-pool index of a member ref -> instructions using it
      final indyUses = <int, int>{}; // constant-pool index of an InvokeDynamic -> instructions using it
      var bootstrapArguments = const <List<int>>[];
      final strings = <String>[];
      final declared = <DeclaredMemberIn>[];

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
            if (pool.className(i) case final name?) {
              addType(name);
              classConstants[i] = name;
            }
          case _string:
            if (pool.utf8OrNull(pool.value(i)) case final value?) strings.add(value);
          case _fieldRef || _methodRef || _interfaceMethodRef:
            final value = pool.value(i);
            final owner = pool.className(value >> 16);
            final nameAndType = pool.value(value & 0xFFFF);
            final name = pool.utf8OrNull(nameAndType >> 16);
            final descriptor = pool.utf8OrNull(nameAndType & 0xFFFF);
            if (owner == null || name == null || descriptor == null) continue;
            addDescriptorTypes(descriptor, typeUses);
            ownerIndexes.add(value >> 16);
            if (owner.startsWith('[')) continue; // e.g. `[I.clone()`: no class member.
            final ref = MemberRefIn(
              kind: pool.tag(i) == _fieldRef ? MemberRefKindIn.field : MemberRefKindIn.method,
              owner: owner,
              name: name,
              descriptor: descriptor,
            );
            members.add(ref);
            refAt[i] = ref;
          case _methodType:
            if (pool.utf8OrNull(pool.value(i)) case final descriptor?) addDescriptorTypes(descriptor, typeUses);
          case _dynamic || _invokeDynamic:
            final nameAndType = pool.value(pool.value(i) & 0xFFFF);
            if (pool.utf8OrNull(nameAndType & 0xFFFF) case final descriptor?) {
              addDescriptorTypes(descriptor, typeUses);
            }
        }
      }

      // super_class and interfaces: CONSTANT_Class entries, collected above.
      final superIndexes = {r.u2(), for (var i = r.u2(); i > 0; i--) r.u2()};

      void readAttributes({bool code = false}) {
        for (var a = r.u2(); a > 0; a--) {
          final name = pool.utf8(r.u2());
          final length = r.u4();
          final end = r.offset + length;
          if (_annotationAttributes.contains(name)) {
            _readAnnotationTypes(r.bytes(length), name, pool, annotationTypes);
          } else if (code && name == 'Code') {
            _countCodeUses(r.bytes(length), uses, indyUses, classOperands);
          } else if (name == 'Signature' && length == 2) {
            if (pool.utf8OrNull(r.u2()) case final signature?) addSignatureTypes(signature, signatureTypes);
          } else if (name == 'BootstrapMethods') {
            bootstrapArguments = _bootstrapArguments(r.bytes(length));
          }
          r.seek(end);
        }
      }

      for (var kind = 0; kind < 2; kind++) {
        for (var i = r.u2(); i > 0; i--) {
          final memberAccess = r.u2();
          final name = pool.utf8(r.u2());
          final descriptor = pool.utf8(r.u2());
          addDescriptorTypes(descriptor, typeUses);
          if (memberAccess & _accSynthetic == 0 && name != '<clinit>') {
            declared.add(
              DeclaredMemberIn(
                kind: kind == 0 ? MemberRefKindIn.field : MemberRefKindIn.method,
                accessFlags: memberAccess,
                name: name,
                descriptor: descriptor,
              ),
            );
          }
          readAttributes(code: kind == 1 && memberAccess & _accBridge == 0);
        }
      }
      readAttributes();

      // Method handles in the bootstrap arguments of each invokedynamic site (`this::helper`).
      for (final MapEntry(key: indy, value: count) in indyUses.entries) {
        if (indy < 1 || indy > pool.count || pool.tag(indy) != _invokeDynamic) continue;
        final bootstrap = pool.value(indy) >> 16;
        if (bootstrap >= bootstrapArguments.length) continue;
        for (final argument in bootstrapArguments[bootstrap]) {
          if (argument > 0 && argument <= pool.count && pool.tag(argument) == _methodHandle) {
            final target = pool.value(argument);
            if (refAt.containsKey(target)) uses[target] = (uses[target] ?? 0) + count;
          }
        }
      }
      final useCounts = <MemberRefIn, int>{};
      for (final MapEntry(key: index, value: ref) in refAt.entries) {
        useCounts[ref] = (useCounts[ref] ?? 0) + (uses[index] ?? 0);
      }
      // A reference no instruction uses (an annotation default, a stripped method body) still counts once.
      useCounts.updateAll((_, count) => count < 1 ? 1 : count);

      // A class constant is a type use unless it only names a supertype or the owner of member references; the
      // operands of new / checkcast / instanceof / anewarray / multianewarray / ldc are type uses in any case.
      final supertypes = <String>{};
      for (final MapEntry(key: index, value: name) in classConstants.entries) {
        final element = <String>{};
        if (name.startsWith('[')) {
          addDescriptorTypes(name, element);
        } else {
          element.add(name);
        }
        if (superIndexes.contains(index)) supertypes.addAll(element);
        if (classOperands.contains(index) || (!superIndexes.contains(index) && !ownerIndexes.contains(index))) {
          typeUses.addAll(element);
        }
      }
      types
        ..addAll(typeUses)
        ..addAll(annotationTypes)
        ..remove(thisClass);
      for (final set in [typeUses, annotationTypes, supertypes]) {
        set.remove(thisClass);
      }
      signatureTypes
        ..removeAll(types)
        ..remove(thisClass);
      return ClassReferencesIn(
        major: major,
        accessFlags: access,
        thisClass: thisClass,
        types: types,
        supertypes: supertypes,
        annotationTypes: annotationTypes,
        typeUses: typeUses,
        signatureTypes: signatureTypes,
        members: members,
        useCounts: useCounts,
        strings: strings,
        declared: declared,
      );
    } on RangeError {
      throw const ClassFileFormatException('Truncated class file');
    }
  }

  static const _accBridge = 0x0040;
  static const _accSynthetic = 0x1000;

  /// Counts, in a `Code` attribute body, the field / method instructions per constant-pool index ([uses]) and the
  /// `invokedynamic` instructions per InvokeDynamic constant ([indyUses]). Stops quietly at malformed code.
  static void _countCodeUses(Uint8List body, Map<int, int> uses, Map<int, int> indyUses, Set<int> classOperands) {
    final r = _Reader(body);
    try {
      r.skip(4); // max_stack, max_locals
      final code = r.bytes(r.u4());
      var pc = 0;
      while (pc < code.length) {
        final op = code[pc];
        if (op >= 0xB2 && op <= 0xBA) {
          final index = code[pc + 1] << 8 | code[pc + 2];
          if (op == 0xBA) {
            indyUses[index] = (indyUses[index] ?? 0) + 1;
          } else {
            uses[index] = (uses[index] ?? 0) + 1;
          }
        } else if (op == 0xBB || op == 0xBD || op == 0xC0 || op == 0xC1 || op == 0xC5 || op == 0x13) {
          classOperands.add(code[pc + 1] << 8 | code[pc + 2]); // new, anewarray, checkcast, instanceof, …, ldc_w
        } else if (op == 0x12) {
          classOperands.add(code[pc + 1]); // ldc
        }
        final length = _instructionLength(code, pc);
        if (length <= 0) return;
        pc += length;
      }
    } on RangeError {
      // Truncated code: keep what was counted.
    }
  }

  /// Length of the instruction at [pc] (JVMS §6.5), or 0 for an unknown opcode.
  static int _instructionLength(Uint8List code, int pc) {
    final op = code[pc];
    int u4(int at) => code[at] << 24 | code[at + 1] << 16 | code[at + 2] << 8 | code[at + 3];
    switch (op) {
      case 0xAA: // tableswitch: padding, default, low, high, (high - low + 1) offsets
        final base = pc + 1 + (4 - (pc + 1) % 4) % 4;
        return base - pc + 12 + (u4(base + 8).toSigned(32) - u4(base + 4).toSigned(32) + 1) * 4;
      case 0xAB: // lookupswitch: padding, default, npairs, pairs
        final base = pc + 1 + (4 - (pc + 1) % 4) % 4;
        return base - pc + 8 + u4(base + 4).toSigned(32) * 8;
      case 0xC4: // wide
        return code[pc + 1] == 0x84 ? 6 : 4;
    }
    if (op <= 0x0F) return 1;
    if (op == 0x10 || op == 0x12 || (op >= 0x15 && op <= 0x19) || (op >= 0x36 && op <= 0x3A)) return 2;
    if (op == 0x11 || op == 0x13 || op == 0x14 || op == 0x84) return 3;
    if (op >= 0x99 && op <= 0xA8) return 3;
    if (op == 0xA9 || op == 0xBC) return 2;
    if (op >= 0xB2 && op <= 0xB8) return 3;
    if (op == 0xB9 || op == 0xBA || op == 0xC8 || op == 0xC9) return 5;
    if (op == 0xBB || op == 0xBD || op == 0xC0 || op == 0xC1 || op == 0xC6 || op == 0xC7) return 3;
    if (op == 0xC5) return 4;
    if (op <= 0xC3 || op == 0xCA || op >= 0xFE) return 1;
    return 0;
  }

  /// Arguments (constant-pool indexes) of each bootstrap method in a `BootstrapMethods` attribute body.
  static List<List<int>> _bootstrapArguments(Uint8List body) {
    final r = _Reader(body);
    final methods = <List<int>>[];
    try {
      for (var m = r.u2(); m > 0; m--) {
        r.skip(2); // bootstrap_method_ref
        methods.add([for (var a = r.u2(); a > 0; a--) r.u2()]);
      }
    } on RangeError {
      // Malformed: keep what was read.
    }
    return methods;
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

  /// Adds every class named in a generic signature (JVMS §4.7.9.1: class, field or method signature) to [types]:
  /// `Ljava/util/List<Lcom/acme/Foo;>;` gives `java/util/List` and `com/acme/Foo`; an inner class suffix
  /// (`Lcom/acme/Outer<TT;>.Inner;`) gives `com/acme/Outer` and `com/acme/Outer$Inner`. Type variables are skipped.
  /// Stops quietly at malformed input, keeping what was read.
  static void addSignatureTypes(String signature, Set<String> types) {
    var i = 0;
    int at() => i < signature.length ? signature.codeUnitAt(i) : -1;

    void referenceType() {
      switch (at()) {
        case 0x4C: // 'L': class type, type arguments, inner class suffixes
          i++;
          final start = i;
          while (i < signature.length && !'<;.'.contains(signature[i])) {
            i++;
          }
          var name = signature.substring(start, i);
          if (name.isNotEmpty) types.add(name);
          while (true) {
            if (at() == 0x3C) {
              // '<': type arguments
              i++;
              while (i < signature.length && at() != 0x3E) {
                final before = i;
                if (at() == 0x2A) {
                  i++; // '*'
                } else {
                  if (at() == 0x2B || at() == 0x2D) i++; // '+' / '-'
                  referenceType();
                }
                if (i == before) return;
              }
              i++; // '>'
            }
            if (at() == 0x2E) {
              // '.': inner class of the parameterized outer class
              i++;
              final start = i;
              while (i < signature.length && !'<;.'.contains(signature[i])) {
                i++;
              }
              name = '$name\$${signature.substring(start, i)}';
              types.add(name);
              continue;
            }
            break;
          }
          if (at() == 0x3B) i++; // ';'
        case 0x54: // 'T': type variable
          final end = signature.indexOf(';', i);
          i = end < 0 ? signature.length : end + 1;
        case 0x5B: // '['
          i++;
          referenceType();
        default:
          i++; // base type (B C D F I J S Z V) or a marker
      }
    }

    // Type parameters: `<T:Lbound;U::Lbound;>`.
    if (at() == 0x3C) {
      i++;
      while (i < signature.length && at() != 0x3E) {
        final colon = signature.indexOf(':', i);
        if (colon < 0) return;
        i = colon;
        while (at() == 0x3A) {
          i++;
          if (at() != 0x3A && at() != 0x3E) referenceType();
        }
      }
      i++;
    }
    while (i < signature.length) {
      final c = at();
      if (c == 0x28 || c == 0x29 || c == 0x5E) {
        i++; // '(' ')' '^'
      } else {
        referenceType();
      }
    }
  }

  static final _qualifiedClassName = RegExp(r'^[A-Za-z_$][\w$]*(?:[./][A-Za-z_$][\w$]*)+$');

  /// The internal name of the class a string constant names exactly (`com.acme.Foo`, `com/acme/Foo$Bar`), or `null`.
  /// Needs a package and a simple name starting with an upper-case letter (Java naming), so that property keys
  /// such as `server.port` don't count; at most 512 characters.
  static String? classNameInString(String value) {
    if (value.length > 512 || !_qualifiedClassName.hasMatch(value)) return null;
    final internal = value.replaceAll('.', '/');
    final simple = internal.substring(internal.lastIndexOf('/') + 1);
    final first = simple.codeUnitAt(0);
    return first >= 0x41 && first <= 0x5A ? internal : null;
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
