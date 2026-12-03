abstract interface class BytecodeRepo {
  /// `javap -c -p` output of entry number [index] (named [entryName]) of archive [sha256] (F5.2), run with the
  /// `javap` next to the Java at [javaPath] (`null`: detected).
  ///
  /// Throws `JavaNotFound` / `JavaTooOld` without a usable Java, `DisassemblerUnavailable` if it has no
  /// `javap` (a JRE) and `DisassemblerFailed` if `javap` fails or times out.
  Future<String> disassemble(String sha256, int index, String entryName, {String? javaPath});
}
