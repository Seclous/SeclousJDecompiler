/// A class picked as start or target of a connection search (F12): its entry in an archive.
final class ConnectionClassRef {
  final String sha256;

  /// Display path of the archive.
  final String archivePath;
  final String entryName;

  const ConnectionClassRef({required this.sha256, required this.archivePath, required this.entryName});

  /// Simple name, nested classes dotted (`Outer.Inner`).
  String get simpleName => entryName.split('/').last.replaceAll(RegExp(r'\.class$'), '').replaceAll(r'$', '.');

  @override
  bool operator ==(Object other) =>
      other is ConnectionClassRef && other.sha256 == sha256 && other.entryName == entryName;

  @override
  int get hashCode => Object.hash(sha256, entryName);
}

/// How one class links to the next in a chain (F12.2).
enum ConnectionType {
  /// `extends` / `implements`.
  inheritance,

  /// An annotation type (or an enum / class value of an annotation).
  annotation,

  /// Any other reference to the class: class constants, descriptors, casts, `instanceof`, `new`.
  typeUse,
  field,
  method,

  /// A type named only in a generic signature (`List<Foo>`).
  generic,

  /// A string constant that is exactly the class's qualified name.
  reflection,

  /// A configuration file (`META-INF/services`, `ejb-jar.xml`, Spring XML; F12.6).
  configuration,

  /// From a supertype to a direct subtype: a call on the supertype may run there (F12.5).
  dispatch;

  /// Not visible as a reference in the bytecode.
  bool get isImplicit => index >= generic.index;

  static const explicit = [inheritance, annotation, typeUse, field, method];
  static const implicit = [generic, reflection, configuration, dispatch];

  /// Used by a search unless the user changes it: every type (F12.7).
  static const defaults = {
    inheritance,
    annotation,
    typeUse,
    field,
    method,
    generic,
    reflection,
    configuration,
    dispatch,
  };
}

/// What the connection finder looks for: every chain of class references from [from] to [to] of at most [maxHops],
/// over the connection [types].
final class ConnectionQuery {
  static const minHops = 1;
  static const maxMaxHops = 12;
  static const defaultMaxHops = 6;

  /// At most this many chains are listed.
  static const pathLimit = 1000;

  /// A supertype with more direct subtypes gets no dispatch hops (F12.5; the search service uses the same value).
  static const dispatchLimit = 200;

  final ConnectionClassRef from;
  final ConnectionClassRef to;
  final int maxHops;
  final Set<ConnectionType> types;

  const ConnectionQuery({
    required this.from,
    required this.to,
    this.maxHops = defaultMaxHops,
    this.types = ConnectionType.defaults,
  });

  @override
  bool operator ==(Object other) =>
      other is ConnectionQuery &&
      other.from == from &&
      other.to == to &&
      other.maxHops == maxHops &&
      other.types.length == types.length &&
      other.types.containsAll(types);

  @override
  int get hashCode => Object.hash(from, to, maxHops, Object.hashAllUnordered(types));

  /// The same search in the other direction ([to] → [from]).
  ConnectionQuery get reversed => ConnectionQuery(from: to, to: from, maxHops: maxHops, types: types);
}

/// A link of a chain: an outer class (its nested classes count as it) of an archive.
final class ConnectionClassEntity {
  final String sha256;
  final String archivePath;
  final String entryName;

  /// Internal name (`com/acme/Foo`).
  final String className;

  const ConnectionClassEntity({
    required this.sha256,
    required this.archivePath,
    required this.entryName,
    required this.className,
  });

  String get simpleName => className.split('/').last.replaceAll(r'$', '.');

  String get packageName {
    final slash = className.lastIndexOf('/');
    return slash < 0 ? '' : className.substring(0, slash).replaceAll('/', '.');
  }

  @override
  bool operator ==(Object other) =>
      other is ConnectionClassEntity && other.sha256 == sha256 && other.entryName == entryName;

  @override
  int get hashCode => Object.hash(sha256, entryName);
}

/// Why a search has no chains although it ran.
enum ConnectionProblem {
  /// The start class isn't in the index (archive not indexed, or not a class of it).
  fromNotIndexed,

