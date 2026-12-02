import 'package:seclous_jdecompiler/core/inspection/domain/archive_list_item_entity.dart';

/// Status facets of the archives list.
enum ArchiveStatusFilter { findings, duplicates, extracted, signed, multiRelease }

/// Sortable columns of the flat archives list.
enum ArchiveSortColumn { name, gav, classes, java, size, sha256, locations, findings }

/// Filter of the archives list (UI guidelines §9): free text plus facets. Values within a facet are
/// alternatives (OR), facets combine (AND); an empty facet doesn't filter.
final class ArchiveListQuery {
  /// Matched case-insensitively against path, GAV and SHA-256.
  final String text;
  final Set<String> kinds;

  /// Highest class-file major version of the archive; `null` stands for "no classes".
  final Set<int?> javaMajors;
  final Set<ArchiveStatusFilter> status;

  const ArchiveListQuery({this.text = '', this.kinds = const {}, this.javaMajors = const {}, this.status = const {}});

  bool get isEmpty => text.trim().isEmpty && kinds.isEmpty && javaMajors.isEmpty && status.isEmpty;

  bool matches(ArchiveListItemEntity item) {
    if (kinds.isNotEmpty && !kinds.contains(item.kind)) return false;
    if (javaMajors.isNotEmpty && !javaMajors.contains(item.maxClassMajor)) return false;
    for (final s in status) {
      final ok = switch (s) {
        ArchiveStatusFilter.findings => item.findingCount > 0,
        ArchiveStatusFilter.duplicates => item.isDuplicate,
        ArchiveStatusFilter.extracted => item.extracted,
        ArchiveStatusFilter.signed => item.signed,
        ArchiveStatusFilter.multiRelease => item.multiRelease,
      };
      if (!ok) return false;
    }
    final needle = text.trim().toLowerCase();
    if (needle.isEmpty) return true;
    return item.path.toLowerCase().contains(needle) ||
        item.sha256.startsWith(needle) ||
        (item.coordinates?.toString().toLowerCase().contains(needle) ?? false);
  }

  ArchiveListQuery copyWith({
    String? text,
    Set<String>? kinds,
    Set<int?>? javaMajors,
    Set<ArchiveStatusFilter>? status,
  }) => ArchiveListQuery(
    text: text ?? this.text,
    kinds: kinds ?? this.kinds,
    javaMajors: javaMajors ?? this.javaMajors,
    status: status ?? this.status,
  );
}

/// A visible row of the nested archives list.
final class ArchiveTreeRow {
  final ArchiveListItemEntity item;
  final int depth;
  final bool hasChildren;
  final bool expanded;

  const ArchiveTreeRow({required this.item, required this.depth, required this.hasChildren, required this.expanded});
}

/// Facet counts over unique archives.
final class ArchiveFacets {
  final Map<String, int> kinds;
  final Map<int?, int> javaMajors;
  final Map<ArchiveStatusFilter, int> status;

  const ArchiveFacets({required this.kinds, required this.javaMajors, required this.status});
}

/// Turns the archive locations of a workspace into the rows of the archives list.
abstract final class ArchiveListing {
  /// One row per unique archive (its first location), filtered by [query] and sorted.
  static List<ArchiveListItemEntity> flat(
    List<ArchiveListItemEntity> items,
    ArchiveListQuery query, {
    ArchiveSortColumn sort = ArchiveSortColumn.name,
    bool ascending = true,
  }) {
    final rows = unique(items).where(query.matches).toList();
    int compare(ArchiveListItemEntity a, ArchiveListItemEntity b) => switch (sort) {
      ArchiveSortColumn.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      ArchiveSortColumn.gav => _compareNullable(a.coordinates?.toString(), b.coordinates?.toString()),
      ArchiveSortColumn.classes => a.classCount.compareTo(b.classCount),
      ArchiveSortColumn.java => _compareNullable(a.maxClassMajor, b.maxClassMajor),
      ArchiveSortColumn.size => a.size.compareTo(b.size),
      ArchiveSortColumn.sha256 => a.sha256.compareTo(b.sha256),
      ArchiveSortColumn.locations => a.locationCount.compareTo(b.locationCount),
      ArchiveSortColumn.findings => a.findingCount.compareTo(b.findingCount),
    };
    rows.sort((a, b) {
      final c = compare(a, b);
      if (c != 0) return ascending ? c : -c;
      return a.path.compareTo(b.path);
    });
    return rows;
  }

  /// The nesting tree in scan order: roots, and the children of every location in [expanded]. With a
  /// non-empty [query], the matching locations and their ancestors are shown, all expanded.
  static List<ArchiveTreeRow> nested(
    List<ArchiveListItemEntity> items,
    ArchiveListQuery query, {
    Set<int> expanded = const {},
  }) {
    final children = <int?, List<ArchiveListItemEntity>>{};
    for (final item in items) {
      children.putIfAbsent(item.parentLocationId, () => []).add(item);
    }

    Set<int>? visible;
    if (!query.isEmpty) {
      final byId = {for (final item in items) item.locationId: item};
      visible = {};
      for (final item in items.where(query.matches)) {
        int? id = item.locationId;
        while (id != null && visible.add(id)) {
          id = byId[id]?.parentLocationId;
        }
      }
    }

    final rows = <ArchiveTreeRow>[];
    void visit(ArchiveListItemEntity item, int depth) {
      if (visible != null && !visible.contains(item.locationId)) return;
      final kids = children[item.locationId] ?? const [];
      final open = kids.isNotEmpty && (visible != null || expanded.contains(item.locationId));
      rows.add(ArchiveTreeRow(item: item, depth: depth, hasChildren: kids.isNotEmpty, expanded: open));
      if (open) {
        for (final child in kids) {
          visit(child, depth + 1);
        }
      }
    }

    for (final root in children[null] ?? const <ArchiveListItemEntity>[]) {
      visit(root, 0);
    }
    return rows;
  }

  /// First location of every unique archive, in scan order.
  static List<ArchiveListItemEntity> unique(List<ArchiveListItemEntity> items) {
    final seen = <String>{};
    return [
      for (final item in items)
        if (seen.add(item.sha256)) item,
    ];
  }

  /// Location ids that have children (for "expand all").
  static Set<int> parents(List<ArchiveListItemEntity> items) => {for (final item in items) ?item.parentLocationId};

  static ArchiveFacets facets(List<ArchiveListItemEntity> items) {
    final kinds = <String, int>{};
    final majors = <int?, int>{};
    final status = {for (final s in ArchiveStatusFilter.values) s: 0};
    for (final item in unique(items)) {
      kinds[item.kind] = (kinds[item.kind] ?? 0) + 1;
      majors[item.maxClassMajor] = (majors[item.maxClassMajor] ?? 0) + 1;
      for (final s in ArchiveStatusFilter.values) {
        if (ArchiveListQuery(status: {s}).matches(item)) status[s] = status[s]! + 1;
      }
    }
    return ArchiveFacets(kinds: kinds, javaMajors: majors, status: status);
  }

  /// `null` sorts first.
  static int _compareNullable(Comparable<dynamic>? a, Comparable<dynamic>? b) {
    if (a == null) return b == null ? 0 : -1;
    if (b == null) return 1;
    return a.compareTo(b);
  }
}
