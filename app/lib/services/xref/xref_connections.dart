import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_database.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/xref/xref_in.dart';

/// Connection types of a hop (F12), bits. The class-reference bits equal [RefFlagsIn] (`xref_refs.flags`).
abstract final class ConnectionLinkIn {
  static const inheritance = RefFlagsIn.inheritance;
  static const annotation = RefFlagsIn.annotation;
  static const typeUse = RefFlagsIn.typeUse;
  static const generic = RefFlagsIn.generic;
  static const reflection = RefFlagsIn.reflection;
  static const field = 32;
  static const method = 64;
  static const configuration = 128;
  static const dispatch = 256;

  /// The bits stored in `xref_refs.flags`.
  static const classFlags = inheritance | annotation | typeUse | generic | reflection;
  static const all = classFlags | field | method | configuration | dispatch;
}

/// The class references around two classes that every chain of references between them (F12) is made of.
///
/// Nodes are `xref_classes` ids of **outer** classes: a nested class (`A$B`, `A$1`) counts as the class whose name
/// is its shortest `$`-prefix in the same archive, if that class exists. [edges] maps a node to the nodes it
/// links to, with the [ConnectionLinkIn] bits of each link; it contains at least every edge of every chain of at
/// most `maxHops` hops from [fromId] to [toId] that uses only the requested types.
final class ConnectionEdgesIn {
  final int fromId;
  final int toId;
  final Map<int, Map<int, int>> edges;

  /// Supertypes (outer-class node ids) met by the search that got no dispatch hops: more than
  /// [XrefConnections.dispatchLimit] direct subtypes.
  final Set<int> skippedDispatch;

  const ConnectionEdgesIn({
    required this.fromId,
    required this.toId,
    required this.edges,
    this.skippedDispatch = const {},
  });
}

/// The shortest-chain trees around two classes that their meeting points (F12.9) are read from.
///
/// Each tree maps a class to its neighbour one hop closer to the tree's root and the [ConnectionLinkIn] bits of that
/// hop. Users trees hold the classes that reach the root within `maxHops` (the neighbour is the class they link to);
/// dependency trees the classes the root reaches (the neighbour is the class linking to them). A tree never contains
/// the other class or a blocked one, so no chain runs through them.
final class MeetingTreesIn {
  final int fromId;
  final int toId;
  final Map<int, (int, int)> usersOfFrom;
  final Map<int, (int, int)> usersOfTo;
  final Map<int, (int, int)> dependenciesOfFrom;
  final Map<int, (int, int)> dependenciesOfTo;

  /// Supertypes met by the search that got no dispatch hops.
  final Set<int> skippedDispatch;

  /// The search stopped early (cancelled).
  final bool cancelled;

  const MeetingTreesIn({
    required this.fromId,
    required this.toId,
    this.usersOfFrom = const {},
    this.usersOfTo = const {},
    this.dependenciesOfFrom = const {},
    this.dependenciesOfTo = const {},
    this.skippedDispatch = const {},
    this.cancelled = false,
  });
}

/// Where a configuration file makes a hop (F12.6).
final class ConfigLinkSiteIn {
  final String archiveSha256;
  final String archivePath;
  final String entryName;
  final int line;

  const ConfigLinkSiteIn({
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
    required this.line,
  });
}

/// A link of a chain: an outer class of an archive.
final class ConnectionNodeIn {
  final int id;
  final String archiveSha256;
  final String archivePath;
  final String entryName;

  /// Internal name (`com/acme/Foo`).
  final String className;

  const ConnectionNodeIn({
    required this.id,
    required this.archiveSha256,
    required this.archivePath,
    required this.entryName,
    required this.className,
  });
}

/// Collects the class references between two classes from the cross-reference index (F12).
///
/// A two-sided breadth-first search: forward from the start class over the classes it references, backward from the
/// target over the classes referencing it, one level per SQL round, the smaller frontier first, `maxHops` levels in
/// total. Every chain of at most `maxHops` hops then consists of edges found by one of the sides (a link closer to
/// the start than the forward radius was expanded forward, the others backward), so the caller only has to list the
/// paths in the returned edges.
///
/// A reference to a class name means the class of the referencing class's own archive if that archive defines it, else
/// every class of that name in any archive (as the class view's *Usages* match by name). Classes of `.jmod` archives
/// (the JDK) are never links. Only archives of the current inventory count.
final class XrefConnections {
  final WorkspaceStoreService? _workspaces;
  final WorkspaceDatabase? _database;

