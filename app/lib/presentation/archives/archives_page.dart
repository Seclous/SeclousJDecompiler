import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archive_detail_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/archive_list_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/archives/class_view.dart';
import 'package:seclous_jdecompiler/presentation/archives/entry_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';

/// The Archives tab (`mockups/d1–d3`): the archives list, or the last drill-down step of [stack]
/// (archive detail, class view, entry view). The stack and the top view's [location] are owned by the
/// dashboard (navigation history: back / forward) so other tabs (overview "largest archives") can open an
/// archive here.
final class ArchivesPage extends ConsumerWidget {
  final List<ArchivesRoute> stack;
  final ValueChanged<List<ArchivesRoute>> onStackChanged;

  /// State of the top view to show (sub-tab, open classes); `null` = what its route says.
  final ArchivesViewLocation? location;

  /// Reports a new state of the top view: a navigation of its own when `navigation` is set.
  final void Function(ArchivesViewLocation location, {required bool navigation})? onLocationChanged;

  /// Opens Find in Files scoped to an archive (archive detail).
  final void Function(String sha256, String path)? onFindInArchive;

  const ArchivesPage({
    required this.stack,
    required this.onStackChanged,
    this.location,
    this.onLocationChanged,
    this.onFindInArchive,
    super.key,
  });

  /// Short label of a route for the back link (`core.jar`, `Foo.class`).
  static String labelOf(ArchivesRoute route) => switch (route) {
    EntryRoute(:final entry) => entry.baseName,
    ClassViewRoute(:final entry?) => entry.baseName,
    ClassViewRoute(:final entryName?) => entryName.substring(entryName.lastIndexOf('/') + 1),
    _ => route.archiveName,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void push(ArchivesRoute route) => onStackChanged([...stack, route]);
    void back() => onStackChanged(stack.sublist(0, stack.length - 1));
    void openArchive(String sha256, String path) => push(ArchiveDetailRoute(sha256: sha256, path: path));

    if (stack.isEmpty) {
      return ArchiveListView(onOpen: (item) => openArchive(item.sha256, item.path));
    }

    // Display path → SHA-256 of every archive location, for clickable breadcrumb segments.
    final items = ref.watch(archiveListProvider).value ?? const <ArchiveListItemEntity>[];
    final shaByPath = {for (final item in items) item.path: item.sha256};
    VoidCallback? openPrefix(String prefix) {
      final sha256 = shaByPath[prefix];
      if (sha256 == null) return null;
      return () {
        // Go back to that archive's detail if it is on the stack, otherwise open it.
        final index = stack.lastIndexWhere((r) => r is ArchiveDetailRoute && r.path == prefix);
        if (index >= 0) {
          onStackChanged(stack.sublist(0, index + 1));
        } else {
          openArchive(sha256, prefix);
        }
      };
    }

    final route = stack.last;
    final backLabel = stack.length > 1 ? labelOf(stack[stack.length - 2]) : context.l10n.dashboardTabArchives;
    return switch (route) {
      ArchiveDetailRoute() => ArchiveDetailView(
        key: ValueKey(route),
        route: route,
        backLabel: backLabel,
        onBack: back,
        onOpenPrefix: openPrefix,
        onOpenArchive: openArchive,
        onOpen: push,
        onFindInArchive: onFindInArchive == null ? null : () => onFindInArchive!(route.sha256, route.path),
        location: switch (location) {
          final ArchiveDetailLocation l => l,
          _ => null,
        },
        onLocationChanged: (l) => onLocationChanged?.call(l, navigation: false),
      ),
      ClassViewRoute() => ClassView(
        key: ValueKey(route),
        route: route,
        backLabel: backLabel,
        onBack: back,
        onOpenPrefix: openPrefix,
        // Classes of the same archive open as tabs inside the view itself.
        onOpenClass: (sha256, path, entryName) =>
            push(ClassViewRoute(sha256: sha256, path: path, entryName: entryName)),
        onOpenMemberUsages: (sha256, path, entryName, member) =>
            push(ClassViewRoute(sha256: sha256, path: path, entryName: entryName, usagesOf: member)),
        onOpenUsage: (sha256, path, entryName, target, {at}) =>
            push(ClassViewRoute(sha256: sha256, path: path, entryName: entryName, revealUsageOf: target, revealAt: at)),
        location: switch (location) {
          final ClassViewLocation l => l,
          _ => null,
        },
        onLocationChanged: onLocationChanged,
      ),
      EntryRoute() => EntryView(
        key: ValueKey(route),
        route: route,
        backLabel: backLabel,
        onBack: back,
        onOpenPrefix: openPrefix,
      ),
    };
  }
}
