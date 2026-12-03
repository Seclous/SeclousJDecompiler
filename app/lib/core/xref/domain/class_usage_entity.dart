import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';

enum XrefMemberKind { field, method }

/// What "used by" is asked for (F6.2): a class, or one of its fields or methods. Names are internal
/// (`com/acme/Foo`), descriptors as in the class file. References name the owner they were compiled
/// against, so a call through a subclass counts for the subclass, not the declaring class.
final class XrefTarget {
  final String className;
  final XrefMemberKind? memberKind;
  final String? memberName;
  final String? memberDescriptor;

  const XrefTarget.ofClass(this.className) : memberKind = null, memberName = null, memberDescriptor = null;

  const XrefTarget.ofMember(
    this.className, {
    required XrefMemberKind kind,
    required String name,
    required String descriptor,
  }) : memberKind = kind,
       memberName = name,
       memberDescriptor = descriptor;

  bool get isMember => memberKind != null;

  @override
  bool operator ==(Object other) =>
      other is XrefTarget &&
      other.className == className &&
      other.memberKind == memberKind &&
      other.memberName == memberName &&
      other.memberDescriptor == memberDescriptor;

  @override
  int get hashCode => Object.hash(className, memberKind, memberName, memberDescriptor);
}

/// A class that references the target of a "used by" query.
final class ClassUsageEntity {
  final String archiveSha256;

  /// Display path of the archive (its shallowest location).
  final String archivePath;
  final String entryName;

  /// Internal name.
  final String className;

  /// How often the class uses the member target, by its bytecode (1 for a class target).
  final int useCount;

  const ClassUsageEntity({
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
    required this.className,
    this.useCount = 1,
  });

  /// `com.acme.Foo`.
  String get name => JavaDescriptors.className(className);
}

/// Where a referenced class comes from.
enum ClassResolution {
  /// Defined in a scanned archive.
  archive,

  /// Part of the Java platform (JDK).
  platform,

  /// Found nowhere (F6.4).
  unresolved,
}

/// A class referenced by a class ("uses"), with an archive that defines it.
final class ClassDependencyEntity {
  /// Internal name.
  final String className;

  /// References to the class and its members.
  final int refCount;
  final ClassResolution resolution;
  final String? archiveSha256;
  final String? archivePath;
  final String? entryName;

  const ClassDependencyEntity({
    required this.className,
    required this.refCount,
    required this.resolution,
    this.archiveSha256,
    this.archivePath,
    this.entryName,
  });

  /// `com.acme.Foo`.
  String get name => JavaDescriptors.className(className);
}

/// A field or method of a class in a scanned archive: what a member name in a source links to (F5.3).
final class MemberReferenceEntity {
  /// Internal name of the owner (the class the reference was compiled against, or the declaring class).
  final String ownerClass;
  final XrefMemberKind kind;
  final String name;
  final String descriptor;
  final String archiveSha256;
  final String archivePath;

  /// Class entry of [ownerClass].
  final String entryName;

  const MemberReferenceEntity({
    required this.ownerClass,
    required this.kind,
    required this.name,
    required this.descriptor,
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
  });

  bool get isMethod => kind == XrefMemberKind.method;

  @override
  bool operator ==(Object other) =>
      other is MemberReferenceEntity &&
      other.ownerClass == ownerClass &&
      other.kind == kind &&
      other.name == name &&
      other.descriptor == descriptor &&
      other.archiveSha256 == archiveSha256;

  @override
  int get hashCode => Object.hash(ownerClass, kind, name, descriptor, archiveSha256);

  /// `Money.plus(Money)` / `Invoice.lines`: owner's simple name, member, erased simple parameter types.
  String get label {
    final owner = ownerClass.substring(ownerClass.lastIndexOf('/') + 1).replaceAll(r'$', '.');
    if (!isMethod) return '$owner.$name';
    final types = JavaDescriptors.methodTypes(descriptor)?.parameters ?? const [];
    final simple = [for (final t in types) t.substring(t.lastIndexOf('.') + 1).replaceAll(r'$', '.')];
    return '$owner.$name(${simple.join(', ')})';
  }
}