  /// A supertype with more direct subtypes than this gets no dispatch hops (F12.5).
  static const dispatchLimit = 200;

  const XrefConnections(WorkspaceStoreService this._workspaces) : _database = null;

  /// On a database opened directly (diagnostics, tests).
  const XrefConnections.forDatabase(WorkspaceDatabase this._database) : _workspaces = null;

  WorkspaceDatabase _open() => _database ?? _workspaces?.database ?? (throw StateError('No workspace is open'));

  /// The references around the classes [fromEntry] of archive [fromSha256] and [toEntry] of [toSha256] (each mapped
  /// to its outer class), over the connection types [types] ([ConnectionLinkIn] bits); `null` when one of them isn't
  /// indexed. Returns early with what it has when [isCancelled] says so (checked between levels).
  Future<ConnectionEdgesIn?> collect({
    required String fromSha256,
    required String fromEntry,
    required String toSha256,
    required String toEntry,
    required int maxHops,
    int types = ConnectionLinkIn.all,
    bool Function()? isCancelled,
  }) async {
    final database = _open();
    final search = _Search(database, types);
    final fromClass = await search.classId(fromSha256, fromEntry);
    final toClass = await search.classId(toSha256, toEntry);
    if (fromClass == null || toClass == null) return null;
    final reps = await search.outerOf({fromClass, toClass});
    final from = reps[fromClass]!;
    final to = reps[toClass]!;

    final edges = <int, Map<int, int>>{};
    void add(int source, int target, int bits) {
      final targets = edges.putIfAbsent(source, () => {});
      targets[target] = (targets[target] ?? 0) | bits;
    }

    if (from == to) return ConnectionEdgesIn(fromId: from, toId: to, edges: edges);

    final seenForward = {from};
    final seenBackward = {to};
    var forward = {from};
    var backward = {to};
    for (var level = 0; level < maxHops; level++) {
      // Once one side has nothing left to expand, it has seen everything reachable: every edge is known.
      if (forward.isEmpty || backward.isEmpty || (isCancelled?.call() ?? false)) break;
      if (forward.length <= backward.length) {
        final next = <int>{};
        for (final (source, target, bits) in await search.referenced(forward)) {
          add(source, target, bits);
          if (seenForward.add(target)) next.add(target);
        }
        forward = next;
      } else {
        final next = <int>{};
        for (final (source, target, bits) in await search.referencing(backward)) {
          add(source, target, bits);
          if (seenBackward.add(source)) next.add(source);
        }
        backward = next;
      }
    }
    return ConnectionEdgesIn(fromId: from, toId: to, edges: edges, skippedDispatch: search.skippedDispatch);
  }

