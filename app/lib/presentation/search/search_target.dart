import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';

/// What a search popup asks the dashboard to open (F7).
sealed class SearchTarget {
  final String sha256;

  /// Display path of the archive.
  final String archivePath;

  const SearchTarget({required this.sha256, required this.archivePath});
}

/// An archive's detail.
final class OpenArchiveTarget extends SearchTarget {
  const OpenArchiveTarget({required super.sha256, required super.archivePath});
}

/// A file of an archive: a class in the class view (*Source* tab with [find] / at [declaration]), anything else in
/// the entry view.
final class OpenFileTarget extends SearchTarget {
  final String entryName;
  final CodeFind? find;
  final MemberKey? declaration;

  const OpenFileTarget({
    required super.sha256,
    required super.archivePath,
    required this.entryName,
    this.find,
    this.declaration,
  });

  bool get isClass => entryName.toLowerCase().endsWith('.class');
}

/// What opening [hit] shows; a [line] (`Foo:42`) opens a class / file there.
SearchTarget searchTargetOf(NameHitEntity hit, {int? line}) => switch (hit.kind) {
  NameHitKind.archive => OpenArchiveTarget(sha256: hit.archiveSha256, archivePath: hit.archivePath),
  NameHitKind.field || NameHitKind.method => OpenFileTarget(
    sha256: hit.archiveSha256,
    archivePath: hit.archivePath,
    entryName: hit.entryName!,
    declaration: (name: hit.memberName!, descriptor: hit.descriptor!, isMethod: hit.kind == NameHitKind.method),
  ),
  NameHitKind.classType || NameHitKind.file => OpenFileTarget(
    sha256: hit.archiveSha256,
    archivePath: hit.archivePath,
    entryName: hit.entryName!,
    find: line == null ? null : CodeFind(line: line),
  ),
};
