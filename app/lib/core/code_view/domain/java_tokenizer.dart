import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';

/// An identifier outside comments and strings, `[start, end)`.
typedef CodeRange = ({int start, int end});

/// Java source split into highlighted tokens (F5.1) plus every identifier (for type links, F5.3).
final class JavaTokens {
  /// Sorted, non-overlapping.
  final List<CodeToken> tokens;

  /// Sorted; inside annotations too (`@Foo` → `Foo`).
  final List<CodeRange> identifiers;

  const JavaTokens(this.tokens, this.identifiers);
}

/// A lenient Java lexer for highlighting decompiled sources: never fails, unknown characters stay plain,
/// unterminated strings/comments end at the end of the line/text. Types are recognised by convention
/// (upper-case first letter), which is what decompiled code follows.
abstract final class JavaTokenizer {
  static const keywords = {
    'abstract', 'assert', 'boolean', 'break', 'byte', 'case', 'catch', 'char', 'class', 'const', 'continue', //
    'default', 'do', 'double', 'else', 'enum', 'extends', 'final', 'finally', 'float', 'for', 'goto', 'if',
    'implements', 'import', 'instanceof', 'int', 'interface', 'long', 'native', 'new', 'package', 'private',
    'protected', 'public', 'return', 'short', 'static', 'strictfp', 'super', 'switch', 'synchronized', 'this',
    'throw', 'throws', 'transient', 'try', 'void', 'volatile', 'while',
    // Contextual keywords as decompilers print them.
    'var', 'record', 'yield', 'sealed', 'permits', 'non-sealed',
  };

  static const literals = {'true', 'false', 'null'};

  static JavaTokens tokenize(String text) {
    final tokens = <CodeToken>[];
    final identifiers = <CodeRange>[];
    final n = text.length;
    var i = 0;

    int lineEnd(int from) {
      var j = from;
      while (j < n && text.codeUnitAt(j) != 0x0A && text.codeUnitAt(j) != 0x0D) {
        j++;
      }
      return j;
    }

    while (i < n) {
      final c = text.codeUnitAt(i);
      final next = i + 1 < n ? text.codeUnitAt(i + 1) : -1;

      // Comments.
      if (c == 0x2F && next == 0x2F) {
        final end = lineEnd(i);
        tokens.add(CodeToken(i, end, CodeTokenKind.comment));
        i = end;
        continue;
      }
      if (c == 0x2F && next == 0x2A) {
        final close = text.indexOf('*/', i + 2);
        final end = close < 0 ? n : close + 2;
        tokens.add(CodeToken(i, end, CodeTokenKind.comment));
        i = end;
        continue;
      }

      // Text blocks, strings, chars.
      if (c == 0x22 && text.startsWith('"""', i)) {
        var j = i + 3;
        while (j < n && !text.startsWith('"""', j)) {
          j += text.codeUnitAt(j) == 0x5C ? 2 : 1;
        }
        final end = j >= n ? n : j + 3;
        tokens.add(CodeToken(i, end, CodeTokenKind.string));
        i = end;
        continue;
      }
      if (c == 0x22 || c == 0x27) {
        final end = _quoted(text, i, c);
        tokens.add(CodeToken(i, end, CodeTokenKind.string));
        i = end;
        continue;
      }

      // Numbers (also `.5`).
      if (_isDigit(c) || (c == 0x2E && _isDigit(next) && (i == 0 || !_isIdentifierPart(text.codeUnitAt(i - 1))))) {
        final end = _number(text, i);
        tokens.add(CodeToken(i, end, CodeTokenKind.number));
        i = end;
        continue;
      }

      // Annotations: `@Name`, `@a.b.Name` (not `@interface`).
      if (c == 0x40 && next >= 0 && _isIdentifierStart(next)) {
        var j = i + 1;
        while (true) {
          final start = j;
          j = _identifierEnd(text, j);
          if (text.substring(start, j) == 'interface') {
            tokens.add(CodeToken(i, j, CodeTokenKind.keyword));
            break;
          }
          identifiers.add((start: start, end: j));
          if (j + 1 < n && text.codeUnitAt(j) == 0x2E && _isIdentifierStart(text.codeUnitAt(j + 1))) {
            j++;
            continue;
          }
          tokens.add(CodeToken(i, j, CodeTokenKind.annotation));
          break;
        }
        i = j;
        continue;
      }

      // Identifiers and keywords.
      if (_isIdentifierStart(c)) {
        var end = _identifierEnd(text, i);
        // `non-sealed` is the only hyphenated keyword.
        if (text.startsWith('non-sealed', i) && (i + 10 >= n || !_isIdentifierPart(text.codeUnitAt(i + 10)))) {
          end = i + 10;
        }
        final word = text.substring(i, end);
        if (keywords.contains(word)) {
          tokens.add(CodeToken(i, end, CodeTokenKind.keyword));
        } else if (literals.contains(word)) {
          tokens.add(CodeToken(i, end, CodeTokenKind.literal));
        } else {
          identifiers.add((start: i, end: end));
          if (isTypeName(word)) tokens.add(CodeToken(i, end, CodeTokenKind.type));
        }
        i = end;
        continue;
      }

      i++;
    }
    return JavaTokens(tokens, identifiers);
  }

  /// `Foo`, `T`, `URLConnection` are types; `MAX_VALUE`, `foo` are not.
  static bool isTypeName(String word) {
    final first = word.codeUnitAt(0);
    if (!(first >= 0x41 && first <= 0x5A)) return false;
    if (word.length == 1) return true;
    return word.contains(RegExp('[a-z]'));
  }

  static int _quoted(String text, int start, int quote) {
    var j = start + 1;
    while (j < text.length) {
      final c = text.codeUnitAt(j);
      if (c == 0x5C) {
        j += 2;
        continue;
      }
      if (c == quote) return j + 1;
      if (c == 0x0A || c == 0x0D) return j;
      j++;
    }
    return text.length;
  }

  static int _number(String text, int start) {
    var j = start;
    final n = text.length;
    if (text.codeUnitAt(j) == 0x30 && j + 1 < n && 'xXbB'.contains(text[j + 1])) {
      j += 2;
      while (j < n && (_isHexDigit(text.codeUnitAt(j)) || text.codeUnitAt(j) == 0x5F)) {
        j++;
      }
    } else {
      while (j < n) {
        final c = text.codeUnitAt(j);
        if (_isDigit(c) || c == 0x5F || c == 0x2E) {
          j++;
        } else if ((c == 0x65 || c == 0x45) && j + 1 < n) {
          // Exponent: e10, e+10, e-10.
          j++;
          if (text.codeUnitAt(j) == 0x2B || text.codeUnitAt(j) == 0x2D) j++;
        } else {
          break;
        }
      }
    }
    if (j < n && 'lLfFdD'.contains(text[j])) j++;
    return j;
  }

  static int _identifierEnd(String text, int start) {
    var j = start + 1;
    while (j < text.length && _isIdentifierPart(text.codeUnitAt(j))) {
      j++;
    }
    return j;
  }

  static bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

  static bool _isHexDigit(int c) => _isDigit(c) || (c >= 0x41 && c <= 0x46) || (c >= 0x61 && c <= 0x66);

  static bool _isIdentifierStart(int c) =>
      (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) || c == 0x5F || c == 0x24 || c > 0x7F;

  static bool _isIdentifierPart(int c) => _isIdentifierStart(c) || _isDigit(c);
}
