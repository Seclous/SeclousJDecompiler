import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_repo.dart';

/// In-memory [JavaRuntimeRepo]: returns [runtime] or throws [failure] (no processes are started).
final class FakeJavaRuntimeRepo implements JavaRuntimeRepo {
  JavaRuntimeEntity runtime;

  /// When set, every detection throws this (e.g. `JavaTooOld`).
  AppException? failure;

  final requestedPaths = <String?>[];
  var invalidations = 0;

  FakeJavaRuntimeRepo({this.runtime = java21, this.failure});

  static const java21 = JavaRuntimeEntity(
    executable: '/usr/lib/jvm/temurin-21/bin/java',
    home: '/usr/lib/jvm/temurin-21',
    version: '21.0.5',
    feature: 21,
    hasJavap: true,
    source: JavaRuntimeSource.path,
  );

  @override
  Future<JavaRuntimeEntity> detect({String? configuredPath}) async {
    requestedPaths.add(configuredPath);
    if (failure case final failure?) throw failure;
    return runtime;
  }

  @override
  void invalidate() => invalidations++;
}