  /// The trees of the meeting points (F12.9) of the classes [fromEntry] of archive [fromSha256] and [toEntry] of
  /// [toSha256] (each mapped to its outer class): breadth-first `maxHops` levels backward (users) and forward
  /// (dependencies) from each, over the connection types [types]. The classes [blocked] (archive SHA-256, entry; red
  /// flags, mapped to their outer classes) are never part of a tree; when one of the two classes is blocked, the
  /// trees are empty. `null` when one of them isn't indexed. Stops early when [isCancelled] says so.
  Future<MeetingTreesIn?> collectMeetings({
    required String fromSha256,
    required String fromEntry,
    required String toSha256,
    required String toEntry,
    required int maxHops,
    int types = ConnectionLinkIn.all,
    List<(String, String)> blocked = const [],
    bool Function()? isCancelled,
  }) async {
    final search = _Search(_open(), types);
    final fromClass = await search.classId(fromSha256, fromEntry);
    final toClass = await search.classId(toSha256, toEntry);
    if (fromClass == null || toClass == null) return null;
    final blockedClasses = {for (final (sha256, entry) in blocked) ?await search.classId(sha256, entry)};
    final reps = await search.outerOf({fromClass, toClass, ...blockedClasses});
    final from = reps[fromClass]!;
    final to = reps[toClass]!;
    final stop = {for (final c in blockedClasses) reps[c]!};
    if (from == to || stop.contains(from) || stop.contains(to)) return MeetingTreesIn(fromId: from, toId: to);

    var cancelled = false;
    Future<Map<int, (int, int)>> tree(int root, int other, {required bool forward}) async {
      final tree = <int, (int, int)>{};
      final seen = {root, other, ...stop};
      var frontier = {root};
      for (var level = 0; level < maxHops && frontier.isNotEmpty; level++) {
        if (isCancelled?.call() ?? false) {
          cancelled = true;
          break;
        }
        final edges = forward ? await search.referenced(frontier) : await search.referencing(frontier);
        // (new class, neighbour closer to the root, bits); the smallest neighbour wins, so the trees are stable.
        final found = [
          for (final (source, target, bits) in edges) forward ? (target, source, bits) : (source, target, bits),
        ]..sort((a, b) => a.$2 - b.$2);
        final next = <int>{};
        for (final (node, toward, bits) in found) {
          if (seen.add(node)) {
            tree[node] = (toward, bits);
            next.add(node);
          }
        }
        frontier = next;
      }
      return tree;
    }

    return MeetingTreesIn(
      fromId: from,
      toId: to,
      usersOfFrom: await tree(from, to, forward: false),
      usersOfTo: await tree(to, from, forward: false),
      dependenciesOfFrom: await tree(from, to, forward: true),
      dependenciesOfTo: await tree(to, from, forward: true),
      skippedDispatch: search.skippedDispatch,
      cancelled: cancelled,
    );
  }

  /// Configuration-file lines that link the class [fromEntry] of archive [fromSha256] (or one of its nested classes)
  /// to the class [toEntry] of [toSha256] (or one of its nested classes), by file and line.
  Future<List<ConfigLinkSiteIn>> configLinkSites({
    required String fromSha256,
    required String fromEntry,
    required String toSha256,
    required String toEntry,
  }) async {
    final database = _open();
    final search = _Search(database, ConnectionLinkIn.configuration);
    final fromClass = await search.classId(fromSha256, fromEntry);
    final toClass = await search.classId(toSha256, toEntry);
    if (fromClass == null || toClass == null) return const [];
    final groups = await search.outerOf({fromClass, toClass});
    final links = await search.configLinks({groups[fromClass]!}, forward: true);
    final target = groups[toClass]!;
    final outer = await search.outerOf({for (final l in links) l.target});
    final sites = {
      for (final l in links)
        if (outer[l.target] == target) (l.archive, l.entry, l.line),
    }.toList()..sort((a, b) => a.$2 == b.$2 ? a.$3 - b.$3 : a.$2.compareTo(b.$2));
    final paths = <String, String?>{};
    for (final (archive, _, _) in sites) {
      paths[archive] ??= await search.archivePath(archive);
    }
    return [
      for (final (archive, entry, line) in sites)
        if (paths[archive] case final path?)
          ConfigLinkSiteIn(archiveSha256: archive, archivePath: path, entryName: entry, line: line),
    ];
  }

  /// `true` if the class [entryName] of archive [sha256] is in the index.
  Future<bool> isIndexed(String sha256, String entryName) async =>
      await _Search(_open(), 0).classId(sha256, entryName) != null;

  /// Archive, path and name of the classes [ids] (unknown ids are left out).
  Future<List<ConnectionNodeIn>> nodes(Iterable<int> ids) async {
    final database = _open();
    final rows = await database
        .customSelect(
          '''
          SELECT c.id, c.archive_sha256, c.entry_name, n.name AS class_name,
            (SELECT pl.path FROM archive_locations pl JOIN archives pa ON pa.id = pl.archive_id
             WHERE pa.sha256 = c.archive_sha256 ORDER BY pl.depth, pl.id LIMIT 1) AS archive_path
          FROM json_each(?) j
          JOIN xref_classes c ON c.id = j.value
          JOIN xref_names n ON n.id = c.name_id
        ''',
          variables: [Variable.withString(jsonEncode(ids.toList()))],
        )
        .get();
    return [
      for (final row in rows)
        if (row.readNullable<String>('archive_path') case final path?)
          ConnectionNodeIn(
            id: row.read<int>('id'),
            archiveSha256: row.read<String>('archive_sha256'),
            archivePath: path,
            entryName: row.read<String>('entry_name'),
            className: row.read<String>('class_name'),
          ),
    ];
  }
}

