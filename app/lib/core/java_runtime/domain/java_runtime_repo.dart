import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';

abstract interface class JavaRuntimeRepo {
  /// The Java runtime for [configuredPath] (`null`: detect automatically). Throws `JavaNotFound` or
  /// `JavaTooOld` (< 17).
  Future<JavaRuntimeEntity> detect({String? configuredPath});

  /// Forgets cached detection results (Java may have been installed or removed meanwhile).
  void invalidate();
}
