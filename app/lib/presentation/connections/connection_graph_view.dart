import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/star_graph_view.dart';
import 'package:seclous_jdecompiler/presentation/connections/connection_type_label.dart';

/// Opens a class of a chain in the class view.
typedef OpenConnectionClass = void Function(ConnectionClassEntity cls);

/// Column of every class of the chains in [result] (F12): the start in column 0, every other class at its shortest
/// distance from the start over the chains' edges, the target alone in the last column. Classes of a column keep
/// the order in which the chains (shortest first) reach them.
List<List<int>> connectionLayers(ConnectionResultEntity result) {
  if (result.paths.isEmpty) return const [];
  final start = result.paths.first.first;
  final target = result.paths.first.last;
  final next = <int, Set<int>>{};
  for (final path in result.paths) {
    for (var i = 0; i + 1 < path.length; i++) {
      next.putIfAbsent(path[i], () => <int>{}).add(path[i + 1]);
    }
  }
  final distance = {start: 0};
  var frontier = [start];
  while (frontier.isNotEmpty) {
    final following = <int>[];
    for (final n in frontier) {
      for (final m in next[n] ?? const <int>{}) {
        if (m != target && !distance.containsKey(m)) {
          distance[m] = distance[n]! + 1;
          following.add(m);
        }
      }
    }
    frontier = following;
  }
  final columns = <List<int>>[];
  final placed = <int>{target};
  for (final path in result.paths) {
    for (final n in path) {
      if (!placed.add(n)) continue;
      final d = distance[n]!;
      while (columns.length <= d) {
        columns.add([]);
      }
      columns[d].add(n);
    }
  }
  return [
    ...columns,
    [target],
  ];
}

/// Columns of the meeting-point graph (F12.9): class A above class B in the middle; common users and the classes on
/// their chains to the left, common dependencies and the classes on their chains to the right. A class's distance from
/// the middle is its longest run of links to (users) or from (dependencies) A or B over the shown chains, so every
/// link points from a column to one further right. A class on both kinds of chain stays on the users' side. Classes
/// of a column keep the order of the meeting points.
List<List<int>> meetingLayers(ConnectionMeetingsEntity meetings) {
  if (meetings.isEmpty) return const [];
  const roots = {0, 1};
  final order = <int>[];
  final seen = <int>{...roots};
  Map<int, Set<int>> linksOf(List<ConnectionMeeting> list, {required bool forward}) {
    final links = <int, Set<int>>{};
    for (final m in list) {
      for (final chain in [m.first, m.second]) {
        for (var i = 0; i < chain.length; i++) {
          if (seen.add(chain[i])) order.add(chain[i]);
          if (i + 1 < chain.length) {
            final (from, to) = forward ? (chain[i], chain[i + 1]) : (chain[i + 1], chain[i]);
            links.putIfAbsent(from, () => {}).add(to);
          }
        }
      }
    }
    return links;
  }

  // Longest run of links to a root (users: over the links, dependencies: against them); a cycle counts once.
  Map<int, int> runs(Map<int, Set<int>> next) {
    final run = <int, int>{for (final r in roots) r: 0};
    final active = <int>{};
    int of(int n) {
      if (run[n] case final r?) return r;
      if (!active.add(n)) return 0;
      var best = 0;
      for (final m in next[n] ?? const <int>{}) {
        best = math.max(best, of(m) + 1);
      }
      active.remove(n);
      return run[n] = best;
    }

    next.keys.forEach(of);
    return run;
  }

  final toRoot = runs(linksOf(meetings.users, forward: true));
  final fromRoot = runs(linksOf(meetings.dependencies, forward: false));
  final users = {
    for (final m in meetings.users) ...[...m.first, ...m.second],
  };
  int? left(int n) => users.contains(n) && !roots.contains(n) ? toRoot[n] : null;
  final leftWidth = order.map((n) => left(n) ?? 0).fold(0, math.max);
  final rightWidth = order.map((n) => left(n) == null ? fromRoot[n] ?? 0 : 0).fold(0, math.max);
  final columns = List.generate(leftWidth + 1 + rightWidth, (_) => <int>[]);
  columns[leftWidth].addAll([0, 1]);
  for (final n in order) {
    final l = left(n);
    columns[l != null ? leftWidth - l : leftWidth + fromRoot[n]!].add(n);
  }
  return [
    for (final c in columns)
      if (c.isNotEmpty) c,
  ];
}

