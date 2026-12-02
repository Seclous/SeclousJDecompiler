import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';
import 'package:seclous_jdecompiler/core/scan/domain/java_version.dart';

/// Kind of a class file.
enum ClassKind { classType, interfaceType, annotationType, enumType, recordType, module }

/// A field or method of a class.
final class MemberEntity {
  final int accessFlags;
  final String name;

  /// As stored (`(J)Lcom/acme/Invoice;`).
  final String descriptor;

  /// Generic signature (`Signature` attribute), if any.
  final String? signature;
  final List<String> attributes;

  /// Methods: attributes inside `Code` (`LineNumberTable`, `LocalVariableTable`, …).
  final List<String> codeAttributes;

  const MemberEntity({
    required this.accessFlags,
    required this.name,
    required this.descriptor,
    this.signature,
    this.attributes = const [],
    this.codeAttributes = const [],
  });

  bool get isDeprecated => attributes.contains('Deprecated');
  bool get isSynthetic => accessFlags & AccessFlags.synthetic != 0 || attributes.contains('Synthetic');
  bool get isStatic => accessFlags & AccessFlags.static != 0;

  /// `+` public, `#` protected, `-` private, `~` package-private (UML-like marker for member lists).
  String get visibility {
    if (accessFlags & AccessFlags.public != 0) return '+';
    if (accessFlags & AccessFlags.protected != 0) return '#';
    if (accessFlags & AccessFlags.private != 0) return '-';
    return '~';
  }
}

/// A parsed class file (F3.2), with the derived facts the class view shows.
final class ClassInfoEntity {
  final int major;
  final int minor;
  final int accessFlags;

  /// Internal name (`com/acme/Foo`, `module-info`).
  final String internalName;
  final String? superName;
  final List<String> interfaces;
  final List<MemberEntity> fields;
  final List<MemberEntity> methods;
  final String? sourceFile;
  final String? signature;
  final List<String> attributes;
  final int constantPoolCount;

  /// Bytes of the class file.
  final int size;

  const ClassInfoEntity({
    required this.major,
    required this.minor,
    required this.accessFlags,
    required this.internalName,
    this.superName,
    this.interfaces = const [],
    this.fields = const [],
    this.methods = const [],
    this.sourceFile,
    this.signature,
    this.attributes = const [],
    this.constantPoolCount = 0,
    this.size = 0,
  });

  /// `com.acme.Foo`
  String get name => JavaDescriptors.className(internalName);
  String get simpleName => JavaDescriptors.simpleName(name);
  String? get superClassName => superName == null ? null : JavaDescriptors.className(superName!);
  List<String> get interfaceNames => [for (final i in interfaces) JavaDescriptors.className(i)];

  /// `21` for major 65.
  String get javaVersion => JavaVersion.fromMajor(major);

  /// Java 11+ preview features (minor 0xFFFF).
  bool get usesPreviewFeatures => minor == 0xFFFF;

  ClassKind get kind {
    if (accessFlags & AccessFlags.module != 0) return ClassKind.module;
    if (accessFlags & AccessFlags.annotation != 0) return ClassKind.annotationType;
    if (accessFlags & AccessFlags.interface != 0) return ClassKind.interfaceType;
    if (accessFlags & AccessFlags.enumFlag != 0) return ClassKind.enumType;
    if (superName == 'java/lang/Record') return ClassKind.recordType;
    return ClassKind.classType;
  }

  bool get isDeprecated => attributes.contains('Deprecated');

  /// Some method has a `LineNumberTable` (compiled with `-g:lines`, the default).
  bool get hasLineNumbers => methods.any((m) => m.codeAttributes.contains('LineNumberTable'));

  /// Some method has a `LocalVariableTable` (compiled with `-g:vars`).
  bool get hasLocalVariables => methods.any((m) => m.codeAttributes.contains('LocalVariableTable'));
}

/// Access flags (JVMS tables 4.1-B, 4.5-A, 4.6-A) and their Java keywords.
abstract final class AccessFlags {
  static const public = 0x0001;
  static const private = 0x0002;
  static const protected = 0x0004;
  static const static = 0x0008;
  static const finalFlag = 0x0010;
  static const superOrSynchronized = 0x0020;
  static const volatileOrBridge = 0x0040;
  static const transientOrVarargs = 0x0080;
  static const native = 0x0100;
  static const interface = 0x0200;
  static const abstract = 0x0400;
  static const strict = 0x0800;
  static const synthetic = 0x1000;
  static const annotation = 0x2000;
  static const enumFlag = 0x4000;
  static const module = 0x8000;

  /// Flag names of a class as `javap` prints them (`public final super`).
  static List<String> classFlagNames(int flags) => _names(flags, const {
    public: 'public',
    finalFlag: 'final',
    superOrSynchronized: 'super',
    interface: 'interface',
    abstract: 'abstract',
    synthetic: 'synthetic',
    annotation: 'annotation',
    enumFlag: 'enum',
    module: 'module',
  });

  /// Modifiers of a field in source order (`private static final`).
  static List<String> fieldModifiers(int flags) => _names(flags, const {
    public: 'public',
    private: 'private',
    protected: 'protected',
    static: 'static',
    finalFlag: 'final',
    volatileOrBridge: 'volatile',
    transientOrVarargs: 'transient',
  });

  /// Modifiers of a method in source order (`public abstract`, `public static synchronized`).
  static List<String> methodModifiers(int flags) => _names(flags, const {
    public: 'public',
    private: 'private',
    protected: 'protected',
    abstract: 'abstract',
    static: 'static',
    finalFlag: 'final',
    superOrSynchronized: 'synchronized',
    native: 'native',
    strict: 'strictfp',
  });

  static List<String> _names(int flags, Map<int, String> names) => [
    for (final MapEntry(key: flag, value: name) in names.entries)
      if (flags & flag != 0) name,
  ];
}
