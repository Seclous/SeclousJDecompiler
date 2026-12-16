import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_query.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';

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
/// With [revealUsageOf], its *Source* tab at the first use of that class or member (a *Usages* row of another
/// archive's class).
final class ClassViewRoute extends ArchivesRoute {
  final ArchiveEntryEntity? entry;
  final String? entryName;
  final MemberKey? usagesOf;
  final XrefTarget? revealUsageOf;

  /// With [revealUsageOf]: which of its uses to show (a use row of *Usages*); `null` = the first.
  final CodeRange? revealAt;

  /// A search hit (F7): the *Source* tab with the find bar open / at a line, or at the declaration of
  /// [declarationOf]. Transient: not part of the [ClassViewLocation].
  final CodeFind? find;
  final MemberKey? declarationOf;

  const ClassViewRoute({
    required super.sha256,
    required super.path,
    this.entry,
    this.entryName,
    this.usagesOf,
    this.revealUsageOf,
    this.revealAt,
    this.find,
    this.declarationOf,
  });
}

/// Hex/text view of one entry (F3.3).
final class EntryRoute extends ArchivesRoute {
  final ArchiveEntryEntity entry;

  /// A search hit (F7): the text view with the find bar open / at a line.
  final CodeFind? find;

  const EntryRoute({required super.sha256, required super.path, required this.entry, this.find});
}

/// State of the drill-down view on top of the stack that the navigation history restores (back / forward).
sealed class ArchivesViewLocation {
  const ArchivesViewLocation();
}

/// The archives list (empty stack): filter, facets, sort and the expanded locations of the nested
/// view (`null` = the roots, the default).
final class ArchiveListLocation extends ArchivesViewLocation {
  final ArchiveListQuery query;
  final ArchiveSortColumn sort;
  final bool ascending;
  final Set<int>? expanded;

  const ArchiveListLocation({
    this.query = const ArchiveListQuery(),
    this.sort = ArchiveSortColumn.name,
    this.ascending = true,
    this.expanded,
  });
}

/// Selected sub-tab of the archive detail and the package last opened in its *Classes* tree (`null` = none).
final class ArchiveDetailLocation extends ArchivesViewLocation {
  final int tab;
  final String? package;

  const ArchiveDetailLocation(this.tab, {this.package});

  @override
  bool operator ==(Object other) => other is ArchiveDetailLocation && other.tab == tab && other.package == package;

  @override
  int get hashCode => Object.hash(tab, package);
}

/// The entry view's mode: hex or text.
final class EntryLocation extends ArchivesViewLocation {
  final bool hex;

  const EntryLocation({required this.hex});

  @override
  bool operator ==(Object other) => other is EntryLocation && other.hex == hex;

  @override
  int get hashCode => hex.hashCode;
}

/// Sub-tabs of the class view.
enum ClassViewTab { outline, source, bytecode, usages, hex }

/// Open classes, the active one, its sub-tab and the member the *Usages* tab shows (`null` = the class). On the
/// *Source* / *Bytecode* tab, [sourceAt] is the range of that tab's text the user was at (the link they followed, the
/// declaration or line they jumped to); restoring the location scrolls back to it and flashes its line.
final class ClassViewLocation extends ArchivesViewLocation {
  final List<ArchiveEntryEntity> open;
  final ArchiveEntryEntity? active;
  final ClassViewTab tab;
  final MemberKey? usagesOf;
  final CodeRange? sourceAt;

  /// The target whose uses the *Source* tab steps through (a use was opened), `null` = none.
  final XrefTarget? usageTarget;

  const ClassViewLocation({
    required this.open,
    required this.active,
    required this.tab,
    this.usagesOf,
    this.sourceAt,
    this.usageTarget,
  });

  @override
  bool operator ==(Object other) =>
      other is ClassViewLocation &&
      other.active == active &&
      other.tab == tab &&
      other.usagesOf == usagesOf &&
      other.sourceAt == sourceAt &&
      other.usageTarget == usageTarget &&
      other.open.length == open.length &&
      Iterable<int>.generate(open.length).every((i) => other.open[i] == open[i]);

  @override
  int get hashCode => Object.hash(active, tab, usagesOf, sourceAt, usageTarget, Object.hashAll(open));
}
