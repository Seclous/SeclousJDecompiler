import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';

/// What a Search Everywhere hit is (F7.1).
enum NameHitKind { classType, field, method, file, archive }

/// Tabs of Search Everywhere / Go to File.
enum NameSearchTab {
  all({NameHitKind.classType, NameHitKind.field, NameHitKind.method, NameHitKind.file, NameHitKind.archive}),
  classes({NameHitKind.classType}),
  members({NameHitKind.field, NameHitKind.method}),
  files({NameHitKind.file}),
  archives({NameHitKind.archive}),

  /// Full-text search in file contents (F7.2): decompiled sources, text files and the string constants of classes
  /// not decompiled yet. No name hits.
  text(<NameHitKind>{});

  final Set<NameHitKind> kinds;

  const NameSearchTab(this.kinds);
}

/// A query typed into Search Everywhere: the name pattern, an optional `:line` suffix, an owner pattern for
/// members (`Foo.bar`) and whether it matches paths (it contains a `/`).
final class NameQuery {
  final String raw;
  final String pattern;
  final int? line;

  /// `Foo.bar`: `Foo` (matched against the owner's simple name); the member pattern is `bar`.
  final String? ownerPattern;
  final String memberPattern;
  final bool inPath;

  const NameQuery._({
    required this.raw,
    required this.pattern,
    required this.line,
    required this.ownerPattern,
    required this.memberPattern,
    required this.inPath,
  });

  static final _lineSuffix = RegExp(r':(\d+)$');

  factory NameQuery.parse(String raw) {
    var pattern = raw.trim();
    int? line;
    if (_lineSuffix.firstMatch(pattern) case final m?) {
      line = int.tryParse(m.group(1)!);
      pattern = pattern.substring(0, m.start);
    }
    final dot = pattern.lastIndexOf('.');
    final member = dot > 0 && dot < pattern.length - 1 ? pattern.substring(dot + 1) : null;
    // `Foo.bar` / `Foo.BAR`: the part before the dot is a class (its last segment starts upper-case).
    final owner = dot > 0 ? pattern.substring(pattern.lastIndexOf('.', dot - 1) + 1, dot) : '';
    final isMember = member != null && !pattern.contains('/') && RegExp(r'^[*]*[A-Z]').hasMatch(owner);
    return NameQuery._(
      raw: raw,
      pattern: pattern,
      line: line,
      ownerPattern: isMember ? pattern.substring(0, dot) : null,
      memberPattern: isMember ? member : pattern,
      inPath: pattern.contains('/'),
    );
  }

  bool get isEmpty => pattern.replaceAll('*', '').isEmpty;
}

/// A hit of Search Everywhere.
final class NameHitEntity {
  final NameHitKind kind;

  /// What is shown in bold: simple class name (nested classes dotted), member name, file name, archive file name.
  final String name;

  /// Ranges of [name] that matched (highlighted).
  final List<(int, int)> ranges;

  /// Muted context: package, owner class, folder.
  final String detail;
  final String archiveSha256;
  final String archivePath;

  /// Entry of the file / class / member's class; `null` for archives.
  final String? entryName;

  /// For members: name and descriptor (opens the declaration).
  final String? memberName;
  final String? descriptor;
  final int score;

  const NameHitEntity({
    required this.kind,
    required this.name,
    required this.ranges,
    required this.detail,
    required this.archiveSha256,
    required this.archivePath,
    required this.score,
    this.entryName,
    this.memberName,
    this.descriptor,
  });

  bool get isClassFile => entryName?.toLowerCase().endsWith('.class') ?? false;
}

/// Where Find in Files looks (F7.2).
sealed class SearchScope {
  const SearchScope();
}

final class AllScope extends SearchScope {
  const AllScope();

  @override
  bool operator ==(Object other) => other is AllScope;

  @override
  int get hashCode => 0;
}

/// One archive ([path] for display), with the archives nested in it when [includeNested].
final class ArchiveScope extends SearchScope {
  final String sha256;
  final String path;
  final bool includeNested;

