import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';

/// A clickable member name in a source (F5.3): `[start, end)` may mean any of [targets] (several: the user
/// picks one). [declaration]: the name is where the member is declared in this source (not a use).
typedef MemberLink = ({int start, int end, List<MemberReferenceEntity> targets, bool declaration});

/// Finds the field and method names of a decompiled source and what they refer to, without a Java parser:
///
/// - **Declarations** directly in the body of the shown top-level class (`Money total()`, `List<Line> lines;`)
///   match [declared] (its class-file members) by name; overloaded methods by their erased parameter types,
///   else by parameter count.
/// - **Uses**: `x.name(`, `Type::name`, `name(` match the [referenced] members of that name (what the class and
///   its nested classes reference, from the xref index) plus declared methods for unqualified, `this.` / `this::`
///   and `Own.` / `Own::` uses (the index has no self references);
///   `x.name` (no call) matches referenced fields, declared ones only when qualified like that.
///
/// Type names (upper-case, linked by `TypeLinks`), locals and parameters are never linked; neither is a name
/// with no candidate.
abstract final class MemberLinks {
  static const _notDeclarationAfter = {'new', 'return', 'throw', 'case', 'else', 'assert', 'yield', 'package'};

  static List<MemberLink> resolve(
    String text,
    JavaTokens tokens, {
    required List<MemberReferenceEntity> declared,
    required List<MemberReferenceEntity> referenced,
  }) {
    if (declared.isEmpty && referenced.isEmpty) return const [];
    final depths = _braceDepths(text, tokens);
    final owner = declared.firstOrNull?.ownerClass;
    final ownName = owner?.substring(owner.lastIndexOf('/') + 1);
    final links = <MemberLink>[];

    List<MemberReferenceEntity> named(List<MemberReferenceEntity> list, String name, {required bool method}) => [
      for (final m in list)
        if (m.name == name && m.isMethod == method) m,
    ];

    for (var k = 0; k < tokens.identifiers.length; k++) {
      final id = tokens.identifiers[k];
      final word = text.substring(id.start, id.end);
      if (JavaTokenizer.isTypeName(word) || _isAnnotation(text, id.start)) continue;

      final before = _previous(text, id.start);
      final after = _next(text, id.end);
      final isCall = after.char == '(';
      final viaDot = before.char == '.';
      final viaRef = before.char == ':' && before.index > 0 && text[before.index - 1] == ':';
      // `this.x`, `this::x`, `Own.x`, `Own::x`: the class's own member (self references are not indexed).
      final qualifier = viaDot ? _wordBefore(text, before.index) : (viaRef ? _wordBefore(text, before.index - 1) : '');
      final viaThis = qualifier == 'this' || (ownName != null && qualifier == ownName);

      List<MemberReferenceEntity> targets;
      var declaration = false;
      if (depths[k] == (brace: 1, paren: 0) && !viaDot && !viaRef && _isDeclaration(text, before)) {
        declaration = true;
        if (isCall) {
          targets = _byParameters(named(declared, word, method: true), text, after.index);
        } else if (const {'=', ';', ','}.contains(after.char)) {
          targets = named(declared, word, method: false);
        } else {
          continue;
        }
      } else if (isCall || viaRef) {
        targets = [
          if (viaDot || viaRef) ...named(referenced, word, method: true),
          if (!viaDot && !viaRef || viaThis) ...named(declared, word, method: true),
          if (!viaDot && !viaRef) ...named(referenced, word, method: true),
        ];
      } else if (viaDot) {
        targets = [...named(referenced, word, method: false), if (viaThis) ...named(declared, word, method: false)];
      } else {
        continue;
      }
      final distinct = targets.toSet().toList();
      if (distinct.isNotEmpty) {
        links.add((start: id.start, end: id.end, targets: distinct, declaration: declaration));
      }
    }
    return links;
  }

