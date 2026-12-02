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