  const ArchiveScope({required this.sha256, required this.path, this.includeNested = true});

  @override
  bool operator ==(Object other) =>
      other is ArchiveScope && other.sha256 == sha256 && other.includeNested == includeNested;

  @override
  int get hashCode => Object.hash(sha256, includeNested);
}

/// One file of an archive.
final class FileScope extends SearchScope {
  final String sha256;
  final String archivePath;
  final String entryName;

  const FileScope({required this.sha256, required this.archivePath, required this.entryName});

  @override
  bool operator ==(Object other) => other is FileScope && other.sha256 == sha256 && other.entryName == entryName;

  @override
  int get hashCode => Object.hash(sha256, entryName);
}

/// What a searched file's text was.
enum SearchedTextKind {
  text,

  /// A class file not decompiled yet: its string constants and member names (F7.3).
  constants,
  source,
}

/// A file with matches.
final class TextFileHitEntity {
  final String archiveSha256;
  final String archivePath;
  final String entryName;
  final SearchedTextKind kind;
  final List<TextLineMatch> lines;

  /// The indexed document (its text for a preview); `null` for a file read directly.
  final int? docId;

  const TextFileHitEntity({
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
    required this.kind,
    required this.lines,
    this.docId,
  });

  int get matchCount => lines.fold(0, (sum, l) => sum + l.ranges.length);
}

/// Result (or, while running, partial result) of Find in Files.
final class TextSearchResultEntity {
  final List<TextFileHitEntity> files;
  final int matchCount;

  /// Stopped at the match limit.
  final bool truncated;

  /// Files searched so far / to search.
  final int searchedCount;
  final int candidateCount;

  /// Class files searched by their constants only (not decompiled).
  final int constantsOnlyCount;

  /// Archives in the scope, and how many of them are in the search index.
  final int archiveCount;
  final int indexedCount;

  /// [FileScope]: the file was read directly (its archive isn't indexed).
  final bool readDirectly;
  final bool done;

  const TextSearchResultEntity({
    required this.files,
    required this.matchCount,
    required this.truncated,
    required this.searchedCount,
    required this.candidateCount,
    required this.constantsOnlyCount,
    required this.archiveCount,
    required this.indexedCount,
    this.readDirectly = false,
    this.done = true,
  });

  int get unindexedCount => archiveCount - indexedCount;
}

/// A searchable document of the index, without text.
final class SearchDocEntity {
  final int id;
  final String archiveSha256;
  final String entryName;
  final SearchedTextKind kind;

  const SearchDocEntity({required this.id, required this.archiveSha256, required this.entryName, required this.kind});
}

/// A name of the index (candidate of Search Everywhere).
final class NameCandidateEntity {
  final NameHitKind kind;
  final String archiveSha256;
  final String name;

  /// Entry name of the file / class / member's class.
  final String path;

  /// Class: qualified name; member: descriptor.
  final String? detail;

  const NameCandidateEntity({
    required this.kind,
    required this.archiveSha256,
    required this.name,
    required this.path,
    this.detail,
  });
}

/// Coverage of a search scope by the index.
typedef SearchCoverage = ({int archiveCount, int indexedCount});

/// Filters of Search Everywhere (every tab): a [mask] over file names (members by their class file, archives by
/// their file name) and an [archive] to search in (`null` = every archive).
final class NameSearchFilter {
  final String mask;
  final ArchiveScope? archive;

  const NameSearchFilter({this.mask = '', this.archive});

  static const none = NameSearchFilter();

  bool get isEmpty => mask.trim().isEmpty && archive == null;

  NameSearchFilter copyWith({String? mask, ArchiveScope? Function()? archive}) =>
      NameSearchFilter(mask: mask ?? this.mask, archive: archive == null ? this.archive : archive());

  @override
  bool operator ==(Object other) =>
      other is NameSearchFilter && other.mask.trim() == mask.trim() && other.archive == archive;

  @override
  int get hashCode => Object.hash(mask.trim(), archive);
}
