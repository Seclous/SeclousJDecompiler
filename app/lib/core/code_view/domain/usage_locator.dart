import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/member_links.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';

/// A resolved type name of a source (`TypeLinks`) with the internal name of its class.
typedef TypeMatch = ({int start, int end, String className});

/// Finds where a decompiled source uses a "used by" target (F6.2), so the code view can reveal that line.
///
/// Resolved links come first: a member link whose candidates contain the member (literal owner, name,
/// descriptor), or a type link to the class. Without one (the index lacks the reference, the link was ambiguous
/// in another way), the first plausible name: `name(` / `::name` for methods, `.name` for fields, the simple
/// name for classes. `import` / `package` lines only count when nothing else matches.
abstract final class UsageLocator {
  static CodeRange? find(
    String text,
    JavaTokens tokens,
    XrefTarget target, {
    required List<MemberLink> memberLinks,
    required List<TypeMatch> typeLinks,
  }) {
    final header = _HeaderLines(text);
    CodeRange? first(Iterable<CodeRange> ranges) {
      CodeRange? inHeader;
      for (final r in ranges) {
        if (!header.contains(r.start)) return r;
        inHeader ??= r;
      }
      return inHeader;
    }

    final memberName = target.memberName;
    if (memberName == null) {
      final simple = target.className.substring(target.className.lastIndexOf(RegExp(r'[/$]')) + 1);
      return first([
            for (final l in typeLinks)
              if (l.className == target.className) (start: l.start, end: l.end),
          ]) ??
          first(tokens.identifiers.where((id) => text.substring(id.start, id.end) == simple));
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
    return first([
          for (final l in memberLinks)
            if (!l.declaration && l.targets.any(matches)) (start: l.start, end: l.end),
        ]) ??
        (isMethod
            ? first(calls)
            // `x.name` first; an inherited field may be used without a dot.
            : first(fields.where((id) => _previous(text, id.start) == '.')) ?? first(fields));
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
