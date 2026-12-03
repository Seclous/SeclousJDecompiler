import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/member_links.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';

/// A resolved type name of a source (`TypeLinks`) with the internal name of its class.
typedef TypeMatch = ({int start, int end, String className});

/// Finds where a decompiled source uses a "used by" target (F6.2), so the code view can reveal those lines.
///
/// Resolved links come first: member links whose candidates contain the member (literal owner, name,
/// descriptor), or type links to the class. Without any (the index lacks the reference, the link was ambiguous
/// in another way), the plausible names: `name(` / `::name` for methods, `.name` for fields (any `name` if no
/// dotted one), the simple name for classes. Declarations are never uses; `import` / `package` lines only count
/// when nothing else matches.
abstract final class UsageLocator {
  /// The first use of [target] (what [findAll] lists first), or `null`.
  static CodeRange? find(
    String text,
    JavaTokens tokens,
    XrefTarget target, {
    required List<MemberLink> memberLinks,
    required List<TypeMatch> typeLinks,
  }) => findAll(text, tokens, target, memberLinks: memberLinks, typeLinks: typeLinks).firstOrNull;

  /// Every use of [target] in the source, in source order.
  static List<CodeRange> findAll(
    String text,
    JavaTokens tokens,
    XrefTarget target, {
    required List<MemberLink> memberLinks,
    required List<TypeMatch> typeLinks,
  }) {
    final header = _HeaderLines(text);
    List<CodeRange> body(Iterable<CodeRange> ranges) {
      final all = ranges.toList();
      final outside = [
        for (final r in all)
          if (!header.contains(r.start)) r,
      ];
      return outside.isNotEmpty ? outside : all;
    }

    final memberName = target.memberName;
    if (memberName == null) {
      final simple = target.className.substring(target.className.lastIndexOf(RegExp(r'[/$]')) + 1);
      final linked = body([
        for (final l in typeLinks)
          if (l.className == target.className) (start: l.start, end: l.end),
      ]);
      return linked.isNotEmpty
          ? linked
          : body(tokens.identifiers.where((id) => text.substring(id.start, id.end) == simple));
    }

    final isMethod = target.memberKind == XrefMemberKind.method;
    bool matches(MemberReferenceEntity m) =>
        m.ownerClass == target.className &&
        m.kind == target.memberKind &&
        m.name == memberName &&
        m.descriptor == target.memberDescriptor;
    // Declarations are not uses (the class may use its own member, F6.2).
    final declarations = {
      for (final l in memberLinks)
        if (l.declaration) l.start,
    };
    final named = tokens.identifiers.where(
      (id) => text.substring(id.start, id.end) == memberName && !declarations.contains(id.start),
    );
    final calls = named.where((id) => _next(text, id.end) == '(' || _previous(text, id.start) == ':');
    final fields = named.where((id) => _next(text, id.end) != '(');
    final linked = body([
      for (final l in memberLinks)
        if (!l.declaration && l.targets.any(matches)) (start: l.start, end: l.end),
    ]);
    if (linked.isNotEmpty) return linked;
    if (isMethod) return body(calls);
    // `x.name` uses; without any, also plain `name` (an inherited field used without a dot, or a local).
    final dotted = body(fields.where((id) => _previous(text, id.start) == '.'));
    return dotted.isNotEmpty ? dotted : body(fields);
  }

  static String _previous(String text, int start) {
    var i = start - 1;
    while (i >= 0 && _isSpace(text.codeUnitAt(i))) {
      i--;
    }
    return i < 0 ? '' : text[i];
  }

  static String _next(String text, int end) {
    var i = end;
    while (i < text.length && _isSpace(text.codeUnitAt(i))) {
      i++;
    }
    return i >= text.length ? '' : text[i];
  }

  static bool _isSpace(int c) => c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D;
}

/// `package` and `import` lines of a source.
final class _HeaderLines {
  final List<CodeRange> _lines = [];

  _HeaderLines(String text) {
    for (final m in RegExp(r'^[ \t]*(?:package|import)\b[^\r\n]*', multiLine: true).allMatches(text)) {
      _lines.add((start: m.start, end: m.end));
    }
  }

  bool contains(int offset) => _lines.any((l) => offset >= l.start && offset < l.end);
}