  /// The target class isn't in the index.
  toNotIndexed,

  /// Start and target are the same class (or nested classes of the same one).
  sameClass,
}

/// The chains found (F12).
final class ConnectionResultEntity {
  /// Every class of every chain.
  final List<ConnectionClassEntity> classes;

  /// Chains as indexes into [classes], start first, target last; shortest first, then by class names.
  final List<List<int>> paths;

  /// Connection types of each hop, by (from, to) indexes into [classes].
  final Map<(int, int), Set<ConnectionType>> links;

  /// Supertypes the search met that got no [ConnectionType.dispatch] hops: too many direct subtypes (F12.5).
  final List<ConnectionClassEntity> skippedDispatch;

  /// There are more chains than listed (limit reached, or listing stopped early).
  final bool truncated;
  final ConnectionProblem? problem;

  const ConnectionResultEntity({
    required this.classes,
    required this.paths,
    this.links = const {},
    this.skippedDispatch = const [],
    this.truncated = false,
    this.problem,
  });

  const ConnectionResultEntity.problem(ConnectionProblem this.problem)
    : classes = const [],
      paths = const [],
      links = const {},
      skippedDispatch = const [],
      truncated = false;

  /// Connection types of the hop from class [from] to class [to] (indexes into [classes]).
  Set<ConnectionType> typesOf(int from, int to) => links[(from, to)] ?? const {};

  int? get shortestHops => paths.isEmpty ? null : paths.first.length - 1;
}

/// The chains between two classes in both directions (F12.1): [forward] from the query's first class to its second,
/// [backward] the other way.
final class ConnectionSearchEntity {
  final ConnectionResultEntity forward;
  final ConnectionResultEntity backward;

  const ConnectionSearchEntity({required this.forward, required this.backward});

  /// Why neither direction has chains although the search ran (the same for both directions, told from A → B).
  ConnectionProblem? get problem => forward.problem;

  /// Supertypes without dispatch hops met by either direction, by class name.
  List<ConnectionClassEntity> get skippedDispatch {
    final all = {...forward.skippedDispatch, ...backward.skippedDispatch}.toList();
    return all..sort((a, b) => a.className.compareTo(b.className));
  }

  bool get isEmpty => forward.paths.isEmpty && backward.paths.isEmpty;
}

/// Where a configuration file links two classes (F12.6): a line of a file in an archive.
final class ConfigLinkSiteEntity {
  final String sha256;
  final String archivePath;
  final String entryName;

  /// 1-based.
  final int line;

  const ConfigLinkSiteEntity({
    required this.sha256,
    required this.archivePath,
    required this.entryName,
    required this.line,
  });
}

/// Chains of node ids (start first) and whether more exist.
typedef PathListing = ({List<List<int>> paths, bool truncated});

/// Lists the simple paths between two nodes of a reference graph (F12), pure Dart.
abstract final class ConnectionPaths {
  /// Steps of the depth-first listing after which it stops (and reports [PathListing.truncated]).
  static const defaultBudget = 5000000;

