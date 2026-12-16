import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';

/// A node of an [EntryTree]: a folder (directory or package) or an entry.
final class EntryTreeNode {
  /// Unique within the tree (expansion state is keyed by it).
  final String key;
  final String label;

  /// The entry of a leaf; for a folder its directory entry, if the archive has one.
  final ArchiveEntryEntity? entry;
  final List<EntryTreeNode> children;
  final bool isFolder;

  /// Java release of a multi-release package group (`META-INF/versions/<N>/`).
  final int? release;

  EntryTreeNode({
    required this.key,
    required this.label,
    required this.isFolder,
    this.entry,
    this.children = const [],
    this.release,
  });

  /// Number of leaf entries below this node (computed once: a package tree shows it on every folder row).
  late final int leafCount = isFolder ? children.fold(0, (sum, c) => sum + c.leafCount) : 1;
}

/// A visible row of an [EntryTree].
final class EntryTreeRow {
  final EntryTreeNode node;
  final int depth;
  final bool expanded;

  const EntryTreeRow({required this.node, required this.depth, required this.expanded});
}

/// Archive entries as a tree with original names (F2.4): directories ([EntryTree.files]) or nested Java
/// packages ([EntryTree.classes]). Folders come first, then entries, each by name.
final class EntryTree {
  final List<EntryTreeNode> roots;

  const EntryTree(this.roots);

  /// Directory tree of all entries; directories implied by entry names get folder nodes too.
  factory EntryTree.files(Iterable<ArchiveEntryEntity> entries) {
    final root = _Folder('', '');
    for (final entry in entries) {
      final segments = entry.name.split('/').where((s) => s.isNotEmpty).toList();
      if (segments.isEmpty) {
        root.leaves.add(EntryTreeNode(key: 'e:${entry.index}', label: entry.name, isFolder: false, entry: entry));
        continue;
      }
      var folder = root;
      final folderCount = entry.isDirectory ? segments.length : segments.length - 1;
      for (var i = 0; i < folderCount; i++) {
        final key = 'd:${segments.take(i + 1).join('/')}/';
        folder = folder.folders.putIfAbsent(segments[i], () => _Folder(key, segments[i]));
      }
      if (entry.isDirectory) {
        folder.entry ??= entry;
      } else {
        folder.leaves.add(EntryTreeNode(key: 'e:${entry.index}', label: segments.last, isFolder: false, entry: entry));
      }
    }
    return EntryTree(root.build().children);
  }

  /// Node key of a package folder in [EntryTree.classes] (`p::com.acme`, `p:11:com.acme` for a release).
  static String packageKey(String packageName, {int? release}) => 'p:${release ?? ''}:$packageName';

  /// Class entries grouped by package: one folder per package (full dotted name), or with [nested] a package tree
  /// (`com` → `acme` → `billing`, labelled by their last segment) where each package folder holds its sub-packages,
  /// then its classes. Classes without a package form a *default package* folder first. Multi-release copies form
  /// their own groups / trees per release after the base classes.
  factory EntryTree.classes(Iterable<ArchiveEntryEntity> entries, {bool nested = false}) {
    if (!nested) return EntryTree._flatClasses(entries);
    final roots = <int?, _Package>{};
    for (final entry in entries.where((e) => e.isClass)) {
      final release = entry.release;
      var package = roots.putIfAbsent(release, () => _Package('', '', release));
      if (entry.packageName.isNotEmpty) {
        final segments = entry.packageName.split('.');
        for (var i = 0; i < segments.length; i++) {
          package = package.packages.putIfAbsent(
            segments[i],
            () => _Package(segments.take(i + 1).join('.'), segments[i], release),
          );
        }
      }
      package.classes.add(entry);
    }
    final releases = roots.keys.toList()..sort((a, b) => (a ?? 0).compareTo(b ?? 0));
    return EntryTree([
      for (final release in releases) ...[
        if (roots[release]!.classes.isNotEmpty) roots[release]!.folder(withPackages: false),
        ...roots[release]!.subPackages(),
      ],
    ]);
  }

  factory EntryTree._flatClasses(Iterable<ArchiveEntryEntity> entries) {
    final groups = <(int?, String), List<ArchiveEntryEntity>>{};
    for (final entry in entries.where((e) => e.isClass)) {
      groups.putIfAbsent((entry.release, entry.packageName), () => []).add(entry);
    }
    final keys = groups.keys.toList()
      ..sort((a, b) {
        if (a.$1 != b.$1) return (a.$1 ?? 0).compareTo(b.$1 ?? 0);
        return a.$2.compareTo(b.$2);
      });
    return EntryTree([
      for (final key in keys)
        EntryTreeNode(
          key: packageKey(key.$2, release: key.$1),
          label: key.$2,
          isFolder: true,
          release: key.$1,
          children: [
            for (final entry in groups[key]!..sort((a, b) => a.simpleClassName.compareTo(b.simpleClassName)))
              EntryTreeNode(key: 'e:${entry.index}', label: entry.simpleClassName, isFolder: false, entry: entry),
          ],
        ),
    ]);
  }