/// One search's queries, with the outer-class mapping cached.
final class _Search {
  final WorkspaceDatabase database;

  /// The connection types to follow ([ConnectionLinkIn] bits).
  final int types;
  final _outer = <int, int>{};

  /// Subtype classes of each supertype class already looked up (dispatch).
  final _subtypes = <int, List<int>>{};

  /// Outer classes of supertypes with too many subtypes (no dispatch hops).
  final skippedDispatch = <int>{};

  _Search(this.database, this.types);

  static const _inInventory = 'IN (SELECT sha256 FROM archives)';

  /// Classes of the group (outer class `g` and its nested classes) as `c`: same archive, entry `g` or `<g>$…`.
  static const _members =
      'JOIN xref_classes c ON c.archive_sha256 = g.archive_sha256 AND (c.id = g.id OR ('
      "c.entry_name >= substr(g.entry_name, 1, length(g.entry_name) - 6) || '\$' AND "
      "c.entry_name < substr(g.entry_name, 1, length(g.entry_name) - 6) || '%'))";

  bool _has(int bit) => types & bit != 0;

  /// SQL condition on `xref_refs r` for the requested reference types, or `null` if none of them is a reference.
  String? get _refCondition {
    final classFlags = types & ConnectionLinkIn.classFlags;
    final conditions = [
      if (_has(ConnectionLinkIn.field)) 'r.kind = ${RefKindIn.field}',
      if (_has(ConnectionLinkIn.method)) 'r.kind = ${RefKindIn.method}',
      if (classFlags != 0)
        '(r.kind IN (${RefKindIn.type}, ${RefKindIn.implicitType}) AND (r.flags & $classFlags) <> 0)',
    ];
    return conditions.isEmpty ? null : '(${conditions.join(' OR ')})';
  }

  /// The [ConnectionLinkIn] bits of a reference row of [kind] with [flags], limited to the requested types.
  int _bits(int kind, int flags) => switch (kind) {
    RefKindIn.field => ConnectionLinkIn.field,
    RefKindIn.method => ConnectionLinkIn.method,
    _ => flags & types & ConnectionLinkIn.classFlags,
  };

  Future<String?> archivePath(String sha256) async {
    final row = await database
        .customSelect(
          'SELECT pl.path FROM archive_locations pl JOIN archives pa ON pa.id = pl.archive_id '
          'WHERE pa.sha256 = ? ORDER BY pl.depth, pl.id LIMIT 1',
          variables: [Variable.withString(sha256)],
        )
        .getSingleOrNull();
    return row?.read<String>('path');
  }

  Future<int?> classId(String sha256, String entryName) async {
    final row = await database
        .customSelect(
          'SELECT id FROM xref_classes WHERE archive_sha256 = ? AND entry_name = ? AND archive_sha256 $_inInventory',
          variables: [Variable.withString(sha256), Variable.withString(entryName)],
        )
        .getSingleOrNull();
    return row?.read<int>('id');
  }

  /// Outer class of each of [ids]: the shortest existing `$`-prefix of its simple name in its archive, else itself.
  Future<Map<int, int>> outerOf(Set<int> ids) async {
    final missing = ids.where((id) => !_outer.containsKey(id)).toList();
    if (missing.isNotEmpty) {
      final rows = await database
          .customSelect(
            'SELECT c.id, c.archive_sha256, c.entry_name FROM json_each(?) j JOIN xref_classes c ON c.id = j.value',
            variables: [Variable.withString(jsonEncode(missing))],
          )
          .get();
      final candidates = <int, List<String>>{};
      final lookups = <List<String>>[];
      for (final row in rows) {
        final id = row.read<int>('id');
        final sha256 = row.read<String>('archive_sha256');
        final entry = row.read<String>('entry_name');
        final prefixes = _outerCandidates(entry);
        if (prefixes.isEmpty) {
          _outer[id] = id;
        } else {
          candidates[id] = prefixes;
          for (final prefix in prefixes) {
            lookups.add([sha256, prefix]);
          }
        }
        _outer.putIfAbsent(id, () => id);
      }
      if (lookups.isNotEmpty) {
        final found = await database
            .customSelect(
              '''
              SELECT c.id, c.archive_sha256, c.entry_name FROM json_each(?) j
              JOIN xref_classes c ON c.archive_sha256 = json_extract(j.value, '\$[0]')
                AND c.entry_name = json_extract(j.value, '\$[1]')
            ''',
              variables: [Variable.withString(jsonEncode(lookups))],
            )
            .get();
        final byKey = {
          for (final row in found) '${row.read<String>('archive_sha256')}/${row.read<String>('entry_name')}': row,
        };
        for (final row in rows) {
          final id = row.read<int>('id');
          final sha256 = row.read<String>('archive_sha256');
          for (final prefix in candidates[id] ?? const <String>[]) {
            if (byKey['$sha256/$prefix'] case final outer?) {
              _outer[id] = outer.read<int>('id');
              break;
            }
          }
        }
      }
    }
    return {for (final id in ids) id: _outer[id] ?? id};
  }