  /// The constructor of the top-level class [simpleName] with [descriptor] (`<init>`): the name of a declaration
  /// `Name(` in the class body, overloads by erased simple parameter types, else by count, else the first one
  /// (decompilers drop synthetic parameters, e.g. of enums). `null` when the source declares none (implicit).
  static CodeRange? constructorDeclaration(String text, JavaTokens tokens, String simpleName, String descriptor) {
    final depths = _braceDepths(text, tokens);
    final candidates = <(CodeRange, List<String>?)>[];
    for (var k = 0; k < tokens.identifiers.length; k++) {
      final id = tokens.identifiers[k];
      if (depths[k] != (brace: 1, paren: 0) || text.substring(id.start, id.end) != simpleName) continue;
      final after = _next(text, id.end);
      final before = _previous(text, id.start);
      if (after.char != '(' || before.char == '.' || _wordEndingAt(text, before.index) == 'new') continue;
      candidates.add((id, _parameterTypes(text, after.index)));
    }
    if (candidates.isEmpty) return null;
    final wanted = [
      for (final t in JavaDescriptors.methodTypes(descriptor)?.parameters ?? const <String>[]) _simple(t),
    ];
    for (final (range, params) in candidates) {
      if (params != null && _sameList(params, wanted)) return range;
    }
    for (final (range, params) in candidates) {
      if (params?.length == wanted.length) return range;
    }
    return candidates.first.$1;
  }

  /// The first static initializer (`<clinit>`) of the top-level class: its `static` keyword; `null` if none.
  static CodeRange? staticInitializer(String text, JavaTokens tokens) {
    for (final t in tokens.tokens) {
      if (t.kind != CodeTokenKind.keyword || text.substring(t.start, t.end) != 'static') continue;
      if (_next(text, t.end).char != '{' || _depthAt(text, tokens, t.start) != (brace: 1, paren: 0)) continue;
      return (start: t.start, end: t.end);
    }
    return null;
  }

  /// Brace and parenthesis depth at [offset] (outside strings and comments).
  static ({int brace, int paren}) _depthAt(String text, JavaTokens tokens, int offset) =>
      _braceDepths(text, JavaTokens(tokens.tokens, [(start: offset, end: offset)])).single;

  /// Brace and parenthesis depth (outside strings and comments) at each identifier's start; declarations are
  /// at brace depth 1 outside parentheses (parameters are not fields).
  static List<({int brace, int paren})> _braceDepths(String text, JavaTokens tokens) {
    final skipped = [
      for (final t in tokens.tokens)
        if (t.kind == CodeTokenKind.string || t.kind == CodeTokenKind.comment) t,
    ];
    final depths = <({int brace, int paren})>[];
    var depth = 0;
    var paren = 0;
    var pos = 0;
    var s = 0;
    for (final id in tokens.identifiers) {
      while (pos < id.start) {
        if (s < skipped.length && skipped[s].start == pos) {
          pos = skipped[s].end;
          s++;
          continue;
        }
        while (s < skipped.length && skipped[s].end <= pos) {
          s++;
        }
        final c = text.codeUnitAt(pos);
        if (c == 0x7B) depth++;
        if (c == 0x7D) depth--;
        if (c == 0x28) paren++;
        if (c == 0x29) paren--;
        pos++;
      }
      depths.add((brace: depth, paren: paren));
    }
    return depths;
  }

  static bool _isAnnotation(String text, int start) {
    var i = start - 1;
    while (i >= 0 && (text[i] == '.' || _isWordChar(text.codeUnitAt(i)))) {
      i--;
    }
    return i >= 0 && text[i] == '@';
  }

  /// A declared name follows a type (`Money total(`, `List<Line> lines`, `int[] a`), not an operator or a
  /// keyword like `return`.
  static bool _isDeclaration(String text, ({String char, int index}) before) {
    if (before.char == '>' || before.char == ']') return true;
    if (before.char.isEmpty || !_isWordChar(before.char.codeUnitAt(0))) return false;
    return !_notDeclarationAfter.contains(_wordEndingAt(text, before.index));
  }