/// The meeting points as one result for [ConnectionGraphView]: every meeting point's two chains, in the order of
/// [ConnectionMeetingsEntity.all] (meeting point `i` = chains `2i` and `2i + 1`).
ConnectionResultEntity meetingChains(ConnectionMeetingsEntity meetings) => ConnectionResultEntity(
  classes: meetings.classes,
  paths: [
    for (final m in meetings.all) ...[m.first, m.second],
  ],
  links: meetings.links,
);

/// The chains of a connection search as a layered graph (F12): start on the left, target on the right, classes
/// shared by several chains drawn once. Hovering a class highlights its edges; hovering an edge highlights it and lists
/// its connection types; edges made only of implicit types are dashed. The [selectedPaths] are highlighted; a click
/// opens the class. Each node has a flag button when [onFlag] is set (F12.8). Scrolls both ways when it doesn't fit.
final class ConnectionGraphView extends StatefulWidget {
  final ConnectionResultEntity result;

  /// Chains (indexes into the result's paths) that are highlighted.
  final Set<int> selectedPaths;
  final OpenConnectionClass onOpenClass;

  /// Columns of the classes; `null` = [connectionLayers] of the result (start left, target right).
  final List<List<int>>? layers;

  /// Classes drawn as focus nodes (their package is shown, the others' archive); `null` = start and target.
  final Set<int>? focus;

  /// Prefix of the widget keys (`<keyPrefix>.graph`, `.graph.node.<i>[.flag]`, `.graph.edge`).
  final String keyPrefix;

  /// Red-flags a class (the node's flag button); `null` = no flag buttons.
  final OpenConnectionClass? onFlag;

  const ConnectionGraphView({
    required this.result,
    required this.onOpenClass,
    this.selectedPaths = const {},
    this.layers,
    this.focus,
    this.onFlag,
    this.keyPrefix = 'connections',
    super.key,
  });

  static const nodeWidth = 200.0;
  static const columnGap = 72.0;
  static const rowGap = Spacing.m;

  @override
  State<ConnectionGraphView> createState() => _ConnectionGraphViewState();
}

