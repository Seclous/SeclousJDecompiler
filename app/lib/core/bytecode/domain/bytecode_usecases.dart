import 'package:seclous_jdecompiler/core/bytecode/domain/bytecode_repo.dart';

final class DisassembleClassUseCase {
  final BytecodeRepo _repo;
  const DisassembleClassUseCase(this._repo);

  Future<String> call(String sha256, int index, String entryName, {String? javaPath}) =>
      _repo.disassemble(sha256, index, entryName, javaPath: javaPath);
}
