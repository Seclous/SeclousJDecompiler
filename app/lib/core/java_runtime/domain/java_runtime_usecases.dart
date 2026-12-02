import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_repo.dart';

final class DetectJavaRuntimeUseCase {
  final JavaRuntimeRepo _repo;
  const DetectJavaRuntimeUseCase(this._repo);

  /// [refresh] re-runs the detection instead of using a cached result.
  Future<JavaRuntimeEntity> call({String? configuredPath, bool refresh = false}) {
    if (refresh) _repo.invalidate();
    return _repo.detect(configuredPath: configuredPath);
  }
}