  /// Every simple path from [from] to [to] in [edges] with at most [maxHops] edges, shortest first (paths of equal
  /// length by node id), at most [limit]. Only nodes on some short enough path are visited: their distance from
  /// [from] plus their distance to [to] is at most [maxHops].
  static PathListing find({
    required int from,
    required int to,
    required Map<int, Set<int>> edges,
    required int maxHops,
    int limit = ConnectionQuery.pathLimit,
    int budget = defaultBudget,
  }) {
    if (from == to) return (paths: const [], truncated: false);
    final reverse = <int, List<int>>{};
    edges.forEach((source, targets) {
      for (final t in targets) {
        reverse.putIfAbsent(t, () => []).add(source);
      }
    });
    final toTarget = _distances(to, (n) => reverse[n] ?? const [], maxHops);
    if (!toTarget.containsKey(from)) return (paths: const [], truncated: false);
    final fromStart = _distances(from, (n) => edges[n] ?? const {}, maxHops);

    // Restricted, sorted adjacency of the nodes on short enough paths.
    final adjacency = <int, List<int>>{};
    for (final MapEntry(key: node, value: d) in fromStart.entries) {
      if (node == to || d + (toTarget[node] ?? maxHops + 1) > maxHops) continue;
      adjacency[node] = [
        for (final t in edges[node] ?? const <int>{})
          if (toTarget.containsKey(t) && (fromStart[t] ?? maxHops + 1) + toTarget[t]! <= maxHops) t,
      ]..sort();
    }

    final paths = <List<int>>[];
    var steps = 0;
    var truncated = false;
    for (var length = toTarget[from]!; length <= maxHops && !truncated; length++) {
      // Iterative DFS for paths of exactly [length] edges.
      final path = [from];
      final onPath = {from};
      final cursor = [0];
      while (path.isNotEmpty) {
        if (++steps > budget) {
          truncated = true;
          break;
        }
        final node = path.last;
        final depth = path.length - 1;
        final next = adjacency[node] ?? const <int>[];
        final i = cursor.last;
        if (i >= next.length) {
          path.removeLast();
          onPath.remove(node);
          cursor.removeLast();
          continue;
        }
        cursor[cursor.length - 1] = i + 1;
        final candidate = next[i];
        final remaining = length - depth - 1;
        if (candidate == to) {
          if (remaining == 0) {
            if (paths.length == limit) {
              truncated = true;
              break;
            }
            paths.add([...path, to]);
          }
          continue;
        }
        if (onPath.contains(candidate) || remaining <= 0 || toTarget[candidate]! > remaining) continue;
        path.add(candidate);
        onPath.add(candidate);
        cursor.add(0);
      }
    }
    return (paths: paths, truncated: truncated);
  }

  /// Breadth-first distances from [start] over [next], up to [max].
  static Map<int, int> _distances(int start, Iterable<int> Function(int node) next, int max) {
    final distance = {start: 0};
    var frontier = [start];
    for (var d = 1; d <= max && frontier.isNotEmpty; d++) {
      final following = <int>[];
      for (final node in frontier) {
        for (final n in next(node)) {
          if (!distance.containsKey(n)) {
            distance[n] = d;
            following.add(n);
          }
        }
      }
      frontier = following;
    }
    return distance;
  }
}

/// Red flags of the connection finder (F12.8): a chain through any flagged class is invalid.
abstract final class ConnectionFlags {
  /// [cls] is flagged by [flag]: the same class, or [flag] is one of its nested classes (chains merge them).
  static bool covers(ConnectionClassRef flag, ConnectionClassEntity cls) {
    if (flag.sha256 != cls.sha256) return false;
    if (flag.entryName == cls.entryName) return true;
    final outer = cls.entryName.replaceAll(RegExp(r'\.class$'), '');
    return flag.entryName.startsWith('$outer\$');
  }

  /// Indexes into [result]'s classes that a flag covers.
  static Set<int> flaggedIn(ConnectionResultEntity result, List<ConnectionClassRef> flags) => {
    if (flags.isNotEmpty)
      for (final (i, c) in result.classes.indexed)
        if (flags.any((f) => covers(f, c))) i,
  };

  /// A chain through a flagged class (indexes from [flaggedIn]).
  static bool isInvalid(List<int> path, Set<int> flagged) => path.any(flagged.contains);

  /// [result] without its invalid chains; the same instance when none is invalid.
  static ConnectionResultEntity withoutInvalid(ConnectionResultEntity result, Set<int> flagged) {
    if (flagged.isEmpty || !result.paths.any((p) => isInvalid(p, flagged))) return result;
    return ConnectionResultEntity(
      classes: result.classes,
      paths: [
        for (final p in result.paths)
          if (!isInvalid(p, flagged)) p,
      ],
      links: result.links,
      skippedDispatch: result.skippedDispatch,
      truncated: result.truncated,
      problem: result.problem,
    );
  }

  /// [current] with [cls] added at the end, or without it when it is flagged.
  static List<ConnectionClassRef> toggle(List<ConnectionClassRef> current, ConnectionClassRef cls) =>
      current.contains(cls) ? [...current.where((c) => c != cls)] : [...current, cls];
}