  int get leafCount => roots.fold(0, (sum, r) => sum + r.leafCount);

  /// Keys from a root down to the leaf of [entry] (its folders, then the leaf); `null` when it isn't in the tree.
  List<String>? pathOf(ArchiveEntryEntity entry) => _path((node) => !node.isFolder && node.entry == entry);

  /// Keys from a root down to the node with [key] (its folders, then the node); `null` when it isn't in the tree.
  List<String>? pathOfKey(String key) => _path((node) => node.key == key);

  List<String>? _path(bool Function(EntryTreeNode node) isTarget) {
    List<String>? visit(EntryTreeNode node) {
      if (isTarget(node)) return [node.key];
      for (final child in node.children) {
        if (visit(child) case final path?) return [node.key, ...path];
      }
      return null;
    }

    for (final root in roots) {
      if (visit(root) case final path?) return path;
    }
    return null;
  }

  /// Every folder key (expand all).
  Set<String> get folderKeys {
    final keys = <String>{};
    void visit(EntryTreeNode node) {
      if (!node.isFolder) return;
      keys.add(node.key);
      node.children.forEach(visit);
    }

    roots.forEach(visit);
    return keys;
  }

  /// Rows to show: children of folders in [expanded] (by key). With a [filter], only entries whose
  /// name contains it (case-insensitive) and their folders are shown, all expanded.
  List<EntryTreeRow> rows({Set<String> expanded = const {}, String filter = ''}) {
    final needle = filter.trim().toLowerCase();
    final rows = <EntryTreeRow>[];

    bool matches(EntryTreeNode node) {
      if (!node.isFolder) return node.entry!.name.toLowerCase().contains(needle);
      return node.children.any(matches);
    }

    void visit(EntryTreeNode node, int depth) {
      if (needle.isNotEmpty && !matches(node)) return;
      final open = node.isFolder && (needle.isNotEmpty || expanded.contains(node.key));
      rows.add(EntryTreeRow(node: node, depth: depth, expanded: open));
      if (open) {
        for (final child in node.children) {
          visit(child, depth + 1);
        }
      }
    }

    for (final root in roots) {
      visit(root, 0);
    }
    return rows;
  }
}

final class _Folder {
  final String key;
  final String label;
  ArchiveEntryEntity? entry;
  final folders = <String, _Folder>{};
  final leaves = <EntryTreeNode>[];

  _Folder(this.key, this.label);

  EntryTreeNode build() {
    int byLabel(EntryTreeNode a, EntryTreeNode b) {
      final c = a.label.toLowerCase().compareTo(b.label.toLowerCase());
      return c != 0 ? c : a.label.compareTo(b.label);
    }

    return EntryTreeNode(
      key: key,
      label: label,
      isFolder: true,
      entry: entry,
      children: [
        ...([for (final f in folders.values) f.build()]..sort(byLabel)),
        ...(leaves..sort(byLabel)),
      ],
    );
  }
}

/// A package while [EntryTree.classes] collects it.
final class _Package {
  /// Full dotted name (`com.acme`); `''` for the default package of a release.
  final String name;

  /// Last segment of [name].
  final String label;
  final int? release;
  final packages = <String, _Package>{};
  final classes = <ArchiveEntryEntity>[];

  _Package(this.name, this.label, this.release);

  /// Folder nodes of the sub-packages, by name.
  List<EntryTreeNode> subPackages() => [
    for (final p in packages.values.toList()..sort((a, b) => a.label.compareTo(b.label))) p.folder(),
  ];

  /// The folder node: sub-packages (unless [withPackages] is false), then the classes by simple name.
  EntryTreeNode folder({bool withPackages = true}) {
    classes.sort((a, b) => a.simpleClassName.compareTo(b.simpleClassName));
    return EntryTreeNode(
      key: EntryTree.packageKey(name, release: release),
      label: label,
      isFolder: true,
      release: release,
      children: [
        if (withPackages) ...subPackages(),
        for (final entry in classes)
          EntryTreeNode(key: 'e:${entry.index}', label: entry.simpleClassName, isFolder: false, entry: entry),
      ],
    );
  }
}