  /// Entries of the possible outer classes of [entry], shortest first: `a/A$B$1.class` → `a/A.class`, `a/A$B.class`.
  static List<String> _outerCandidates(String entry) {
    final slash = entry.lastIndexOf('/');
    final simple = entry.substring(slash + 1);
    final result = <String>[];
    for (var i = simple.indexOf(r'$'); i > 0; i = simple.indexOf(r'$', i + 1)) {
      result.add('${entry.substring(0, slash + 1)}${simple.substring(0, i)}.class');
    }
    return result;
  }

  /// Defining classes (id, archive) of each class name id, lowest id first; classes of `.jmod` archives (the JDK)
  /// are left out.
  Future<Map<int, List<(int, String)>>> _definitions(Set<int> nameIds) async {
    final result = <int, List<(int, String)>>{};
    if (nameIds.isEmpty) return result;
    final rows = await database
        .customSelect(
          '''
          SELECT c.name_id, c.id, c.archive_sha256 FROM json_each(?) j
          JOIN xref_classes c ON c.name_id = j.value
          WHERE c.archive_sha256 IN (SELECT sha256 FROM archives WHERE kind <> 'jmod')
          ORDER BY c.id
        ''',
          variables: [Variable.withString(jsonEncode(nameIds.toList()))],
        )
        .get();
    for (final row in rows) {
      result.putIfAbsent(row.read<int>('name_id'), () => []).add((
        row.read<int>('id'),
        row.read<String>('archive_sha256'),
      ));
    }
    return result;
  }

  /// The classes a reference from archive [sha256] to a name with [definitions] means: the one of [sha256] if it
  /// defines the name, else every definition.
  static Iterable<int> _resolve(List<(int, String)>? definitions, String sha256) {
    if (definitions == null) return const [];
    for (final (id, archive) in definitions) {
      if (archive == sha256) return [id];
    }
    return definitions.map((d) => d.$1);
  }

  /// Edges (group, linked group, bits) leaving the groups [frontier].
  Future<List<(int, int, int)>> referenced(Set<int> frontier) async {
    final candidates = <(int, int, int)>[]; // (source group, target class, bits)
    if (_refCondition case final condition?) {
      final rows = await database
          .customSelect(
            '''
            SELECT DISTINCT g.id AS source, g.archive_sha256 AS sha256, r.owner_id, r.kind, r.flags
            FROM json_each(?) f
            JOIN xref_classes g ON g.id = f.value
            $_members
            JOIN xref_refs r ON r.class_id = c.id
            WHERE $condition
          ''',
            variables: [Variable.withString(jsonEncode(frontier.toList()))],
          )
          .get();
      final definitions = await _definitions({for (final row in rows) row.read<int>('owner_id')});
      for (final row in rows) {
        final bits = _bits(row.read<int>('kind'), row.read<int>('flags'));
        for (final target in _resolve(definitions[row.read<int>('owner_id')], row.read<String>('sha256'))) {
          candidates.add((row.read<int>('source'), target, bits));
        }
      }
    }
    if (_has(ConnectionLinkIn.configuration)) {
      for (final link in await configLinks(frontier, forward: true)) {
        candidates.add((link.group, link.target, ConnectionLinkIn.configuration));
      }
    }
    if (_has(ConnectionLinkIn.dispatch)) {
      final members = await _groupMembers(frontier);
      final subtypes = await _subtypesOf(members.keys.toSet());
      for (final MapEntry(key: member, value: subs) in subtypes.entries) {
        if (subs.length > XrefConnections.dispatchLimit) {
          skippedDispatch.add(members[member]!);
          continue;
        }
        for (final sub in subs) {
          candidates.add((members[member]!, sub, ConnectionLinkIn.dispatch));
        }
      }
    }
    final outer = await outerOf({for (final (_, t, _) in candidates) t});
    return _merge([for (final (source, target, bits) in candidates) (source, outer[target]!, bits)]);
  }