  /// Overloads narrowed by the parameter list starting at [open] (`(`): erased simple type names, else count.
  static List<MemberReferenceEntity> _byParameters(List<MemberReferenceEntity> candidates, String text, int open) {
    if (candidates.length < 2) return candidates;
    final params = _parameterTypes(text, open);
    if (params == null) return candidates;
    List<String> descriptorTypes(MemberReferenceEntity m) => [
      for (final t in JavaDescriptors.methodTypes(m.descriptor)?.parameters ?? const <String>[]) _simple(t),
    ];
    final exact = [
      for (final m in candidates)
        if (_sameList(descriptorTypes(m), params)) m,
    ];
    if (exact.isNotEmpty) return exact;
    return [
      for (final m in candidates)
        if (descriptorTypes(m).length == params.length) m,
    ];
  }

  /// Erased simple parameter types of the declaration whose `(` is at [open]; `null` if unbalanced.
  static List<String>? _parameterTypes(String text, int open) {
    var depth = 0;
    var close = -1;
    for (var i = open; i < text.length; i++) {
      if (text[i] == '(') depth++;
      if (text[i] == ')' && --depth == 0) {
        close = i;
        break;
      }
    }
    if (close < 0) return null;
    final inner = text.substring(open + 1, close).trim();
    if (inner.isEmpty) return const [];
    final params = <String>[];
    var angle = 0;
    var start = 0;
    for (var i = 0; i <= inner.length; i++) {
      final c = i < inner.length ? inner[i] : ',';
      if (c == '<') angle++;
      if (c == '>') angle--;
      if (c == ',' && angle == 0) {
        params.add(inner.substring(start, i));
        start = i + 1;
      }
    }
    return [
      for (final param in params)
        _simple(
          param
              .replaceAll(RegExp(r'@[\w.$]+(\([^)]*\))?'), '')
              .replaceAll(RegExp(r'\bfinal\b'), '')
              .replaceAll(RegExp(r'<[^<>]*>'), '')
              .replaceAll(RegExp(r'<[^<>]*>'), '')
              .replaceAll('...', '[]')
              .trim()
              .replaceAll(RegExp(r'\s*[\w$]+$'), '')
              .replaceAll(' ', ''),
        ),
    ];
  }

  /// `java.lang.String[]` / `a.Outer$Inner` / `Outer.Inner` → `String[]` / `Inner`.
  static String _simple(String type) {
    final dot = type.lastIndexOf(RegExp(r'[.$]'));
    return dot < 0 ? type : type.substring(dot + 1);
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static ({String char, int index}) _previous(String text, int start) {
    var i = start - 1;
    while (i >= 0 && _isSpace(text.codeUnitAt(i))) {
      i--;
    }
    return i < 0 ? (char: '', index: -1) : (char: text[i], index: i);
  }

  static ({String char, int index}) _next(String text, int end) {
    var i = end;
    while (i < text.length && _isSpace(text.codeUnitAt(i))) {
      i++;
    }
    return i >= text.length ? (char: '', index: text.length) : (char: text[i], index: i);
  }

  /// The word ending at [index] (inclusive).
  static String _wordEndingAt(String text, int index) {
    var i = index;
    while (i >= 0 && _isWordChar(text.codeUnitAt(i))) {
      i--;
    }
    return text.substring(i + 1, index + 1);
  }

  /// The word before the character at [index] (e.g. `this` for the `.` of `this.x`).
  static String _wordBefore(String text, int index) {
    final prev = _previous(text, index);
    return prev.index < 0 ? '' : _wordEndingAt(text, prev.index);
  }

  static bool _isSpace(int c) => c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D;

  static bool _isWordChar(int c) =>
      (c >= 0x30 && c <= 0x39) ||
      (c >= 0x41 && c <= 0x5A) ||
      (c >= 0x61 && c <= 0x7A) ||
      c == 0x5F ||
      c == 0x24 ||
      c > 0x7F;
}
