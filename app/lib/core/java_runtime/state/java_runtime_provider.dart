import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/java_runtime/data/java_runtime_repo_impl.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_entity.dart';
import 'package:seclous_jdecompiler/core/java_runtime/domain/java_runtime_usecases.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';

/// ViewModel of the Java runtime the decompiler uses (F4.1); re-detects when the configured Java path
/// changes. Errors are `JavaNotFound` / `JavaTooOld`.
final class JavaRuntimeNotifier extends AsyncNotifier<JavaRuntimeEntity> {
  @override
  FutureOr<JavaRuntimeEntity> build() async {
    final javaPath = await ref.watch(settingsProvider.selectAsync((s) => s.javaPath));
    return DetectJavaRuntimeUseCase(ref.read(javaRuntimeRepoProvider)).call(configuredPath: javaPath);
  }

  /// Detects again (e.g. after Java was installed).
  Future<void> refresh() async {
    final detect = DetectJavaRuntimeUseCase(ref.read(javaRuntimeRepoProvider));
    final javaPath = ref.read(settingsProvider).value?.javaPath;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => detect(configuredPath: javaPath, refresh: true));
  }
}

final javaRuntimeProvider = AsyncNotifierProvider<JavaRuntimeNotifier, JavaRuntimeEntity>(JavaRuntimeNotifier.new);