  /// Edges (linking group, group, bits) arriving at the groups [frontier].
  Future<List<(int, int, int)>> referencing(Set<int> frontier) async {
    final candidates = <(int, int, int)>[]; // (source class, target class, bits)
    if (_refCondition case final condition?) {
      final names = await database
          .customSelect(
            '''
            SELECT DISTINCT c.name_id FROM json_each(?) f
            JOIN xref_classes g ON g.id = f.value
            $_members
          ''',
            variables: [Variable.withString(jsonEncode(frontier.toList()))],
          )
          .get();
      final nameIds = {for (final row in names) row.read<int>('name_id')};
      if (nameIds.isNotEmpty) {
        final rows = await database
            .customSelect(
              '''
              SELECT DISTINCT r.owner_id, r.kind, r.flags, c.id, c.archive_sha256 FROM json_each(?) j
              JOIN xref_refs r ON r.owner_id = j.value
              JOIN xref_classes c ON c.id = r.class_id
              WHERE c.archive_sha256 $_inInventory AND $condition
            ''',
              variables: [Variable.withString(jsonEncode(nameIds.toList()))],
            )
            .get();
        final definitions = await _definitions(nameIds);
        for (final row in rows) {
          final bits = _bits(row.read<int>('kind'), row.read<int>('flags'));
          for (final target in _resolve(definitions[row.read<int>('owner_id')], row.read<String>('archive_sha256'))) {
            candidates.add((row.read<int>('id'), target, bits));
          }
        }
      }
    }
    if (_has(ConnectionLinkIn.configuration)) {
      for (final link in await configLinks(frontier, forward: false)) {
        candidates.add((link.source, link.group, ConnectionLinkIn.configuration));
      }
    }
    if (_has(ConnectionLinkIn.dispatch)) {
      // Supertypes of the frontier's classes, then their subtypes (for the limit, and to check the resolution).
      final members = await _groupMembers(frontier);
      final supers = await _supertypesOf(members.keys.toSet());
      final subtypes = await _subtypesOf(supers);
      final superGroups = await outerOf(supers);
      for (final MapEntry(key: superClass, value: subs) in subtypes.entries) {
        if (subs.length > XrefConnections.dispatchLimit) {
          skippedDispatch.add(superGroups[superClass]!);
          continue;
        }
        for (final sub in subs) {
          if (members.containsKey(sub)) candidates.add((superClass, sub, ConnectionLinkIn.dispatch));
        }
      }
    }
    final outer = await outerOf({
      for (final (s, t, _) in candidates) ...[s, t],
    });
    return _merge([
      for (final (source, target, bits) in candidates)
        if (frontier.contains(outer[target]!)) (outer[source]!, outer[target]!, bits),
    ]);
  }

  /// [edges] without self-loops, the bits of duplicates combined.
  static List<(int, int, int)> _merge(List<(int, int, int)> edges) {
    final merged = <(int, int), int>{};
    for (final (source, target, bits) in edges) {
      if (source == target || bits == 0) continue;
      merged[(source, target)] = (merged[(source, target)] ?? 0) | bits;
    }
    return [for (final MapEntry(key: (s, t), value: bits) in merged.entries) (s, t, bits)];
  }

  /// The classes of the groups [groups] (outer class + nested classes) → their group.
  Future<Map<int, int>> _groupMembers(Set<int> groups) async {
    final rows = await database
        .customSelect(
          'SELECT g.id AS grp, c.id FROM json_each(?) f JOIN xref_classes g ON g.id = f.value $_members',
          variables: [Variable.withString(jsonEncode(groups.toList()))],
        )
        .get();
    return {for (final row in rows) row.read<int>('id'): row.read<int>('grp')};
  }

