import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/bytecode/data/bytecode_repo_impl.dart';
import 'package:seclous_jdecompiler/core/bytecode/domain/bytecode_usecases.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/java_runtime/state/java_runtime_provider.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

/// `true` when the configured (or detected) Java is a JDK with `javap`: only then the class view shows its
/// *Bytecode* tab (F5.2). `false` while detecting and without a usable Java.
final bytecodeAvailableProvider = Provider<bool>(
  (Ref ref) => ref.watch(javaRuntimeProvider.select((s) => s.value?.hasJavap ?? false)),
);

/// ViewModel of a class's bytecode (`javap -c -p`, F5.2), produced when the tab is opened (the service keeps
/// recent results). Re-runs when the workspace, the inventory or the configured Java changes.
final class BytecodeNotifier extends AsyncNotifier<String> {
  final EntryKey key;

  BytecodeNotifier(this.key);

  @override
  FutureOr<String> build() async {
    ref
      ..watch(workspaceProvider.select((s) => s.value?.path))
      ..watch(scanSummaryProvider.select((s) => s.value?.lastScanAt));
    final javaPath = await ref.watch(settingsProvider.selectAsync((s) => s.javaPath));
    return DisassembleClassUseCase(ref.read(bytecodeRepoProvider))
        .call(key.sha256, key.entry.index, key.entry.name, javaPath: javaPath);
  }
}

final bytecodeProvider = AsyncNotifierProvider.autoDispose.family<BytecodeNotifier, String, EntryKey>(
  BytecodeNotifier.new,
);
