import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/bytecode/domain/bytecode_repo.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/services/java/java_runtime_service.dart';
import 'package:seclous_jdecompiler/services/java/javap_service.dart';

final class BytecodeRepoImpl implements BytecodeRepo {
  final JavapService _javap;
  final JavaRuntimeService _java;

  const BytecodeRepoImpl(this._javap, this._java);

  @override
  Future<String> disassemble(String sha256, int index, String entryName, {String? javaPath}) =>
      guardExceptions(() async {
        final java = await _java.detect(configuredPath: javaPath);
        final javap = java.javap;
        if (javap == null) throw DisassemblerUnavailable(cause: 'No javap next to ${java.executable}');
        return _javap.disassemble(sha256, index, entryName, javap: javap);
      });
}

final bytecodeRepoProvider = Provider<BytecodeRepo>(
  (Ref ref) => BytecodeRepoImpl(ref.watch(javapServiceProvider), ref.watch(javaRuntimeServiceProvider)),
);