  /// The supertype classes (`extends` / `implements`, resolved from the subclass's archive) of [classes].
  Future<Set<int>> _supertypesOf(Set<int> classes) async {
    if (classes.isEmpty) return const {};
    final rows = await database
        .customSelect(
          '''
          SELECT DISTINCT r.owner_id, c.archive_sha256 FROM json_each(?) j
          JOIN xref_classes c ON c.id = j.value
          JOIN xref_refs r ON r.class_id = c.id
          WHERE r.kind = ${RefKindIn.type} AND (r.flags & ${RefFlagsIn.inheritance}) <> 0
        ''',
          variables: [Variable.withString(jsonEncode(classes.toList()))],
        )
        .get();
    final definitions = await _definitions({for (final row in rows) row.read<int>('owner_id')});
    return {
      for (final row in rows) ..._resolve(definitions[row.read<int>('owner_id')], row.read<String>('archive_sha256')),
    };
  }

  /// The direct subtype classes of each of [supertypes]: classes whose `extends` / `implements` resolves to it.
  Future<Map<int, List<int>>> _subtypesOf(Set<int> supertypes) async {
    final missing = supertypes.where((id) => !_subtypes.containsKey(id)).toList();
    if (missing.isNotEmpty) {
      final rows = await database
          .customSelect(
            '''
            SELECT s.id AS super, s.name_id, sub.id AS sub, sub.archive_sha256
            FROM json_each(?) j
            JOIN xref_classes s ON s.id = j.value
            JOIN xref_refs r ON r.owner_id = s.name_id AND r.kind = ${RefKindIn.type}
              AND (r.flags & ${RefFlagsIn.inheritance}) <> 0
            JOIN xref_classes sub ON sub.id = r.class_id
            WHERE sub.archive_sha256 $_inInventory
          ''',
            variables: [Variable.withString(jsonEncode(missing))],
          )
          .get();
      final definitions = await _definitions({for (final row in rows) row.read<int>('name_id')});
      for (final id in missing) {
        _subtypes[id] = [];
      }
      for (final row in rows) {
        final superClass = row.read<int>('super');
        if (_resolve(definitions[row.read<int>('name_id')], row.read<String>('archive_sha256')).contains(superClass)) {
          _subtypes[superClass]!.add(row.read<int>('sub'));
        }
      }
    }
    return {for (final id in supertypes) id: _subtypes[id]!};
  }

  /// Configuration-file links from ([forward]) or to the groups [groups]: `group` is the group of [groups], `source`
  /// / `target` the linking and linked class (resolved from the file's archive), with the file and line.
  Future<List<({int group, int source, int target, String archive, String entry, int line})>> configLinks(
    Set<int> groups, {
    required bool forward,
  }) async {
    final members = await _groupMembers(groups);
    if (members.isEmpty) return const [];
    final column = forward ? 'from_name_id' : 'to_name_id';
    final rows = await database
        .customSelect(
          '''
          SELECT DISTINCT l.archive_sha256, l.entry_name, l.line, l.from_name_id, l.to_name_id
          FROM xref_config_links l
          WHERE l.$column IN (SELECT c.name_id FROM json_each(?) j JOIN xref_classes c ON c.id = j.value)
            AND l.archive_sha256 $_inInventory
        ''',
          variables: [Variable.withString(jsonEncode(members.keys.toList()))],
        )
        .get();
    final definitions = await _definitions({
      for (final row in rows) ...[row.read<int>('from_name_id'), row.read<int>('to_name_id')],
    });
    final result = <({int group, int source, int target, String archive, String entry, int line})>[];
    for (final row in rows) {
      final archive = row.read<String>('archive_sha256');
      final sources = _resolve(definitions[row.read<int>('from_name_id')], archive);
      final targets = _resolve(definitions[row.read<int>('to_name_id')], archive);
      for (final source in sources) {
        for (final target in targets) {
          final group = members[forward ? source : target];
          if (group == null) continue;
          result.add((
            group: group,
            source: source,
            target: target,
            archive: archive,
            entry: row.read<String>('entry_name'),
            line: row.read<int>('line'),
          ));
        }
      }
    }
    return result;
  }
}

final xrefConnectionsProvider = Provider<XrefConnections>(
  (Ref ref) => XrefConnections(ref.watch(workspaceStoreServiceProvider)),
);
