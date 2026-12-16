import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/member_links.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/type_links.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/usage_locator.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';

/// The resolved type and member names of one decompiled source (F5.3), and where it uses a target (F6.2).
///
/// The *Source* tab and the use list of the *Usages* tab build it from the same inputs, so a use listed there is
/// exactly the range the source reveals.
final class SourceLinks {
  final String text;
  final JavaTokens tokens;
  final List<TypeLink<ClassDependencyEntity>> types;
  final List<MemberLink> members;

  /// Internal name of the class the source shows.
  final String topLevelClass;

  SourceLinks._(this.text, this.tokens, this.topLevelClass, this.types, this.members);

  /// [topLevelClass] is the internal name of the class the source shows, defined in archive [sha256];
  /// [classInfo] its class file (its members are declared here), `null` while unknown. [typeTargets] and
  /// [memberTargets] are what the index says the class and its nested classes reference.
  factory SourceLinks.resolve({
    required String text,
    JavaTokens? tokens,
    required String sha256,
    required String topLevelClass,
    required List<ClassDependencyEntity> typeTargets,
    required ClassInfoEntity? classInfo,
    required List<MemberReferenceEntity> memberTargets,
  }) {
    final t = tokens ?? JavaTokenizer.tokenize(text);
    return SourceLinks._(
      text,
      t,
      topLevelClass,
      TypeLinks.resolve(text, t.identifiers, typeTargets, (target) => target.className, topLevelClass: topLevelClass),
      MemberLinks.resolve(
        text,
        t,
        declared: declaredMembers(classInfo, sha256: sha256, topLevelClass: topLevelClass),
        referenced: memberTargets,
      ),
    );
  }

  /// The top-level class's own (non-synthetic) fields and methods as link targets in archive [sha256].
  static List<MemberReferenceEntity> declaredMembers(
    ClassInfoEntity? info, {
    required String sha256,
    required String topLevelClass,
  }) {
    if (info == null) return const [];
    MemberReferenceEntity of(MemberEntity m, XrefMemberKind kind) => MemberReferenceEntity(
      ownerClass: info.internalName,
      kind: kind,
      name: m.name,
      descriptor: m.descriptor,
      archiveSha256: sha256,
      archivePath: '', // the shown archive: opened as a tab, its path is not needed
      entryName: '$topLevelClass.class',
    );
    return [
      for (final f in info.fields)
        if (!f.isSynthetic) of(f, XrefMemberKind.field),
      for (final m in info.methods)
        if (!m.isSynthetic && !m.name.startsWith('<')) of(m, XrefMemberKind.method),
    ];
  }

  /// Where the top-level class declares member [name] / [descriptor]: a declaration link naming only it, else any
  /// naming it; a constructor (`<init>`) or the static initializer (`<clinit>`) by their syntax. `null` when the
  /// source doesn't declare it (implicit constructor, synthetic code) or the class file isn't known yet.
  CodeRange? declarationOf(String name, String descriptor) {
    if (name == '<init>') {
      final simple = topLevelClass.substring(topLevelClass.lastIndexOf('/') + 1);
      return MemberLinks.constructorDeclaration(text, tokens, simple, descriptor);
    }
    if (name == '<clinit>') return MemberLinks.staticInitializer(text, tokens);
    CodeRange? any;
    for (final l in members) {
      if (!l.declaration || !l.targets.any((t) => t.name == name && t.descriptor == descriptor)) continue;
      if (l.targets.length == 1) return (start: l.start, end: l.end);
      any ??= (start: l.start, end: l.end);
    }
    return any;
  }

  /// Every use of [target] in the source, in source order ([UsageLocator.findAll]).
  List<CodeRange> usesOf(XrefTarget target) => UsageLocator.findAll(
    text,
    tokens,
    target,
    memberLinks: members,
    typeLinks: [for (final l in types) (start: l.start, end: l.end, className: l.target.className)],
  );

  /// [usesOf] as [UsageSite]s (line number and line text).
  List<UsageSite> sitesOf(XrefTarget target) => UsageSite.all(text, usesOf(target));
}

/// One use of a target in a source: its [range], 1-based [line] and the text of that line (trimmed).
final class UsageSite {
  final CodeRange range;
  final int line;
  final String lineText;

  const UsageSite({required this.range, required this.line, required this.lineText});

  /// Sites of [ranges] (sorted) in [text].
  static List<UsageSite> all(String text, List<CodeRange> ranges) {
    final sites = <UsageSite>[];
    var line = 1;
    var lineStart = 0;
    var pos = 0;
    for (final range in ranges) {
      while (pos < range.start && pos < text.length) {
        final c = text.codeUnitAt(pos);
        if (c == 0x0A || (c == 0x0D && (pos + 1 >= text.length || text.codeUnitAt(pos + 1) != 0x0A))) {
          line++;
          lineStart = pos + 1;
        }
        pos++;
      }
      var lineEnd = text.indexOf(RegExp(r'[\r\n]'), range.start);
      if (lineEnd < 0) lineEnd = text.length;
      sites.add(UsageSite(range: range, line: line, lineText: text.substring(lineStart, lineEnd).trim()));
    }
    return sites;
  }

  @override
  bool operator ==(Object other) =>
      other is UsageSite && other.range == range && other.line == line && other.lineText == lineText;

  @override
  int get hashCode => Object.hash(range, line, lineText);
}
