import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';

/// A clickable type name in a source (F5.3): `[start, end)` names [target].
typedef TypeLink<T> = ({int start, int end, T target});

/// Finds the type names of a decompiled source that name one of [targets] (the classes the class references,
/// with the archive that defines them, from the xref index).
///
/// A name is resolved the way javac would for the code decompilers print, without guessing:
/// - qualified (`com.acme.Foo`, also in `import` lines), and nested through it (`com.acme.Outer.Inner`);
/// - a simple name or the head of a chain (`Foo`, `Outer.Inner`) through a single-type import, a
///   wildcard import, the source's own package, or as a nested class of the source's own top-level class.
/// Everything else (locals, fields, JDK classes without an archive, ambiguous names) stays plain.
abstract final class TypeLinks {
  static final _package = RegExp(r'^\s*package\s+([\w.$]+)\s*;', multiLine: true);
  static final _import = RegExp(r'^\s*import\s+(?!static\b)([\w.$]+?)(\.\*)?\s*;', multiLine: true);

  /// [nameOf] gives a target's internal class name (`com/acme/Outer$Inner`). [topLevelClass] is the internal
  /// name of the class the source shows (its nested classes resolve by their simple names).
  static List<TypeLink<T>> resolve<T>(
    String text,
    List<CodeRange> identifiers,
    Iterable<T> targets,
    String Function(T target) nameOf, {
    String? topLevelClass,
  }) {
    final byName = <String, T>{};
    for (final target in targets) {
      byName.putIfAbsent(nameOf(target).replaceAll('/', '.').replaceAll(r'$', '.'), () => target);
    }
    if (byName.isEmpty) return const [];

    final package = _package.firstMatch(text)?.group(1);
    final imports = <String, String>{};
    final wildcards = <String>[];
    for (final m in _import.allMatches(text)) {
      final name = m.group(1)!;
      if (m.group(2) != null) {
        wildcards.add(name);
      } else {
        imports.putIfAbsent(name.substring(name.lastIndexOf('.') + 1), () => name);
      }
    }
    final own = topLevelClass?.replaceAll('/', '.').replaceAll(r'$', '.');

    /// Qualified names a chain head may stand for, in Java's scoping order: itself (a qualified name),
    /// a nested class of the shown class, the single-type import (which shadows the rest), the own
    /// package, wildcard imports.
    List<String> headCandidates(String head) => [
      head,
      if (own != null) '$own.$head',
      if (imports[head] case final imported?)
        imported
      else ...[
        if (package != null) '$package.$head',
        for (final w in wildcards) '$w.$head',
      ],
    ];

    final links = <TypeLink<T>>[];
    var chain = <String>[];
    var previousEnd = -1;
    for (final id in identifiers) {
      final word = text.substring(id.start, id.end);
      final continues = previousEnd >= 0 && id.start == previousEnd + 1 && text.codeUnitAt(previousEnd) == 0x2E;
      chain = continues ? [...chain, word] : [word];
      previousEnd = id.end;

      final tail = chain.skip(1).join('.');
      for (final head in headCandidates(chain.first)) {
        final target = byName[tail.isEmpty ? head : '$head.$tail'];
        if (target != null) {
          links.add((start: id.start, end: id.end, target: target));
          break;
        }
      }
    }
    return links;
  }
}
