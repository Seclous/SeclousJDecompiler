import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';

/// Highlights `javap -c -p` output (F5.2): instruction lines (`  12: invokevirtual #7  // Method …`) get
/// offset, mnemonic, constant-pool index, operands and comment; every other line (declarations,
/// `Code:`, exception tables) is highlighted as Java.
abstract final class BytecodeTokenizer {
  static final _instruction = RegExp(r'^(\s*)(\d+)(:)(\s*)([a-z][a-z0-9_]*)?');
  static final _operand = RegExp(r'//.*|#\d+|-?\b\d+(?:\.\d+)?\b|"(?:[^"\\]|\\.)*"?');
  static final _lineBreak = RegExp(r'\r\n|\n|\r');

  static List<CodeToken> tokenize(String text) {
    final tokens = <CodeToken>[];
    var lineStart = 0;
    for (final match in [..._lineBreak.allMatches(text), null]) {
      final lineEnd = match?.start ?? text.length;
      _line(text.substring(lineStart, lineEnd), lineStart, tokens);
      lineStart = match?.end ?? text.length;
    }
    return tokens;
  }

  static void _line(String line, int offset, List<CodeToken> tokens) {
    final instruction = _instruction.firstMatch(line);
    if (instruction == null) {
      for (final t in JavaTokenizer.tokenize(line).tokens) {
        tokens.add(CodeToken(offset + t.start, offset + t.end, t.kind));
      }
      return;
    }
    final labelStart = instruction.group(1)!.length;
    final labelEnd = labelStart + instruction.group(2)!.length + 1;
    tokens.add(CodeToken(offset + labelStart, offset + labelEnd, CodeTokenKind.label));
    var rest = labelEnd;
    if (instruction.group(5) case final mnemonic?) {
      final start = instruction.end - mnemonic.length;
      tokens.add(CodeToken(offset + start, offset + instruction.end, CodeTokenKind.opcode));
      rest = instruction.end;
    }
    for (final operand in _operand.allMatches(line, rest)) {
      final value = operand.group(0)!;
      final kind = value.startsWith('//')
          ? CodeTokenKind.comment
          : value.startsWith('#')
          ? CodeTokenKind.label
          : value.startsWith('"')
          ? CodeTokenKind.string
          : CodeTokenKind.number;
      tokens.add(CodeToken(offset + operand.start, offset + operand.end, kind));
    }
  }
}
