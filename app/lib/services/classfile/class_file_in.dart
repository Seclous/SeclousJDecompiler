/// A parsed class file (JVMS §4): header, names, members and the attributes the UI shows.
///
/// Names are in internal form (`com/acme/Foo`, `[Ljava/lang/String;`), descriptors as stored.
final class ClassFileIn {
  final int minor;
  final int major;
  final int accessFlags;

  /// Internal name of this class (`com/acme/Foo`); `module-info` for module descriptors.
  final String thisClass;

  /// Internal name of the super class; `null` for `java/lang/Object` and `module-info`.
  final String? superClass;
  final List<String> interfaces;
  final List<MemberIn> fields;
  final List<MemberIn> methods;

  /// `SourceFile` attribute.
  final String? sourceFile;

  /// Generic `Signature` attribute of the class.
  final String? signature;

  /// Names of the class-level attributes, in file order.
  final List<String> attributes;

  /// Number of constant-pool slots (`constant_pool_count - 1`).
  final int constantPoolCount;

  const ClassFileIn({
    required this.minor,
    required this.major,
    required this.accessFlags,
    required this.thisClass,
    required this.superClass,
    required this.interfaces,
    required this.fields,
    required this.methods,
    required this.sourceFile,
    required this.signature,
    required this.attributes,
    required this.constantPoolCount,
  });
}

/// A field or method.
final class MemberIn {
  final int accessFlags;
  final String name;
  final String descriptor;

  /// Generic `Signature` attribute.
  final String? signature;

  /// Names of the member's attributes, in file order (`Code`, `ConstantValue`, `Deprecated`, …).
  final List<String> attributes;

  /// Methods: names of the attributes inside `Code` (`LineNumberTable`, `LocalVariableTable`, …).
  final List<String> codeAttributes;

  const MemberIn({
    required this.accessFlags,
    required this.name,
    required this.descriptor,
    required this.signature,
    required this.attributes,
    required this.codeAttributes,
  });
}

/// Thrown when bytes are not a readable class file.
final class ClassFileFormatException implements Exception {
  final String message;

  const ClassFileFormatException(this.message);

  @override
  String toString() => 'ClassFileFormatException: $message';
}

enum MemberRefKindIn { field, method }

/// A `Fieldref` / `Methodref` / `InterfaceMethodref` constant: [owner] as written in the class file
/// (not resolved to the declaring super class).
final class MemberRefIn {
  final MemberRefKindIn kind;
  final String owner;
  final String name;
  final String descriptor;

  const MemberRefIn({required this.kind, required this.owner, required this.name, required this.descriptor});

  @override
  bool operator ==(Object other) =>
      other is MemberRefIn &&
      other.kind == kind &&
      other.owner == owner &&
      other.name == name &&
      other.descriptor == descriptor;

  @override
  int get hashCode => Object.hash(kind, owner, name, descriptor);

  @override
  String toString() => '$owner.$name$descriptor';
}

/// What a class file references (F6.1), see `ClassFileParser.parseReferences`.
final class ClassReferencesIn {
  final int major;
  final int accessFlags;

  /// Internal name of the class (`com/acme/Foo`).
  final String thisClass;

  /// Referenced classes (internal names, arrays as their element type), without [thisClass].
  final Set<String> types;

  /// Of [types]: the superclass and the interfaces (`extends` / `implements`).
  final Set<String> supertypes;

  /// Of [types]: types named in annotations (annotation types, enum and class values).
  final Set<String> annotationTypes;

  /// Of [types]: every other use of a type (descriptors, class constants other than supertypes and member-ref
  /// owners, operands of `new` / `checkcast` / `instanceof` / `ldc` / …). A type may be in several of these sets.
  final Set<String> typeUses;

  /// Types named only in `Signature` attributes (generic type arguments and bounds), not in [types].
  final Set<String> signatureTypes;

  /// Referenced fields and methods (other classes' and the class's own).
  final Set<MemberRefIn> members;

  /// How often the bytecode uses each of [members] (at least 1; see `ClassFileParser.parseReferences`).
  final Map<MemberRefIn, int> useCounts;

  /// Values of the `CONSTANT_String` entries (string literals), in constant-pool order (search, F7.3).
  final List<String> strings;

  /// Fields and methods the class declares, synthetic ones and class initializers left out (search, F7.1).
  final List<DeclaredMemberIn> declared;

  const ClassReferencesIn({
    required this.major,
    required this.accessFlags,
    required this.thisClass,
    required this.types,
    this.supertypes = const {},
    this.annotationTypes = const {},
    this.typeUses = const {},
    this.signatureTypes = const {},
    required this.members,
    this.useCounts = const {},
    this.strings = const [],
    this.declared = const [],
  });
}

/// A field or method a class declares.
final class DeclaredMemberIn {
  final MemberRefKindIn kind;
  final int accessFlags;
  final String name;
  final String descriptor;

  const DeclaredMemberIn({required this.kind, required this.accessFlags, required this.name, required this.descriptor});
}
