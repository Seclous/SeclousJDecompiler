import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';

/// A drill-down step inside the Archives tab (UI guidelines §9). The tab shows the last route of its
/// stack, or the archives list when the stack is empty.
sealed class ArchivesRoute {
  /// SHA-256 of the archive the route shows.
  final String sha256;

  /// Display path of the location it was opened from (breadcrumb).
  final String path;

  const ArchivesRoute({required this.sha256, required this.path});

  /// File name of the archive (`core.jar`).
  String get archiveName => nameOf(path);

  /// File name of the innermost nesting level of a display path (`/` and `\` separators).
  static String nameOf(String path) {
    final innermost = path.split('!/').last;
    final segments = innermost.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
    return segments.isEmpty ? innermost : segments.last;
  }
}

/// Archive detail (`mockups/d2-archive-detail.html`).
final class ArchiveDetailRoute extends ArchivesRoute {
  const ArchiveDetailRoute({required super.sha256, required super.path});
}

/// A field or method of a class, by name and descriptor.
typedef MemberKey = ({String name, String descriptor, bool isMethod});

/// Class view of an archive (`mockups/d3-class-view.html`), with [entry] opened first — or the class entry
/// named [entryName], looked up once the archive's entries are read (links from other archives, F6) — and,
/// with [usagesOf], its *Usages* tab showing that member (member links in another archive's source, F5.3).
final class ClassViewRoute extends ArchivesRoute {
  final ArchiveEntryEntity? entry;
  final String? entryName;
  final MemberKey? usagesOf;

  const ClassViewRoute({required super.sha256, required super.path, this.entry, this.entryName, this.usagesOf});
}

/// Hex/text view of one entry (F3.3).
final class EntryRoute extends ArchivesRoute {
  final ArchiveEntryEntity entry;

  const EntryRoute({required super.sha256, required super.path, required this.entry});
}