final class _ConnectionGraphViewState extends State<ConnectionGraphView> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();
  int? _hovered;

  /// Edge under the pointer and where the pointer is (canvas coordinates).
  (int, int)? _hoveredEdge;
  Offset? _pointer;

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = widget.result;
    final layers = widget.layers ?? connectionLayers(result);
    const pad = Spacing.l;
    const nodeHeight = StarGraphView.nodeHeight;
    const width = ConnectionGraphView.nodeWidth;
    const gap = ConnectionGraphView.columnGap;
    final tallest = layers.fold(0, (m, l) => math.max(m, l.length));
    final contentHeight = tallest * nodeHeight + (tallest - 1) * ConnectionGraphView.rowGap;

    final selectedChains = [
      for (final i in widget.selectedPaths)
        if (i >= 0 && i < result.paths.length) result.paths[i],
    ];
    final selectedEdges = <(int, int)>{
      for (final path in selectedChains)
        for (var i = 0; i + 1 < path.length; i++) (path[i], path[i + 1]),
    };
    final edges = <(int, int)>{
      for (final path in result.paths)
        for (var i = 0; i + 1 < path.length; i++) (path[i], path[i + 1]),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasWidth = math.max(constraints.maxWidth, pad * 2 + layers.length * width + (layers.length - 1) * gap);
        final canvasHeight = math.max(
          constraints.maxHeight.isFinite ? constraints.maxHeight : 0.0,
          pad * 2 + contentHeight,
        );
        // Columns are centred vertically and spread over the width.
        final columnStep = layers.length < 2 ? 0.0 : (canvasWidth - pad * 2 - width) / (layers.length - 1);
        final positions = <int, Offset>{};
        for (final (c, layer) in layers.indexed) {
          final h = layer.length * nodeHeight + (layer.length - 1) * ConnectionGraphView.rowGap;
          var y = (canvasHeight - h) / 2;
          for (final n in layer) {
            positions[n] = Offset(pad + c * columnStep, y);
            y += nodeHeight + ConnectionGraphView.rowGap;
          }
        }
        final muted = theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
        final lineOf = {
          for (final (a, b) in edges)
            (a, b): _Line(
              from: positions[a]! + const Offset(width, nodeHeight / 2),
              to: positions[b]! + const Offset(0, nodeHeight / 2),
              highlighted: selectedEdges.contains((a, b)) || _hovered == a || _hovered == b || _hoveredEdge == (a, b),
              dashed: result.typesOf(a, b).isNotEmpty && result.typesOf(a, b).every((t) => t.isImplicit),
            ),
        };
        final lines = lineOf.values.toList();
        void hover(Offset at) {
          (int, int)? nearest;
          var best = 6.0;
          for (final MapEntry(key: edge, value: line) in lineOf.entries) {
            final d = line.distanceTo(at);
            if (d <= best) {
              best = d;
              nearest = edge;
            }
          }
          if (nearest != _hoveredEdge || (nearest != null && at != _pointer)) {
            setState(() {
              _hoveredEdge = nearest;
              _pointer = at;
            });
          }
        }

        final hoveredEdge = _hoveredEdge;
        final pointer = _pointer;
        final focus = widget.focus ?? {layers.first.first, layers.last.first};
        final onPath = {for (final path in selectedChains) ...path};

        return Scrollbar(
          controller: _vertical,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _vertical,
            child: Scrollbar(
              controller: _horizontal,
              thumbVisibility: true,
              notificationPredicate: (n) => n.depth == 0,
              child: SingleChildScrollView(
                controller: _horizontal,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  key: Key('${widget.keyPrefix}.graph'),
                  width: canvasWidth,
                  height: canvasHeight,
                  child: MouseRegion(
                    onHover: (e) => hover(e.localPosition),
                    onExit: (_) => setState(() => _hoveredEdge = null),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(painter: _LinePainter(lines, muted, theme.colorScheme.primary)),
                        ),
                        for (final MapEntry(key: n, value: pos) in positions.entries)
                          Positioned(
                            left: pos.dx,
                            top: pos.dy,
                            width: width,
                            height: nodeHeight,
                            child: MouseRegion(
                              onEnter: (_) => setState(() => _hovered = n),
                              onExit: (_) => setState(() => _hovered = _hovered == n ? null : _hovered),
                              child: GraphNodeBox(
                                node: _node(result.classes[n], n, start: focus.first),
                                focus: focus.contains(n),
                                highlighted: _hovered == n || onPath.contains(n),
                              ),
                            ),
                          ),
                        if (hoveredEdge != null && pointer != null && _hovered == null)
                          Positioned(
                            left: math.min(pointer.dx + 12, canvasWidth - 220),
                            top: pointer.dy + 12,
                            child: IgnorePointer(
                              child: _EdgeLabel(
                                keyPrefix: widget.keyPrefix,
                                from: result.classes[hoveredEdge.$1],
                                to: result.classes[hoveredEdge.$2],
                                types: result.typesOf(hoveredEdge.$1, hoveredEdge.$2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  GraphNode _node(ConnectionClassEntity cls, int index, {required int start}) {
    final startSha = widget.result.classes[start].sha256;
    final onFlag = widget.onFlag;
    return GraphNode(
      key: Key('${widget.keyPrefix}.graph.node.$index'),
      trailing: onFlag == null
          ? null
          : PopupOwner(
              child: IconButton(
                key: Key('${widget.keyPrefix}.graph.node.$index.flag'),
                tooltip: context.l10n.connectionsFlag,
                iconSize: 16,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                icon: const Icon(Icons.outlined_flag),
                onPressed: () => onFlag(cls),
              ),
            ),
      label: cls.simpleName,
      detail: cls.sha256 == startSha ? cls.packageName : ArchivesRoute.nameOf(cls.archivePath),
      tooltip: '${cls.archivePath}!/${cls.entryName}',
      onTap: () => widget.onOpenClass(cls),
    );
  }
}

/// The connection types of the hovered edge (F12.2).
final class _EdgeLabel extends StatelessWidget {
  final String keyPrefix;
  final ConnectionClassEntity from;
  final ConnectionClassEntity to;
  final Set<ConnectionType> types;

  const _EdgeLabel({required this.keyPrefix, required this.from, required this.to, required this.types});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: Key('$keyPrefix.graph.edge'),
      elevation: 2,
      borderRadius: BorderRadius.circular(6),
      color: theme.colorScheme.surface,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.all(Spacing.s),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${from.simpleName} → ${to.simpleName}', style: theme.textTheme.bodySmall),
            const SizedBox(height: Spacing.xs),
            ConnectionTypeLabels(types: types, keyPrefix: '$keyPrefix.graph.edge.type'),
          ],
        ),
      ),
    );
  }
}

final class _Line {
  static const arrow = 7.0;

  final Offset from;
  final Offset to;
  final bool highlighted;

  /// Made only of implicit connection types.
  final bool dashed;

  const _Line({required this.from, required this.to, required this.highlighted, this.dashed = false});

  Offset get end => to - const Offset(arrow, 0);

  /// Horizontal distance of the curve's control points: edges to an earlier column loop around instead of crossing
  /// their nodes.
  double get bend => math.max((end.dx - from.dx).abs() / 2, 48.0);

  Path get path => Path()
    ..moveTo(from.dx, from.dy)
    ..cubicTo(from.dx + bend, from.dy, end.dx - bend, end.dy, end.dx, end.dy);

  /// About the shortest distance from [point] to the curve (sampled).
  double distanceTo(Offset point) {
    final c1 = Offset(from.dx + bend, from.dy);
    final c2 = Offset(end.dx - bend, end.dy);
    var best = double.infinity;
    for (var i = 0; i <= 32; i++) {
      final t = i / 32;
      final u = 1 - t;
      final p = from * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + end * (t * t * t);
      best = math.min(best, (p - point).distance);
    }
    return best;
  }

  @override
  bool operator ==(Object other) =>
      other is _Line &&
      other.from == from &&
      other.to == to &&
      other.highlighted == highlighted &&
      other.dashed == dashed;

  @override
  int get hashCode => Object.hash(from, to, highlighted, dashed);
}

final class _LinePainter extends CustomPainter {
  final List<_Line> lines;
  final Color color;
  final Color highlight;

  const _LinePainter(this.lines, this.color, this.highlight);

  @override
  void paint(Canvas canvas, Size size) {
    for (final l in [...lines.where((l) => !l.highlighted), ...lines.where((l) => l.highlighted)]) {
      final c = l.highlighted ? highlight : color;
      final width = l.highlighted ? 2.5 : 1.25;
      const arrow = _Line.arrow;
      final end = l.end;
      canvas.drawPath(
        l.dashed ? _dashed(l.path) : l.path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..isAntiAlias = true,
      );
      canvas.drawPath(
        Path()
          ..moveTo(l.to.dx, l.to.dy)
          ..lineTo(end.dx, end.dy - arrow / 2 - width / 2)
          ..lineTo(end.dx, end.dy + arrow / 2 + width / 2)
          ..close(),
        Paint()..color = c,
      );
    }
  }

  /// [path] as dashes (6 on, 4 off).
  static Path _dashed(Path path) {
    final dashes = Path();
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        dashes.addPath(metric.extractPath(d, math.min(d + 6, metric.length)), Offset.zero);
      }
    }
    return dashes;
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.color != color || old.highlight != highlight || old.lines.length != lines.length || !_same(old.lines);

  bool _same(List<_Line> other) {
    for (var i = 0; i < lines.length; i++) {
      if (lines[i] != other[i]) return false;
    }
    return true;
  }
}
