/// What a highlighted piece of code is (F5.1). Text between tokens is plain.
enum CodeTokenKind {
  keyword,

  /// `true`, `false`, `null`.
  literal,

  /// Identifier that names a type by convention (starts upper-case, not an all-caps constant).
  type,
  string,
  number,
  comment,
  annotation,

  /// Bytecode: an instruction mnemonic (`invokevirtual`).
  opcode,

  /// Bytecode: an instruction offset (`12:`) or constant-pool index (`#7`).
  label,
}

/// A highlighted range `[start, end)` of a text (UTF-16 offsets).
final class CodeToken {
  final int start;
  final int end;
  final CodeTokenKind kind;

  const CodeToken(this.start, this.end, this.kind);

  @override
  bool operator ==(Object other) =>
      other is CodeToken && other.start == start && other.end == end && other.kind == kind;

  @override
  int get hashCode => Object.hash(start, end, kind);

  @override
  String toString() => 'CodeToken($start, $end, ${kind.name})';
}
