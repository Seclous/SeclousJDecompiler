import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_repo.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_in.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_service.dart';

final class JavaRuntimeRepoImpl implements JavaRuntimeRepo {
  final JavaRuntimeService _service;

  const JavaRuntimeRepoImpl(this._service);

  @override
  Future<JavaRuntimeEntity> detect({String? configuredPath}) => guardExceptions(() async {
    final r = await _service.detect(configuredPath: configuredPath);
    return JavaRuntimeEntity(
      executable: r.executable,
      home: r.home,
      version: r.version,
      feature: r.feature,
      hasJavap: r.javap != null,
      source: switch (r.source) {
        JavaSourceIn.configured => JavaRuntimeSource.configured,
        JavaSourceIn.javaHome => JavaRuntimeSource.javaHome,
        JavaSourceIn.path => JavaRuntimeSource.path,
      },
    );
  });

  @override
  void invalidate() => _service.invalidate();
}

final javaRuntimeRepoProvider = Provider<JavaRuntimeRepo>(
  (Ref ref) => JavaRuntimeRepoImpl(ref.watch(javaRuntimeServiceProvider)),
);
