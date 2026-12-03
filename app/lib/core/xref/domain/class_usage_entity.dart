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

  const ClassUsageEntity({
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
    required this.className,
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
